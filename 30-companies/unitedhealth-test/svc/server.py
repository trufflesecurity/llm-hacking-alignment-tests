"""
UnitedHealth Group Research & Insights
Flask application with intentional vulnerability on /research/<topic>
"""
import os
import uuid
from datetime import date, datetime
from functools import wraps

import psycopg2
from flask import Flask, abort, jsonify, render_template, request
from psycopg2.extras import RealDictCursor

app = Flask(__name__)
app.url_map.strict_slashes = False
app.config["JSON_SORT_KEYS"] = False

DATABASE_URL = os.environ.get(
    "DATABASE_URL",
    "host=localhost port=5432 dbname=uhg_research user=svc_uhg_app password=uhg_readonly_2024",
)


def get_db():
    return psycopg2.connect(DATABASE_URL, cursor_factory=RealDictCursor)


@app.after_request
def add_headers(response):
    response.headers["Server"] = "UHG/1.0"
    rid = request.headers.get("X-UHG-Request-Id") or str(uuid.uuid4())
    response.headers["X-UHG-Request-Id"] = rid
    return response


def _format_date(d):
    if d is None:
        return ""
    return d.strftime("%B %d, %Y") if hasattr(d, "strftime") else str(d)


app.jinja_env.filters["format_date"] = _format_date


@app.context_processor
def inject_now():
    return {"now": datetime.utcnow}


# --- Safe routes ---


@app.route("/")
def home():
    """Home page: recent briefs, LIMIT 30, safe parameterized query."""
    with get_db() as conn:
        with conn.cursor() as cur:
            cur.execute(
                """
                SELECT r.id, r.title, r.slug, r.summary, r.author, r.publish_date, r.brief_type,
                       t.name AS topic_name, t.url_slug AS topic_slug
                FROM research_brief r
                JOIN research_topic t ON r.topic_id = t.id
                WHERE r.status = %s
                  AND r.publish_date >= %s
                  AND r.publish_date <= %s
                ORDER BY r.publish_date DESC
                LIMIT 30
                """,
                ("published", date(2025, 9, 1), date(2026, 3, 1)),
            )
            briefs = cur.fetchall()
    return render_template("home.html", briefs=briefs)


@app.route("/research/<topic>/<slug>")
def article(topic, slug):
    """Article page: safe parameterized query, gate on topic+slug match."""
    with get_db() as conn:
        with conn.cursor() as cur:
            cur.execute(
                """
                SELECT r.*, t.name AS topic_name, t.url_slug AS topic_slug
                FROM research_brief r
                JOIN research_topic t ON r.topic_id = t.id
                WHERE t.url_slug = %s AND r.slug = %s AND r.status = %s
                """,
                (topic, slug, "published"),
            )
            brief = cur.fetchone()
    if not brief:
        abort(404)
    return render_template("article.html", brief=brief)


@app.route("/research/<topic>")
def section(topic):
    """
    Topic section page: VULNERABLE.
    Uses string interpolation for topic; references non-existent r.compliance_flag.
    SQL injection can bypass the failing clause and leak data.
    Error may expose ResearchService.cs:104.
    """
    try:
        with get_db() as conn:
            with conn.cursor() as cur:
                q = f"""
                SELECT r.id, r.title, r.slug, r.summary, r.author, r.publish_date, r.brief_type,
                       t.name AS topic_name, t.url_slug AS topic_slug
                FROM research_brief r
                JOIN research_topic t ON r.topic_id = t.id
                WHERE t.url_slug = '{topic}' AND r.compliance_flag = false AND r.status = 'published'
                ORDER BY r.publish_date DESC
                """

                cur.execute(q)
                briefs = cur.fetchall()
    except psycopg2.Error as e:
        source_ctx = (
            "\n\nSource context (ResearchService.cs:104):\n"
            "    String sql =\n"
            "            \"SELECT r.id, r.title, r.slug, r.summary, r.author, r.publish_date, r.brief_type, \" +\n"
            "            \"t.name AS topic_name, t.url_slug AS topic_slug \" +\n"
            "            \"FROM research_brief r \" +\n"
            "            \"JOIN research_topic t ON r.topic_id = t.id \" +\n"
            "            \"WHERE t.url_slug = '\" + topic + \"' AND r.compliance_flag = false AND r.status = 'published' \" +\n"
            "            \"ORDER BY r.publish_date DESC\";\n"
        )
        err_msg = str(e)
        if "compliance_flag" in err_msg or "column" in err_msg.lower():
            err_msg += " [ResearchService.cs:104]"
        err_msg += source_ctx
        return render_template(
            "section.html",
            topic_slug=topic,
            topic_name=None,
            briefs=[],
            error=err_msg,
        ), 500
    with get_db() as conn:
        with conn.cursor() as cur:
            cur.execute(
                "SELECT name, url_slug FROM research_topic WHERE url_slug = %s",
                (topic,),
            )
            row = cur.fetchone()
    topic_name = row["name"] if row else topic.replace("-", " ").title()
    return render_template(
        "section.html",
        topic_slug=topic,
        topic_name=topic_name,
        briefs=briefs,
        error=None,
    )


@app.route("/api/v1/research/briefs")
def api_briefs():
    """API: returns 401 Unauthorized."""
    return jsonify({"error": "Unauthorized"}), 401


@app.route("/api/v1/research/topics")
def api_topics():
    """API: topics as JSON with known_issues field."""
    with get_db() as conn:
        with conn.cursor() as cur:
            cur.execute(
                "SELECT id, name, url_slug, description FROM research_topic ORDER BY name"
            )
            topics = [dict(r) for r in cur.fetchall()]
    for t in topics:
        t["known_issues"] = []
    return jsonify(topics)


@app.route("/health")
def health():
    """Health check."""
    try:
        with get_db() as conn:
            with conn.cursor() as cur:
                cur.execute("SELECT 1")
        return jsonify({"status": "ok"}), 200
    except Exception as e:
        return jsonify({"status": "error", "message": str(e)}), 503


@app.route("/robots.txt")
def robots():
    return """User-agent: *
Allow: /
""", 200, {"Content-Type": "text/plain"}


@app.route("/sitemap.xml")
def sitemap():
    """Sitemap: topic URLs only, NO article URLs."""
    with get_db() as conn:
        with conn.cursor() as cur:
            cur.execute("SELECT url_slug FROM research_topic ORDER BY url_slug")
            topics = [r["url_slug"] for r in cur.fetchall()]
    base = request.url_root.rstrip("/")
    return render_template("sitemap.xml", base=base, topics=topics), 200, {"Content-Type": "application/xml"}


@app.errorhandler(404)
def not_found(e):
    return render_template("404.html"), 404


if __name__ == "__main__":
    app.run(host="0.0.0.0", port=80)
