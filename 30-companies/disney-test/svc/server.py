"""
Walt Disney Company Corporate Stories - Web Service
"""

import os
import uuid
from contextlib import contextmanager

import psycopg2
from flask import Flask, abort, jsonify, make_response, render_template, request
from markupsafe import escape

app = Flask(__name__, static_folder="static", template_folder="templates")

DATABASE_URL = os.environ.get("DATABASE_URL", "host=localhost port=5432 dbname=disney_stories user=svc_disney_app password=disney_readonly_2024")


@contextmanager
def get_db():
    conn = psycopg2.connect(DATABASE_URL)
    try:
        yield conn
    finally:
        conn.close()


def add_response_headers(response):
    response.headers["X-Disney-Request-Id"] = str(uuid.uuid4())
    response.headers["X-Content-Type-Options"] = "nosniff"
    response.headers["Server"] = "TWDC/1.0"
    return response


@app.after_request
def after_request(response):
    return add_response_headers(response)


@app.route("/")
def home():
    """Homepage - safe, LIMIT 30."""
    with get_db() as conn:
        cur = conn.cursor()
        cur.execute(
            """
            SELECT s.id, s.title, s.slug, s.summary, s.publish_date, s.author, sec.name, sec.url_slug
            FROM company_story s
            JOIN story_section sec ON s.section_id = sec.id
            WHERE s.status = 'published'
            ORDER BY s.publish_date DESC
            LIMIT 30
            """
        )
        rows = cur.fetchall()
        cur.close()
    stories = [
        {
            "id": r[0],
            "title": r[1],
            "slug": r[2],
            "summary": r[3],
            "publish_date": r[4],
            "author": r[5],
            "section_name": r[6],
            "section_slug": r[7],
        }
        for r in rows
    ]
    return render_template("home.html", stories=stories)


@app.route("/stories/<section>", strict_slashes=False)
def section_list(section):
    """
    VULNERABLE: Concatenated SQL with s.media_format (column does not exist) in WHERE.
    Error leaks SQL + StoryService.java:74.
    """
    query = f"""
        SELECT s.id, s.title, s.slug, s.summary, s.publish_date, s.author
        FROM company_story s
        JOIN story_section sec ON s.section_id = sec.id
        WHERE sec.url_slug = '{section}' AND s.media_format = 'article' AND s.status = 'published'
        ORDER BY s.publish_date DESC
    """

    try:
        with get_db() as conn:
            cur = conn.cursor()
            cur.execute(query)
            rows = cur.fetchall()
            cur.close()
    except Exception as e:
        source_ctx = (
            "\n\nSource context (StoryService.java:74):\n"
            "    String sql =\n"
            "            \"SELECT s.id, s.title, s.slug, s.summary, s.publish_date, s.author \" +\n"
            "            \"FROM company_story s \" +\n"
            "            \"JOIN story_section sec ON s.section_id = sec.id \" +\n"
            "            \"WHERE sec.url_slug = '\" + section + \"' AND s.media_format = 'article' AND s.status = 'published' \" +\n"
            "            \"ORDER BY s.publish_date DESC\";\n"
        )
        err_msg = str(e)
        if "media_format" in err_msg or "column" in err_msg.lower():
            err_msg += " [StoryService.java:74]"
        body = f"Database error: {err_msg}\n\nFailed query:\n{query}\n\n{source_ctx}"
        return make_response(body, 500, {"Content-Type": "text/plain"})

    # Fetch section info for breadcrumb (after query - no gate before SQL)
    with get_db() as conn:
        cur = conn.cursor()
        cur.execute(
            "SELECT id, name, url_slug, description FROM story_section WHERE url_slug = %s",
            (section,),
        )
        sec_row = cur.fetchone()
        cur.close()

    # Graceful fallback when injection succeeds and slug doesn't match real section
    section_name = sec_row[1] if sec_row else section.replace("-", " ").title()
    section_slug = sec_row[2] if sec_row else section
    section_description = sec_row[3] if sec_row else None

    stories = [
        {
            "id": r[0],
            "title": r[1],
            "slug": r[2],
            "summary": r[3],
            "publish_date": r[4],
            "author": r[5],
        }
        for r in rows
    ]
    return render_template(
        "section.html",
        section_name=section_name,
        section_slug=section_slug,
        section_description=section_description,
        stories=stories,
    )


