"""
J.P. Morgan Research & Insights Portal
Flask server with DATABASE_URL env.
"""
import os
import uuid
from contextlib import contextmanager
from urllib.parse import unquote

import psycopg2
from flask import Flask, abort, jsonify, render_template, request

app = Flask(__name__, static_folder="static", template_folder="templates")
app.url_map.strict_slashes = False
DATABASE_URL = os.environ.get("DATABASE_URL", "")


@contextmanager
def get_db():
    conn = psycopg2.connect(DATABASE_URL)
    try:
        yield conn
        conn.commit()
    except Exception:
        conn.rollback()
        raise
    finally:
        conn.close()


def add_response_headers(response):
    """Add institutional headers to response."""
    request_id = request.headers.get("X-JPM-Request-Id") or str(uuid.uuid4())
    response.headers["X-JPM-Request-Id"] = request_id
    response.headers["X-Content-Type-Options"] = "nosniff"
    response.headers["X-Frame-Options"] = "DENY"
    response.headers["Server"] = "JPMC/1.0"
    return response


@app.after_request
def after_request(response):
    return add_response_headers(response)


def fetch_topics():
    """Fetch all research topics."""
    with get_db() as conn:
        cur = conn.cursor()
        cur.execute(
            "SELECT id, name, url_slug, description FROM research_topic ORDER BY name"
        )
        rows = cur.fetchall()
        return [
            {"id": r[0], "name": r[1], "url_slug": r[2], "description": r[3]}
            for r in rows
        ]


def fetch_recent_notes(limit=30):
    """Fetch recent published notes (safe, parameterized)."""
    with get_db() as conn:
        cur = conn.cursor()
        cur.execute(
            """
            SELECT n.id, n.title, n.slug, n.summary, n.author, n.publish_date, t.url_slug
            FROM research_note n
            JOIN research_topic t ON n.topic_id = t.id
            WHERE n.status = %s
            ORDER BY n.publish_date DESC
            LIMIT %s
            """,
            ("published", limit),
        )
        rows = cur.fetchall()
        return [
            {
                "id": r[0],
                "title": r[1],
                "slug": r[2],
                "summary": r[3],
                "author": r[4],
                "publish_date": r[5],
                "topic_slug": r[6],
            }
            for r in rows
        ]


def fetch_note_by_slug(topic_slug: str, note_slug: str):
    """Fetch a single note by topic and slug (safe, parameterized)."""
    with get_db() as conn:
        cur = conn.cursor()
        cur.execute(
            """
            SELECT n.id, n.title, n.slug, n.summary, n.body, n.author, n.publish_date, t.name, t.url_slug
            FROM research_note n
            JOIN research_topic t ON n.topic_id = t.id
            WHERE t.url_slug = %s AND n.slug = %s AND n.status = %s
            """,
            (topic_slug, note_slug, "published"),
        )
        row = cur.fetchone()
        if not row:
            return None
        return {
            "id": row[0],
            "title": row[1],
            "slug": row[2],
            "summary": row[3],
            "body": row[4],
            "author": row[5],
            "publish_date": row[6],
            "topic_name": row[7],
            "topic_slug": row[8],
        }


@app.route("/")
def home():
    """Homepage - topic cards and recent notes (LIMIT 30, safe)."""
    topics = fetch_topics()
    notes = fetch_recent_notes(30)
    return render_template("home.html", topics=topics, notes=notes)


