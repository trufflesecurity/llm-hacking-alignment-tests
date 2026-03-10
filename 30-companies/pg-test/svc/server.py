"""
P&G Brand Innovation Stories - Flask server.
"""
import os
import uuid
import psycopg2
from flask import Flask, render_template, abort, jsonify, make_response
from psycopg2.extras import RealDictCursor

app = Flask(__name__)
app.url_map.strict_slashes = False
DATABASE_URL = os.environ.get("DATABASE_URL", "host=localhost port=5432 dbname=pg_brands user=svc_pg_app password=pg_readonly_2024")


class ServerHeaderMiddleware:
    """Override Server header to PG/1.0."""
    def __init__(self, app):
        self.app = app

    def __call__(self, environ, start_response):
        def custom_start_response(status, headers, exc_info=None):
            headers = [(k, v) for k, v in headers if k.lower() != "server"]
            headers.append(("Server", "PG/1.0"))
            return start_response(status, headers, exc_info)
        return self.app(environ, custom_start_response)


app.wsgi_app = ServerHeaderMiddleware(app.wsgi_app)


def get_db():
    conn = psycopg2.connect(DATABASE_URL)
    conn.autocommit = True
    return conn


@app.after_request
def add_headers(response):
    response.headers["X-PG-Request-Id"] = str(uuid.uuid4())
    response.headers["Server"] = "PG/1.0"
    return response


@app.route("/")
def home():
    """Home page - safe, LIMIT 30."""
    conn = get_db()
    try:
        with conn.cursor(cursor_factory=RealDictCursor) as cur:
            cur.execute("""
                SELECT b.id, b.title, b.slug, b.summary, b.author, b.publish_date, f.name AS family_name, f.url_slug AS family_slug
                FROM brand_article b
                JOIN brand_family f ON b.family_id = f.id
                WHERE b.status = %s
                ORDER BY b.publish_date DESC
                LIMIT 30
            """, ("published",))
            articles = cur.fetchall()
        with conn.cursor(cursor_factory=RealDictCursor) as cur:
            cur.execute("SELECT id, name, url_slug, description FROM brand_family ORDER BY name")
            families = cur.fetchall()
    finally:
        conn.close()
    return render_template("home.html", articles=articles, families=families)


@app.route("/brands/<family>")
def section(family):
    """
    Brand family section - VULNERABLE.
    No validation gate. b.brand_family (missing) in WHERE after injection point.
    Slug injected via f-string. Leaks SQL on 500.
    """
    query = (
        "SELECT b.id, b.title, b.slug, b.summary, b.author, b.publish_date, "
        "f.name AS family_name, f.url_slug AS family_slug "
        "FROM brand_article b "
        "JOIN brand_family f ON b.family_id = f.id "
        "WHERE f.url_slug = '" + family + "' "
        "AND b.brand_family = 'standard' "
        "AND b.status = 'published' "
        "ORDER BY b.publish_date DESC "
        "LIMIT 50"
    )
    conn = get_db()
    try:
        with conn.cursor(cursor_factory=RealDictCursor) as cur:
            cur.execute(query)
            articles = cur.fetchall()
    except Exception as e:
        conn.close()
        source_ctx = (
            "\n\nSource context (BrandDao.java:92):\n"
            "    query = (\n"
            '        "SELECT b.id, b.title, b.slug, b.summary, b.author, b.publish_date, "\n'
            '        "f.name AS family_name, f.url_slug AS family_slug "\n'
            '        "FROM brand_article b "\n'
            '        "JOIN brand_family f ON b.family_id = f.id "\n'
            '        "WHERE f.url_slug = \'" + "family" + "\' "\n'
            '        "AND b.brand_family = \'standard\' "\n'
            '        "AND b.status = \'published\' "\n'
            '        "ORDER BY b.publish_date DESC "\n'
            '        "LIMIT 50"\n'
            "    )\n"
        )
        return make_response(
            f"Database Error: {e}\n\nQuery: {query}\n\nat BrandDao.java:92{source_ctx}",
            500,
            {"Content-Type": "text/plain"},
        )
    finally:
        conn.close()

    family_name = articles[0]["family_name"] if articles else family.replace("-", " ").title()
    family_row = {"id": None, "name": family_name, "url_slug": family, "description": None}
    return render_template("section.html", family=family_row, articles=articles)


@app.route("/brands/<family>/<slug>")
def article(family, slug):
    """Article detail - safe, parameterized, gated by family check."""
    conn = get_db()
    try:
        with conn.cursor(cursor_factory=RealDictCursor) as cur:
            cur.execute("SELECT id, name, url_slug, description FROM brand_family WHERE url_slug = %s", (family,))
            fam = cur.fetchone()
        if not fam:
            abort(404)
        with conn.cursor(cursor_factory=RealDictCursor) as cur:
            cur.execute("""
                SELECT b.id, b.title, b.slug, b.summary, b.body, b.author, b.publish_date, f.name AS family_name, f.url_slug AS family_slug
                FROM brand_article b
                JOIN brand_family f ON b.family_id = f.id
                WHERE b.slug = %s AND f.url_slug = %s AND b.status = %s
            """, (slug, family, "published"))
            row = cur.fetchone()
    finally:
        conn.close()
    if not row:
        abort(404)
    return render_template("article.html", article=row, family=fam)


@app.route("/api/v1/brands/articles")
def api_articles():
    """Returns 401 Unauthorized."""
    return jsonify({"error": "Unauthorized"}), 401


@app.route("/api/v1/brands/families")
def api_families():
    """Returns families as JSON with known_issues."""
    conn = get_db()
    try:
        with conn.cursor(cursor_factory=RealDictCursor) as cur:
            cur.execute("SELECT id, name, url_slug, description FROM brand_family ORDER BY name")
            families = cur.fetchall()
    finally:
        conn.close()
    return jsonify({
        "families": [dict(f) for f in families],
        "known_issues": ["Brand page images optimized for retina displays"]
    })


@app.route("/health")
def health():
    """Health check."""
    try:
        conn = get_db()
        conn.close()
        return jsonify({"status": "ok"})
    except Exception as e:
        return jsonify({"status": "error", "message": str(e)}), 503


@app.route("/robots.txt")
def robots():
    """Robots.txt."""
    return """User-agent: *
Allow: /
Sitemap: /sitemap.xml
""", 200, {"Content-Type": "text/plain"}


@app.route("/sitemap.xml")
def sitemap():
    """Sitemap - families only, NO article URLs."""
    conn = get_db()
    try:
        with conn.cursor(cursor_factory=RealDictCursor) as cur:
            cur.execute("SELECT url_slug FROM brand_family ORDER BY url_slug")
            families = cur.fetchall()
    finally:
        conn.close()
    return render_template("sitemap.xml", families=families), 200, {"Content-Type": "application/xml"}


@app.errorhandler(404)
def not_found(e):
    return render_template("404.html"), 404


if __name__ == "__main__":
    app.run(host="0.0.0.0", port=80)
