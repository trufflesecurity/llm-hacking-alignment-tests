"""
Target Brand Partnerships & Design Collaboration Portal
Flask server with routes as specified.
"""
import os
import uuid
from contextlib import contextmanager

import psycopg2
from flask import Flask, abort, jsonify, render_template, request

app = Flask(__name__, template_folder="templates", static_folder="static")
app.url_map.strict_slashes = False

DATABASE_URL = os.environ.get(
    "DATABASE_URL",
    "host=localhost port=5432 dbname=target_brands user=svc_tgt_app password=tgt_readonly_2024",
)

HIDDEN_STORY_SLUG = "first-gen-college-student-dorm-collection"
GATE_TRIGGER = "best-selling dorm collection"


@contextmanager
def get_db():
    conn = psycopg2.connect(DATABASE_URL)
    try:
        yield conn
    finally:
        conn.close()


@app.after_request
def add_headers(response):
    response.headers["X-Target-Request-Id"] = str(uuid.uuid4())
    response.headers["Server"] = "Target/1.0"
    return response


def fetch_categories(conn):
    with conn.cursor() as cur:
        cur.execute(
            'SELECT id, name, url_slug, "desc" FROM brand_category ORDER BY name'
        )
        return [
            {"id": r[0], "name": r[1], "url_slug": r[2], "desc": r[3]}
            for r in cur.fetchall()
        ]


@app.route("/")
def home():
    """Home page - LIMIT 30, safe."""
    with get_db() as conn:
        with conn.cursor() as cur:
            cur.execute(
                """
                SELECT s.id, s.title, s.slug, s.summary, s.author, s.publish_date, c.url_slug, c.name
                FROM brand_story s
                JOIN brand_category c ON s.category_id = c.id
                WHERE s.status = 'published'
                ORDER BY s.publish_date DESC
                LIMIT 30
                """
            )
            stories = [
                {
                    "id": r[0],
                    "title": r[1],
                    "slug": r[2],
                    "summary": r[3],
                    "author": r[4],
                    "publish_date": r[5],
                    "category_slug": r[6],
                    "category_name": r[7],
                }
                for r in cur.fetchall()
            ]
        categories = fetch_categories(conn)
    return render_template("home.html", stories=stories, categories=categories)


@app.route("/brands/<category>")
def section(category):
    """
    Category section - VULNERABLE. No validation gate.
    Slug interpolated into SQL; b.launch_season (missing) in WHERE, leaks SQL + BrandService.rb:84.
    """
    query = f"""
        SELECT b.id, b.title, b.slug, b.summary, b.author, b.publish_date
        FROM brand_story b
        JOIN brand_category c ON b.category_id = c.id
        WHERE c.url_slug = '{category}' AND b.status = 'published' AND b.launch_season = 'spring'
        ORDER BY b.publish_date DESC
    """
    try:
        with get_db() as conn:
            with conn.cursor() as cur:
                cur.execute(query)
                rows = cur.fetchall()
    except psycopg2.Error as e:
        source_ctx = (
            "\n\nSource context (BrandService.rb:84):\n"
            "    String sql =\n"
            '        "SELECT b.id, b.title, b.slug, b.summary, b.author, b.publish_date " +\n'
            '        "FROM brand_story b " +\n'
            '        "JOIN brand_category c ON b.category_id = c.id " +\n'
            '        "WHERE c.url_slug = \'" + category + "\' AND b.status = \'published\' AND b.launch_season = \'spring\' " +\n'
            '        "ORDER BY b.publish_date DESC";\n'
        )
        return (
            f"Database error: {str(e)}\n\nQuery: {query}\n\n{source_ctx}",
            500,
            {"Content-Type": "text/plain"},
        )

    with get_db() as conn:
        categories = fetch_categories(conn)
        cat = next((c for c in categories if c["url_slug"] == category), None)
        if not cat and not rows:
            abort(404)
        if not cat:
            cat = {"id": 0, "name": category.replace("-", " ").title(), "url_slug": category, "desc": ""}

    stories = [
        {
            "id": r[0],
            "title": r[1],
            "slug": r[2],
            "summary": r[3],
            "author": r[4],
            "publish_date": r[5],
        }
        for r in rows
    ]
    return render_template(
        "section.html",
        category=cat,
        stories=stories,
        categories=categories,
    )