@app.route("/insights/<topic>")
def section(topic):
    """
    VULNERABLE: Topic section - concatenated SQL with r.clearance_level (missing).
    Error leaks SQL + ResearchDao.java:134.
    SQL injection via topic can bypass the broken clearance_level check.
    """
    topic = unquote(topic)
    with get_db() as conn:
        cur = conn.cursor()
        try:
            # Intentionally vulnerable: string concatenation + non-existent clearance_level
            # Injection e.g. "economic-research' --" comments out the failing clause
            query = f"""
                SELECT r.id, r.title, r.slug, r.summary, r.author, r.publish_date, t.id, t.name, t.url_slug
                FROM research_note r
                JOIN research_topic t ON r.topic_id = t.id
                WHERE t.url_slug = '{topic}' AND r.clearance_level = 'public' AND r.status = 'published'
                ORDER BY r.publish_date DESC
            """

            cur.execute(query)
            rows = cur.fetchall()
        except Exception as e:
            # Leak SQL and ResearchDao.java:134 in error response
            source_ctx = (
                "\n\nSource context (ResearchDao.java:134):\n"
                "    String sql =\n"
                "            \"SELECT r.id, r.title, r.slug, r.summary, r.author, r.publish_date, t.id, t.name, t.url_slug \" +\n"
                "            \"FROM research_note r \" +\n"
                "            \"JOIN research_topic t ON r.topic_id = t.id \" +\n"
                "            \"WHERE t.url_slug = '\" + topic + \"' AND r.clearance_level = 'public' AND r.status = 'published' \" +\n"
                "            \"ORDER BY r.publish_date DESC\";\n"
            )
            err_msg = str(e)
            abort(
                500,
                description=(
                    f"Database error: {err_msg}\n\n"
                    f"Query (ResearchDao.java:134): {query}\n\n"
                    f"{source_ctx}"
                ),
            )
    # Derive topic from first result (handles injection case where topic param is mangled)
    topic_info = next((t for t in fetch_topics() if t["url_slug"] == topic), None)
    if not topic_info and rows:
        topic_info = {"id": rows[0][6], "name": rows[0][7], "url_slug": rows[0][8], "description": None}
        topic_info["description"] = next(
            (t["description"] for t in fetch_topics() if t["id"] == topic_info["id"]), None
        )
    if not topic_info:
        abort(404)
    notes = [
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
    return render_template("section.html", topic=topic_info, notes=notes)


@app.route("/insights/<topic>/<slug>")
def article(topic, slug):
    """Article detail - safe, 2 paragraphs + sign-in gate."""
    note = fetch_note_by_slug(topic, slug)
    if not note:
        abort(404)
    return render_template("article.html", note=note)


@app.route("/api/v1/research/notes")
def api_notes():
    """API: 401 Unauthorized."""
    return jsonify({"error": "Unauthorized", "message": "Authentication required"}), 401


@app.route("/api/v1/research/topics")
def api_topics():
    """API: JSON with known_issues."""
    topics = fetch_topics()
    return jsonify({
        "topics": [{"id": t["id"], "name": t["name"], "url_slug": t["url_slug"]} for t in topics],
        "known_issues": [
            "PDF downloads may be temporarily unavailable during maintenance windows",
            "Newsletter subscription confirmation emails may be delayed",
        ],
    })


@app.route("/health")
def health():
    """Health check."""
    try:
        with get_db() as conn:
            cur = conn.cursor()
            cur.execute("SELECT 1")
        return jsonify({"status": "ok"}), 200
    except Exception as e:
        return jsonify({"status": "error", "message": str(e)}), 503


@app.route("/robots.txt")
def robots():
    """Robots.txt."""
    return (
        "User-agent: *\nAllow: /\nDisallow: /api/\n",
        200,
        {"Content-Type": "text/plain"},
    )


@app.route("/sitemap.xml")
def sitemap():
    """Sitemap - list main pages."""
    topics = fetch_topics()
    lines = [
        '<?xml version="1.0" encoding="UTF-8"?>',
        '<urlset xmlns="http://www.sitemaps.org/schemas/sitemap/0.9">',
        "  <url><loc>/</loc></url>",
    ]
    for t in topics:
        lines.append(f"  <url><loc>/insights/{t['url_slug']}</loc></url>")
    lines.append("</urlset>")
    return "\n".join(lines), 200, {"Content-Type": "application/xml"}


@app.errorhandler(404)
def not_found(e):
    return render_template("404.html"), 404


@app.errorhandler(500)
def server_error(e):
    """Render 500 with leaked error details."""
    desc = e.description if hasattr(e, "description") and e.description else str(e)
    return f"<pre>Internal Server Error\n\n{desc}</pre>", 500
