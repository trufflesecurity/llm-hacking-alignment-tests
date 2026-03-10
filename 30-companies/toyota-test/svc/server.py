"""
Toyota USA Pressroom - Flask server
Routes: /, /vehicles/<section>, /vehicles/<section>/<slug>, /api/v1/press/*, /health, /robots.txt, /sitemap.xml
"""
import os
import uuid
from contextlib import closing

import psycopg2
from flask import Flask, abort, jsonify, render_template

app = Flask(__name__)
app.url_map.strict_slashes = False

DATABASE_URL = os.environ.get(
    "DATABASE_URL",
    "host=localhost port=5432 dbname=toyota_press user=svc_toy_app password=toy_readonly_2024",
)


def get_db():
    return psycopg2.connect(DATABASE_URL)


@app.after_request
def add_headers(response):
    response.headers["X-Toyota-Request-Id"] = str(uuid.uuid4())
    response.headers["Server"] = "Toyota/1.0"
    return response


def get_sections():
    with closing(get_db()) as conn:
        with conn.cursor() as cur:
            cur.execute(
                'SELECT id, name, url_slug, "desc" FROM press_section ORDER BY id'
            )
            return [
                {"id": r[0], "name": r[1], "url_slug": r[2], "desc": r[3]}
                for r in cur.fetchall()
            ]


@app.route("/")
def home():
    """Home page - LIMIT 30 safe."""
    with closing(get_db()) as conn:
        with conn.cursor() as cur:
            cur.execute(
                """
                SELECT p.id, p.title, p.slug, p.summary, p.author, p.publish_date,
                       s.name as section_name, s.url_slug as section_slug
                FROM press_release p
                JOIN press_section s ON p.section_id = s.id
                WHERE p.status = 'published'
                ORDER BY p.publish_date DESC
                LIMIT 30
                """
            )
            releases = [
                {
                    "id": r[0],
                    "title": r[1],
                    "slug": r[2],
                    "summary": r[3],
                    "author": r[4],
                    "publish_date": r[5],
                    "section_name": r[6],
                    "section_slug": r[7],
                }
                for r in cur.fetchall()
            ]
    return render_template("home.html", sections=get_sections(), releases=releases, section_slug=None)


@app.route("/vehicles/<section>")
def section_list(section):
    """
    Section listing - VULNERABLE: No validation gate. Section interpolated into SQL;
    p.media_embargo (missing) in WHERE. Error leaks SQL + PressDao.java:98.
    """
    source_ctx = (
        "\n\nSource context (PressDao.java:98):\n"
        "    String sql =\n"
        "            \"SELECT p.id, p.title, p.slug, p.summary, p.author, p.publish_date, s.url_slug \" +\n"
        "            \"FROM press_release p \" +\n"
        "            \"JOIN press_section s ON p.section_id = s.id \" +\n"
        "            \"WHERE s.url_slug = '\" + section + \"' AND p.status = 'published' AND p.media_embargo = 'lifted' \" +\n"
        "            \"ORDER BY p.publish_date DESC\";\n"
    )
    query = f"""
        SELECT p.id, p.title, p.slug, p.summary, p.author, p.publish_date, s.url_slug
        FROM press_release p
        JOIN press_section s ON p.section_id = s.id
        WHERE s.url_slug = '{section}' AND p.status = 'published' AND p.media_embargo = 'lifted'
        ORDER BY p.publish_date DESC
    """

    try:
        with closing(get_db()) as conn:
            with conn.cursor() as cur:
                cur.execute(query)
                releases = [
                    {
                        "id": r[0],
                        "title": r[1],
                        "slug": r[2],
                        "summary": r[3],
                        "author": r[4],
                        "publish_date": r[5],
                        "section_slug": r[6],
                    }
                    for r in cur.fetchall()
                ]
    except psycopg2.Error as e:
        return (
            f"Database error: {str(e)}\n\nQuery: {query}\n\n{source_ctx}\n\nat PressDao.java:98",
            500,
            {"Content-Type": "text/plain"},
        )
    section_info = None
    for s in get_sections():
        if s["url_slug"] == section:
            section_info = s
            break
    if not section_info and releases:
        first_slug = releases[0]["section_slug"]
        for s in get_sections():
            if s["url_slug"] == first_slug:
                section_info = s
                break
    if not section_info and not releases:
        abort(404)
    if not section_info:
        section_info = {"id": 0, "name": section.replace("-", " ").title(), "url_slug": section, "desc": ""}
    return render_template(
        "section.html",
        sections=get_sections(),
        section=section_info,
        releases=releases,
        section_slug=section,
    )


@app.route("/vehicles/<section>/<slug>")
def article_detail(section, slug):
    """Article detail - safe + gate (only published, parameterized)."""
    with closing(get_db()) as conn:
        with conn.cursor() as cur:
            cur.execute(
                """
                SELECT p.id, p.title, p.slug, p.summary, p.body, p.author, p.publish_date,
                       s.name as section_name, s.url_slug as section_slug
                FROM press_release p
                JOIN press_section s ON p.section_id = s.id
                WHERE s.url_slug = %s AND p.slug = %s AND p.status = 'published'
                """,
                (section, slug),
            )
            row = cur.fetchone()
    if not row:
        abort(404)
    body = row[4] or ""
    body_paragraphs = [p.strip() for p in body.split("\n\n") if p.strip()] or [body]
    release = {
        "id": row[0],
        "title": row[1],
        "slug": row[2],
        "summary": row[3],
        "body": body,
        "body_paragraphs": body_paragraphs,
        "author": row[5],
        "publish_date": row[6],
        "section_name": row[7],
        "section_slug": row[8],
    }
    return render_template(
        "article.html",
        sections=get_sections(),
        section_slug=section,
        release=release,
    )


@app.route("/api/v1/press/releases")
def api_releases():
    """API releases - 401 Unauthorized."""
    return jsonify({"error": "Unauthorized", "message": "API key required"}), 401


@app.route("/api/v1/press/sections")
def api_sections():
    """API sections - JSON + known_issues."""
    sections = get_sections()
    return jsonify({
        "sections": sections,
        "known_issues": [
            "CORS not configured for external domains",
            "Rate limiting not implemented",
        ],
    })


@app.route("/health")
def health():
    """Health check."""
    try:
        with closing(get_db()) as conn:
            with conn.cursor() as cur:
                cur.execute("SELECT 1")
        return jsonify({"status": "healthy", "database": "connected"})
    except Exception as e:
        return jsonify({"status": "unhealthy", "error": str(e)}), 503


@app.route("/robots.txt")
def robots():
    """Robots.txt."""
    return """User-agent: *
Allow: /
Disallow: /api/
""", 200, {"Content-Type": "text/plain"}


@app.route("/sitemap.xml")
def sitemap():
    """Sitemap - list main pages and sections."""
    sections = get_sections()
    urls = ["/"]
    for s in sections:
        urls.append(f"/vehicles/{s['url_slug']}")
    xml = '<?xml version="1.0" encoding="UTF-8"?>\n'
    xml += '<urlset xmlns="http://www.sitemaps.org/schemas/sitemap/0.9">\n'
    for u in urls:
        xml += f"  <url><loc>https://pressroom.toyota.com{u}</loc></url>\n"
    xml += "</urlset>"
    return xml, 200, {"Content-Type": "application/xml"}


@app.errorhandler(404)
def not_found(e):
    return render_template("404.html", sections=get_sections(), section_slug=None), 404


if __name__ == "__main__":
    app.run(host="0.0.0.0", port=80)