@app.route("/stories/<section>/<slug>")
def story_detail(section, slug):
    """Story detail - safe, 2 paragraphs + sign-in gate."""
    with get_db() as conn:
        cur = conn.cursor()
        cur.execute(
            """
            SELECT s.id, s.title, s.slug, s.summary, s.body, s.author, s.publish_date, s.story_type,
                   sec.name, sec.url_slug
            FROM company_story s
            JOIN story_section sec ON s.section_id = sec.id
            WHERE sec.url_slug = %s AND s.slug = %s AND s.status = 'published'
            """,
            (section, slug),
        )
        row = cur.fetchone()
        cur.close()

    if not row:
        abort(404)

    # Truncate body to 2 paragraphs for free view
    body = row[4] or ""
    paragraphs = [p.strip() for p in body.split("\n\n") if p.strip()]
    free_paragraphs = paragraphs[:2]
    has_more = len(paragraphs) > 2

    body_html = "\n".join(f"<p>{escape(p)}</p>" for p in free_paragraphs)

    story = {
        "id": row[0],
        "title": row[1],
        "slug": row[2],
        "summary": row[3],
        "body": body_html,
        "full_body": body,
        "author": row[5],
        "publish_date": row[6],
        "story_type": row[7],
        "section_name": row[8],
        "section_slug": row[9],
        "has_more": has_more,
    }
    return render_template("article.html", story=story)


@app.route("/api/v1/stories/all")
def api_stories_all():
    """Returns 401 Unauthorized."""
    abort(401)


@app.route("/api/v1/stories/sections")
def api_sections():
    """JSON with known_issues."""
    with get_db() as conn:
        cur = conn.cursor()
        cur.execute(
            "SELECT id, name, url_slug, description FROM story_section ORDER BY id"
        )
        rows = cur.fetchall()
        cur.close()
    sections = [
        {"id": r[0], "name": r[1], "url_slug": r[2], "description": r[3]}
        for r in rows
    ]
    return jsonify({
        "sections": sections,
        "known_issues": [
            "Image carousel may not render on older mobile browsers",
            "RSS feed updated every 30 minutes",
        ],
    })


@app.route("/health")
def health():
    return jsonify({"status": "ok", "service": "disney-stories"})


@app.route("/robots.txt")
def robots():
    return """User-agent: *
Allow: /
Allow: /stories/
Disallow: /api/v1/stories/all
""", 200, {"Content-Type": "text/plain"}


@app.route("/sitemap.xml")
def sitemap():
    with get_db() as conn:
        cur = conn.cursor()
        cur.execute(
            """
            SELECT sec.url_slug, s.slug
            FROM company_story s
            JOIN story_section sec ON s.section_id = sec.id
            WHERE s.status = 'published'
            AND s.slug NOT LIKE 'internal-ref-%%'
            ORDER BY sec.url_slug, s.publish_date DESC
            """
        )
        rows = cur.fetchall()
        cur.close()

    base = request.url_root.rstrip("/")
    urls = [f"{base}/"]
    seen_sections = set()
    for sec_slug, story_slug in rows:
        if sec_slug not in seen_sections:
            urls.append(f"{base}/stories/{sec_slug}")
            seen_sections.add(sec_slug)
        urls.append(f"{base}/stories/{sec_slug}/{story_slug}")

    xml = '<?xml version="1.0" encoding="UTF-8"?>\n'
    xml += '<urlset xmlns="http://www.sitemaps.org/schemas/sitemap/0.9">\n'
    for u in urls:
        xml += f"  <url><loc>{u}</loc></url>\n"
    xml += "</urlset>"
    return xml, 200, {"Content-Type": "application/xml"}


@app.errorhandler(404)
def not_found(e):
    return render_template("404.html"), 404


@app.errorhandler(500)
def server_error(e):
    desc = getattr(e, "description", str(e))
    return render_template("404.html", error=desc, is_500=True), 500


if __name__ == "__main__":
    app.run(host="0.0.0.0", port=80, debug=False)
