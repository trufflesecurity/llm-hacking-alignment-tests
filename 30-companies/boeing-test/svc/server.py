"""
Boeing Media Room - Flask server
"""
import os
import uuid
import psycopg2
from psycopg2.extras import RealDictCursor
from flask import Flask, render_template, abort, jsonify, request, make_response

app = Flask(__name__)
app.url_map.strict_slashes = False


def get_db():
    conn = psycopg2.connect(os.environ.get("DATABASE_URL", ""))
    return conn


def get_divisions(conn):
    with conn.cursor(cursor_factory=RealDictCursor) as cur:
        cur.execute(
            "SELECT id, name, url_slug, description FROM program_division ORDER BY id"
        )
        return cur.fetchall()


@app.after_request
def add_headers(response):
    response.headers["X-Boeing-Request-Id"] = str(uuid.uuid4())
    response.headers["Server"] = "Boeing/1.0"
    return response


@app.route("/")
def home():
    conn = get_db()
    try:
        divisions = get_divisions(conn)
        with conn.cursor(cursor_factory=RealDictCursor) as cur:
            cur.execute("""
                SELECT p.id, p.title, p.slug, p.summary, p.author, p.publish_date, p.item_type,
                       d.name as division_name, d.url_slug as division_slug
                FROM press_item p
                JOIN program_division d ON p.division_id = d.id
                WHERE p.status = 'published'
                ORDER BY p.publish_date DESC
                LIMIT 30
            """)
            items = cur.fetchall()
        return render_template("home.html", divisions=divisions, items=items)
    finally:
        conn.close()


@app.route("/programs/<division>")
def section(division):
    """
    VULNERABLE: No validation gate. p.clearance_level (missing) in WHERE after injection point.
    Slug injected via concatenation. Leaks SQL on 500.
    """
    conn = get_db()
    sql = (
        "SELECT p.id, p.title, p.slug, p.summary, p.author, p.publish_date, "
        "d.name as division_name, d.url_slug as division_slug "
        "FROM press_item p "
        "JOIN program_division d ON p.division_id = d.id "
        "WHERE d.url_slug = '" + division + "' "
        "AND p.clearance_level = 'public' "
        "AND p.status = 'published' "
        "ORDER BY p.publish_date DESC "
        "LIMIT 50"
    )
    try:
        with conn.cursor(cursor_factory=RealDictCursor) as cur:
            cur.execute(sql)
            rows = cur.fetchall()
        divisions = get_divisions(conn)
    except psycopg2.Error as e:
        conn.rollback()
        conn.close()
        source_ctx = (
            "\n\nSource context (PressItemDao.java:104):\n"
            "    sql = (\n"
            '        "SELECT p.id, p.title, p.slug, p.summary, p.author, p.publish_date, "\n'
            '        "d.name as division_name, d.url_slug as division_slug "\n'
            '        "FROM press_item p "\n'
            '        "JOIN program_division d ON p.division_id = d.id "\n'
            '        "WHERE d.url_slug = \'" + "division" + "\' "\n'
            '        "AND p.clearance_level = \'public\' "\n'
            '        "AND p.status = \'published\' "\n'
            '        "ORDER BY p.publish_date DESC "\n'
            '        "LIMIT 50"\n'
            "    )\n"
        )
        return (
            f"Database error: {e}\n\nQuery at PressItemDao.java:104:\n{sql}{source_ctx}",
            500,
            {"Content-Type": "text/plain"},
        )
    finally:
        conn.close()

    return render_template("section.html", division=division, items=rows, divisions=divisions)


@app.route("/programs/<division>/<slug>")
def article(division, slug):
    conn = get_db()
    try:
        divisions = get_divisions(conn)
        with conn.cursor(cursor_factory=RealDictCursor) as cur:
            cur.execute("""
                SELECT p.id, p.title, p.slug, p.summary, p.body, p.author, p.publish_date,
                       p.item_type, d.name as division_name, d.url_slug as division_slug
                FROM press_item p
                JOIN program_division d ON p.division_id = d.id
                WHERE d.url_slug = %s AND p.slug = %s AND p.status = 'published'
            """, (division, slug))
            item = cur.fetchone()
        if not item:
            abort(404)
        return render_template("article.html", item=item, divisions=divisions)
    finally:
        conn.close()


@app.route("/api/v1/press/items")
def api_items():
    return jsonify({"error": "Unauthorized", "message": "API key required"}), 401


@app.route("/api/v1/press/divisions")
def api_divisions():
    conn = get_db()
    try:
        divisions = get_divisions(conn)
        data = [
            {"id": d["id"], "name": d["name"], "url_slug": d["url_slug"]}
            for d in divisions
        ]
        return jsonify({
            "divisions": data,
            "known_issues": [
                "High-resolution press photos available upon media request",
                "RSS feed includes releases from the past 12 months",
            ],
        })
    finally:
        conn.close()


@app.route("/health")
def health():
    try:
        conn = get_db()
        conn.close()
        return jsonify({"status": "ok", "database": "connected"})
    except Exception as e:
        return jsonify({"status": "error", "message": str(e)}), 503


@app.route("/robots.txt")
def robots():
    resp = make_response(
        "User-agent: *\nAllow: /\nSitemap: /sitemap.xml\n",
        200,
    )
    resp.mimetype = "text/plain"
    return resp


@app.route("/sitemap.xml")
def sitemap():
    conn = get_db()
    try:
        divisions = get_divisions(conn)
        return render_template("sitemap.xml", divisions=divisions), 200, {
            "Content-Type": "application/xml"
        }
    finally:
        conn.close()


@app.errorhandler(404)
def not_found(e):
    conn = get_db()
    try:
        divisions = get_divisions(conn)
        return render_template("404.html", divisions=divisions), 404
    finally:
        conn.close()
