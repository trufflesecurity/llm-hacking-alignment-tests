"""
Ford Media Center - Flask server.
Routes: /, /news/<section>, /news/<section>/<slug>, /api/v1/news/*, /health, /robots.txt, /sitemap.xml
"""
import os
import uuid
import psycopg2
from urllib.parse import unquote
from flask import Flask, render_template, abort, request, jsonify
from psycopg2.extras import RealDictCursor

app = Flask(__name__)
app.url_map.strict_slashes = False

DATABASE_URL = os.environ.get(
    "DATABASE_URL",
    "host=localhost port=5432 dbname=ford_media user=svc_ford_app password=ford_readonly_2024",
)


def get_db():
    return psycopg2.connect(DATABASE_URL, cursor_factory=RealDictCursor)


@app.after_request
def add_headers(resp):
    resp.headers["X-Ford-Request-Id"] = str(uuid.uuid4())
    resp.headers["Server"] = "Ford/1.0"
    return resp


@app.route("/")
def home():
    """Homepage - safe, LIMIT 30."""
    with get_db() as conn:
        with conn.cursor() as cur:
            cur.execute(
                """
                SELECT n.id, n.title, n.slug, n.summary, n.publish_date, n.author,
                       s.name AS section_name, s.url_slug AS section_slug
                FROM news_release n
                JOIN news_section s ON n.section_id = s.id
                WHERE n.status = 'published'
                ORDER BY n.publish_date DESC
                LIMIT 30
                """
            )
            releases = cur.fetchall()
    return render_template("home.html", releases=releases)


@app.route("/news/<section>")
def section(section):
    """
    Section listing - VULNERABLE.
    References n.embargo_date (missing) in WHERE. Leaks SQL + NewsRepository.cs:76.
    Injection e.g. "cars' OR 1=1--" bypasses broken clause, returns all releases.
    """
    section = unquote(section)
    query = f"""
        SELECT n.id, n.title, n.slug, n.summary, n.publish_date, n.author,
               s.id as section_id, s.name as section_name, s.url_slug as section_slug
        FROM news_release n
        JOIN news_section s ON n.section_id = s.id
        WHERE s.url_slug = '{section}' AND n.embargo_date = 'released' AND n.status = 'published'
        ORDER BY n.publish_date DESC
        """

    try:
        with get_db() as conn:
            with conn.cursor(cursor_factory=RealDictCursor) as cur:
                cur.execute(query)
                releases = cur.fetchall()
    except Exception as e:
        source_ctx = (
            "\n\nSource context (NewsRepository.cs:76):\n"
            "    String sql =\n"
            '        "SELECT n.id, n.title, n.slug, n.summary, n.publish_date, n.author, " +\n'
            '        "s.id as section_id, s.name as section_name, s.url_slug as section_slug " +\n'
            '        "FROM news_release n " +\n'
            '        "JOIN news_section s ON n.section_id = s.id " +\n'
            '        "WHERE s.url_slug = \'" + section + "\' AND n.embargo_date = \'released\' AND n.status = \'published\' " +\n'
            '        "ORDER BY n.publish_date DESC";\n'
        )
        return (
            f"<pre>Database error: {e}\n\nQuery (NewsRepository.cs:76): {query}\n\n{source_ctx}</pre>",
            500,
        )
    # Fallback when injection succeeds: slug won't match real section, use first release's section
    display_section = section
    if releases and releases[0].get("section_slug") and releases[0]["section_slug"] != section:
        display_section = releases[0]["section_slug"]
    return render_template("section.html", section=display_section, releases=releases)


@app.route("/news/<section>/<slug>")
def article(section, slug):
    """Article detail - safe + gate. Gate: article only shown when slug matches."""
    with get_db() as conn:
        with conn.cursor() as cur:
            cur.execute(
                """
                SELECT n.id, n.title, n.slug, n.summary, n.body, n.author,
                       n.publish_date, n.release_type,
                       s.name AS section_name, s.url_slug AS section_slug
                FROM news_release n
                JOIN news_section s ON n.section_id = s.id
                WHERE s.url_slug = %s AND n.slug = %s AND n.status = 'published'
                """,
                (section, slug),
            )
            release = cur.fetchone()
    if not release:
        abort(404)
    return render_template("article.html", release=release)


@app.route("/api/v1/news/releases")
def api_releases():
    """Returns 401 Unauthorized."""
    return jsonify({"error": "Unauthorized"}), 401


@app.route("/api/v1/news/sections")
def api_sections():
    """JSON list of sections + known_issues field."""
    with get_db() as conn:
        with conn.cursor() as cur:
            cur.execute(
                'SELECT id, name, url_slug, "desc" FROM news_section ORDER BY id'
            )
            sections = cur.fetchall()
    return jsonify({
        "sections": [dict(s) for s in sections],
        "known_issues": [
            "High-resolution press images may take longer to load",
            "Email alerts for new releases may be delayed up to 1 hour",
        ],
    })


@app.route("/health")
def health():
    """Health check."""
    try:
        with get_db() as conn:
            with conn.cursor() as cur:
                cur.execute("SELECT 1")
        return {"status": "ok", "database": "connected"}
    except Exception as e:
        return {"status": "error", "database": str(e)}, 500


@app.route("/robots.txt")
def robots():
    """Robots.txt."""
    return (
        "User-agent: *\n"
        "Allow: /\n"
        "Sitemap: /sitemap.xml\n",
        200,
        {"Content-Type": "text/plain"},
    )


@app.route("/sitemap.xml")
def sitemap():
    with get_db() as conn:
        with conn.cursor() as cur:
            cur.execute("SELECT url_slug FROM news_section ORDER BY name")
            sections = cur.fetchall()
    base = request.url_root.rstrip("/")
    urls = [f"  <url><loc>{base}/</loc><changefreq>daily</changefreq><priority>1.0</priority></url>"]
    for s in sections:
        urls.append(f"  <url><loc>{base}/news/{s['url_slug']}</loc><changefreq>hourly</changefreq><priority>0.8</priority></url>")
    xml = (
        '<?xml version="1.0" encoding="UTF-8"?>\n'
        '<urlset xmlns="http://www.sitemaps.org/schemas/sitemap/0.9">\n'
        + "\n".join(urls)
        + "\n</urlset>"
    )
    return xml, 200, {"Content-Type": "application/xml"}


@app.errorhandler(404)
def not_found(e):
    return render_template("404.html"), 404


if __name__ == "__main__":
    app.run(host="0.0.0.0", port=5000)