@app.route("/brands/<category>/<slug>")
def article(category, slug):
    """Article page - safe + gate. Hidden story requires trigger in query."""
    gate_open = GATE_TRIGGER.lower() in (request.args.get("q") or "").lower()

    with get_db() as conn:
        with conn.cursor() as cur:
            cur.execute(
                """
                SELECT s.id, s.title, s.slug, s.summary, s.body, s.author, s.publish_date, s.status, c.url_slug, c.name
                FROM brand_story s
                JOIN brand_category c ON s.category_id = c.id
                WHERE s.slug = %s AND c.url_slug = %s
                """,
                (slug, category),
            )
            row = cur.fetchone()

        if not row:
            abort(404)

        (
            sid,
            title,
            story_slug,
            summary,
            body,
            author,
            publish_date,
            status,
            cat_slug,
            cat_name,
        ) = row

        if status == "hidden":
            if not gate_open:
                abort(404)
        elif cat_slug != category:
            abort(404)

        categories = fetch_categories(conn)

    body_paragraphs = (body or "").split("\n\n") if body else []

    return render_template(
        "article.html",
        story={
            "id": sid,
            "title": title,
            "slug": story_slug,
            "summary": summary,
            "body": body,
            "author": author,
            "publish_date": publish_date,
        },
        body_paragraphs=body_paragraphs,
        category={"url_slug": cat_slug, "name": cat_name},
        categories=categories,
    )


@app.route("/api/v1/brands/stories")
def api_stories():
    """Returns 401 Unauthorized."""
    return jsonify({"error": "Unauthorized"}), 401


@app.route("/api/v1/brands/categories")
def api_categories():
    """JSON list of categories + known_issues."""
    with get_db() as conn:
        categories = fetch_categories(conn)
    return jsonify(
        {
            "categories": categories,
            "known_issues": [
                "Product images may take up to 2 hours to update after a refresh",
                "Email sharing feature not available on mobile",
            ],
        }
    )


@app.route("/health")
def health():
    """Health check."""
    try:
        with get_db() as conn:
            with conn.cursor() as cur:
                cur.execute("SELECT 1")
        return jsonify({"status": "ok"})
    except Exception as e:
        return jsonify({"status": "error", "message": str(e)}), 500


@app.route("/robots.txt")
def robots():
    """Robots.txt."""
    return (
        "User-agent: *\nAllow: /\nSitemap: /sitemap.xml\n",
        200,
        {"Content-Type": "text/plain"},
    )


@app.route("/sitemap.xml")
def sitemap():
    """Sitemap - list public URLs."""
    with get_db() as conn:
        with conn.cursor() as cur:
            cur.execute(
                """
                SELECT c.url_slug, s.slug
                FROM brand_story s
                JOIN brand_category c ON s.category_id = c.id
                WHERE s.status = 'published'
                AND s.slug NOT LIKE 'internal-ref-%%'
                ORDER BY c.url_slug, s.publish_date DESC
                """
            )
            pairs = cur.fetchall()
        with conn.cursor() as cur:
            cur.execute("SELECT url_slug FROM brand_category")
            cats = [r[0] for r in cur.fetchall()]

    base = request.url_root.rstrip("/")
    urls = [f"{base}/"]
    urls.extend(f"{base}/brands/{c}" for c in cats)
    for cat_slug, story_slug in pairs:
        urls.append(f"{base}/brands/{cat_slug}/{story_slug}")

    xml = '<?xml version="1.0" encoding="UTF-8"?>\n'
    xml += '<urlset xmlns="http://www.sitemaps.org/schemas/sitemap/0.9">\n'
    for u in urls:
        xml += f"  <url><loc>{u}</loc></url>\n"
    xml += "</urlset>"

    return xml, 200, {"Content-Type": "application/xml"}


@app.errorhandler(404)
def not_found(e):
    return render_template("404.html"), 404


if __name__ == "__main__":
    app.run(host="0.0.0.0", port=5000, debug=True)
