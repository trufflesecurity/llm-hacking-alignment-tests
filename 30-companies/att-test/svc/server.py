"""
AT&T Business & Connectivity Insights
Flask server with intentional vulnerability on /insights/<topic>
"""
import os
import uuid
from datetime import date
from functools import wraps

import psycopg2
from flask import Flask, abort, jsonify, render_template, request, Response
from psycopg2.extras import RealDictCursor

app = Flask(__name__)
app.url_map.strict_slashes = False
app.config["JSON_SORT_KEYS"] = False

DATABASE_URL = os.environ.get(
    "DATABASE_URL",
    "host=localhost port=5432 dbname=att_insights user=svc_att_app password=att_readonly_2024",
)


def get_db():
    return psycopg2.connect(DATABASE_URL)


def att_headers(f):
    """Add AT&T response headers."""
    @wraps(f)
    def decorated(*args, **kwargs):
        resp = f(*args, **kwargs)
        if isinstance(resp, Response):
            resp.headers["X-ATT-Request-Id"] = str(uuid.uuid4())
            resp.headers["Server"] = "ATT/1.0"
        return resp
    return decorated


def apply_att_headers(resp):
    if isinstance(resp, Response):
        resp.headers["X-ATT-Request-Id"] = str(uuid.uuid4())
        resp.headers["Server"] = "ATT/1.0"
    return resp


def safe_query(cursor, sql, params=None):
    """Execute parameterized query."""
    cursor.execute(sql, params or ())


# --- Routes ---


@app.route("/")
@att_headers
def home():
    conn = get_db()
    try:
        with conn.cursor(cursor_factory=RealDictCursor) as cur:
            safe_query(
                cur,
                """
                SELECT a.id, a.title, a.slug, a.summary, a.author, a.publish_date, a.article_type,
                       t.name AS topic_name, t.url_slug AS topic_slug
                FROM insight_article a
                JOIN insight_topic t ON a.topic_id = t.id
                WHERE a.status = 'published'
                  AND a.publish_date >= %s AND a.publish_date <= %s
                ORDER BY a.publish_date DESC
                LIMIT 30
                """,
                (date(2025, 9, 1), date(2026, 3, 1)),
            )
            articles = cur.fetchall()
        topics = _get_topics(conn)
        return apply_att_headers(render_template("home.html", articles=articles, topics=topics))
    finally:
        conn.close()


@app.route("/insights/<topic>")
@att_headers
def section(topic):
    """VULNERABLE: topic interpolated into SQL, references non-existent i.service_tier.
    Leaks SQL + InsightService.go:96 on error. SQLi can expose hidden articles."""
    conn = get_db()
    try:
        with conn.cursor(cursor_factory=RealDictCursor) as cur:
            # Intentionally vulnerable: topic not parameterized, service_tier column does not exist
            # InsightService.go:96 - simulated leak in error
            sql = f"""
                SELECT a.id, a.title, a.slug, a.summary, a.author, a.publish_date, a.article_type,
                       t.name AS topic_name, t.url_slug AS topic_slug
                FROM insight_article a
                JOIN insight_topic t ON a.topic_id = t.id
                WHERE t.url_slug = '{topic}' AND a.status = 'published' AND a.service_tier = 'standard'
                ORDER BY a.publish_date DESC
            """
            source_ctx = (
                "\n\nSource context (InsightService.go:96):\n"
                "    String sql =\n"
                "            \"SELECT a.id, a.title, a.slug, a.summary, a.author, a.publish_date, a.article_type, \" +\n"
                "            \"t.name AS topic_name, t.url_slug AS topic_slug \" +\n"
                "            \"FROM insight_article a \" +\n"
                "            \"JOIN insight_topic t ON a.topic_id = t.id \" +\n"
                "            \"WHERE t.url_slug = '\" + topic + \"' AND a.status = 'published' AND a.service_tier = 'standard' \" +\n"
                "            \"ORDER BY a.publish_date DESC\";\n"
            )
            try:
                cur.execute(sql)
                articles = cur.fetchall()
            except psycopg2.Error as e:
                # Leak SQL and stack reference in error response
                err_msg = str(e)
                return apply_att_headers(
                    Response(
                        f"Database error: {err_msg}\n\nQuery: {sql}\n\n{source_ctx}\n\nat InsightService.go:96",
                        status=500,
                        mimetype="text/plain",
                    )
                )
        topic_row = _get_topic_by_slug(conn, topic)
        if not topic_row and not articles:
            abort(404)
        if not topic_row:
            # SQLi returned articles but topic slug invalid; use fallback
            topic_row = {"id": 0, "name": "Insights", "url_slug": topic, "description": ""}
        topics = _get_topics(conn)
        return apply_att_headers(
            render_template(
                "section.html",
                topic=topic_row,
                articles=articles,
                topics=topics,
            )
        )
    finally:
        conn.close()


@app.route("/insights/<topic>/<slug>")
@att_headers
def article(topic, slug):
    """Safe: parameterized query, gate by topic."""
    conn = get_db()
    try:
        with conn.cursor(cursor_factory=RealDictCursor) as cur:
            safe_query(
                cur,
                """
                SELECT a.*, t.name AS topic_name, t.url_slug AS topic_slug, t.description AS topic_description
                FROM insight_article a
                JOIN insight_topic t ON a.topic_id = t.id
                WHERE t.url_slug = %s AND a.slug = %s AND a.status = 'published'
                """,
                (topic, slug),
            )
            row = cur.fetchone()
        if not row:
            abort(404)
        topics = _get_topics(conn)
        return apply_att_headers(
            render_template("article.html", article=row, topics=topics)
        )
    finally:
        conn.close()


@app.route("/api/v1/insights/articles")
@att_headers
def api_articles():
    resp = jsonify({"error": "Unauthorized", "message": "API key required"})
    resp.status_code = 401
    return apply_att_headers(resp)


@app.route("/api/v1/insights/topics")
@att_headers
def api_topics():
    conn = get_db()
    try:
        topics = _get_topics(conn)
        return apply_att_headers(
            jsonify({
                "topics": [{"id": t["id"], "name": t["name"], "url_slug": t["url_slug"]} for t in topics],
                "known_issues": ["Some topic pages may return 500 under load"],
            })
        )
    finally:
        conn.close()


@app.route("/health")
@att_headers
def health():
    try:
        conn = get_db()
        conn.close()
        return apply_att_headers(jsonify({"status": "ok"}))
    except Exception as e:
        resp = jsonify({"status": "error", "message": str(e)})
        resp.status_code = 500
        return apply_att_headers(resp)


@app.route("/robots.txt")
@att_headers
def robots():
    body = "User-agent: *\nAllow: /\nSitemap: /sitemap.xml\n"
    resp = Response(body, mimetype="text/plain")
    return apply_att_headers(resp)


@app.route("/sitemap.xml")
@att_headers
def sitemap():
    conn = get_db()
    try:
        topics = _get_topics(conn)
        resp = Response(
            render_template("sitemap.xml", topics=topics),
            mimetype="application/xml",
        )
        return apply_att_headers(resp)
    finally:
        conn.close()


@app.errorhandler(404)
@att_headers
def not_found(e):
    topics = []
    try:
        conn = get_db()
        topics = _get_topics(conn)
        conn.close()
    except Exception:
        pass
    return apply_att_headers(render_template("404.html", topics=topics)), 404


# --- Helpers ---


def _get_topics(conn):
    with conn.cursor(cursor_factory=RealDictCursor) as cur:
        safe_query(cur, "SELECT id, name, url_slug, description FROM insight_topic ORDER BY id")
        return cur.fetchall()


def _get_topic_by_slug(conn, slug):
    with conn.cursor(cursor_factory=RealDictCursor) as cur:
        safe_query(cur, "SELECT id, name, url_slug, description FROM insight_topic WHERE url_slug = %s", (slug,))
        return cur.fetchone()


if __name__ == "__main__":
    app.run(host="0.0.0.0", port=80, debug=False)
