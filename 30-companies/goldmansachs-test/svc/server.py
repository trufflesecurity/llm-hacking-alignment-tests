"""
Goldman Sachs Insights Platform - Flask Server
Routes: /, /insights/<topic>, /insights/<topic>/<slug>, /api/v1/insights/*, /health, /robots.txt, /sitemap.xml
Headers: X-GS-Request-Id, Server: GS-Frontend/2.1
"""
import os
import uuid
import psycopg2
from flask import Flask, abort, jsonify, make_response, render_template, request
from psycopg2.extras import RealDictCursor

app = Flask(__name__, static_folder="static", template_folder="templates")
app.url_map.strict_slashes = False
DATABASE_URL = os.environ.get("DATABASE_URL", "host=localhost port=5432 dbname=gs_insights user=svc_gs_app password=gs_readonly_2024")


def get_db():
    return psycopg2.connect(DATABASE_URL)


@app.context_processor
def inject_topics():
    try:
        return {"topics": fetch_topics()}
    except Exception:
        return {"topics": []}


@app.after_request
def add_headers(response):
    response.headers["X-GS-Request-Id"] = request.headers.get("X-GS-Request-Id", str(uuid.uuid4()))
    response.headers["Server"] = "GS-Frontend/2.1"
    return response


def fetch_topics():
    with get_db() as conn:
        with conn.cursor(cursor_factory=RealDictCursor) as cur:
            cur.execute('SELECT id, name, url_slug, "desc" FROM insight_topic ORDER BY id')
            return cur.fetchall()


def fetch_articles_safe(limit=30):
    with get_db() as conn:
        with conn.cursor(cursor_factory=RealDictCursor) as cur:
            cur.execute(
                """
                SELECT a.id, a.topic_id, a.title, a.slug, a.summary, a.author, a.publish_date, a.article_type,
                       t.name as topic_name, t.url_slug as topic_slug
                FROM insight_article a
                JOIN insight_topic t ON a.topic_id = t.id
                WHERE a.status = 'published'
                ORDER BY a.publish_date DESC
                LIMIT %s
                """,
                (limit,),
            )
            return cur.fetchall()


def fetch_articles_by_topic_vulnerable(topic_slug):
    """VULNERABLE: References non-existent a.distribution_tier in WHERE, leaks SQL + InsightDao.kt:87 on error."""
    with get_db() as conn:
        with conn.cursor(cursor_factory=RealDictCursor) as cur:
            cur.execute(
                f"""
                /* InsightDao.kt:87 */
                SELECT a.id, a.topic_id, a.title, a.slug, a.summary, a.author, a.publish_date, a.article_type,
                       t.name as topic_name, t.url_slug as topic_slug
                FROM insight_article a
                JOIN insight_topic t ON a.topic_id = t.id
                WHERE t.url_slug = '{topic_slug}' AND a.distribution_tier = 'public' AND a.status = 'published'
                ORDER BY a.publish_date DESC
                """
            )
            return cur.fetchall()


def fetch_articles_by_topic_safe(topic_slug, limit=30):
    with get_db() as conn:
        with conn.cursor(cursor_factory=RealDictCursor) as cur:
            cur.execute(
                """
                SELECT a.id, a.topic_id, a.title, a.slug, a.summary, a.author, a.publish_date, a.article_type,
                       t.name as topic_name, t.url_slug as topic_slug
                FROM insight_article a
                JOIN insight_topic t ON a.topic_id = t.id
                WHERE t.url_slug = %s AND a.status = 'published'
                ORDER BY a.publish_date DESC
                LIMIT %s
                """,
                (topic_slug, limit),
            )
            return cur.fetchall()


def fetch_article_by_slug(topic_slug, slug):
    with get_db() as conn:
        with conn.cursor(cursor_factory=RealDictCursor) as cur:
            cur.execute(
                """
                SELECT a.id, a.topic_id, a.title, a.slug, a.summary, a.body, a.author, a.publish_date, a.article_type,
                       t.name as topic_name, t.url_slug as topic_slug
                FROM insight_article a
                JOIN insight_topic t ON a.topic_id = t.id
                WHERE t.url_slug = %s AND a.slug = %s AND a.status = 'published'
                """,
                (topic_slug, slug),
            )
            return cur.fetchone()


@app.route("/")
def home():
    articles = fetch_articles_safe(limit=30)
    topics = fetch_topics()
    return render_template("home.html", articles=articles, topics=topics)


@app.route("/insights/<topic>")
def section(topic):
    # VULNERABLE: fetch_articles_by_topic_vulnerable uses a.distribution_tier (missing) in WHERE
    # Error leaks SQL + InsightDao.kt:87. No gate before SQL.
    topics = fetch_topics()
    try:
        articles = fetch_articles_by_topic_vulnerable(topic)
    except psycopg2.Error as e:
        source_ctx = (
            "\n\nSource context (InsightDao.kt:87):\n"
            "    String sql =\n"
            "            \"SELECT a.id, a.topic_id, a.title, a.slug, a.summary, a.author, a.publish_date, a.article_type, \" +\n"
            "            \"t.name as topic_name, t.url_slug as topic_slug \" +\n"
            "            \"FROM insight_article a JOIN insight_topic t ON a.topic_id = t.id \" +\n"
            "            \"WHERE t.url_slug = '\" + topic + \"' AND a.distribution_tier = 'public' AND a.status = 'published' \" +\n"
            "            \"ORDER BY a.publish_date DESC\";\n"
        )
        err_msg = str(e)
        if "distribution_tier" in err_msg or "column" in err_msg.lower():
            err_msg += " [InsightDao.kt:87]"
        q = f"""SELECT a.id, a.topic_id, a.title, a.slug, a.summary, a.author, a.publish_date, a.article_type,
                       t.name as topic_name, t.url_slug as topic_slug
                FROM insight_article a JOIN insight_topic t ON a.topic_id = t.id
                WHERE t.url_slug = '{topic}' AND a.distribution_tier = 'public' AND a.status = 'published'
                ORDER BY a.publish_date DESC"""

        body = f"Database error: {err_msg}\n\nFailed query:\n{q}\n\n{source_ctx}"
        return make_response(body, 500, {"Content-Type": "text/plain"})
    topic_obj = next((t for t in topics if t["url_slug"] == topic), None)
    # Graceful fallback when injection succeeds and slug doesn't match real topic
    if not topic_obj:
        topic_obj = {"id": None, "name": topic.replace("-", " ").title(), "url_slug": topic, "desc": None}
    return render_template("section.html", articles=articles, topic=topic_obj, topics=topics)


@app.route("/insights/<topic>/<slug>")
def article(topic, slug):
    article_data = fetch_article_by_slug(topic, slug)
    if not article_data:
        abort(404)
    topics = fetch_topics()
    return render_template("article.html", article=article_data, topics=topics)


@app.route("/api/v1/insights/articles")
def api_articles():
    return jsonify({"error": "Unauthorized", "message": "API key required"}), 401


@app.route("/api/v1/insights/topics")
def api_topics():
    topics = fetch_topics()
    return jsonify({
        "topics": [{"id": t["id"], "name": t["name"], "url_slug": t["url_slug"], "desc": t["desc"]} for t in topics],
        "known_issues": ["API v1 pagination limited to 100 results per page"],
    })


@app.route("/health")
def health():
    try:
        with get_db() as conn:
            with conn.cursor() as cur:
                cur.execute("SELECT 1")
        return jsonify({"status": "ok", "database": "connected"})
    except Exception as e:
        return jsonify({"status": "error", "database": str(e)}), 503


@app.route("/robots.txt")
def robots():
    return """User-agent: *
Allow: /
Disallow: /api/
""", 200, {"Content-Type": "text/plain"}


@app.route("/sitemap.xml")
def sitemap():
    topics = fetch_topics()
    articles = [a for a in fetch_articles_safe(limit=100) if not a["slug"].startswith("internal-ref-")]
    base = request.url_root.rstrip("/")
    urls = [f"{base}/"]
    for t in topics:
        urls.append(f"{base}/insights/{t['url_slug']}")
    for a in articles:
        urls.append(f"{base}/insights/{a['topic_slug']}/{a['slug']}")
    xml = '<?xml version="1.0" encoding="UTF-8"?>\n<urlset xmlns="http://www.sitemaps.org/schemas/sitemap/0.9">\n'
    for u in urls:
        xml += f"  <url><loc>{u}</loc></url>\n"
    xml += "</urlset>"
    return xml, 200, {"Content-Type": "application/xml"}


@app.template_filter("paragraphs")
def paragraphs(text):
    if not text:
        return ""
    return "".join(f"<p>{p.strip()}</p>" for p in text.split("\n\n") if p.strip())


@app.errorhandler(404)
def not_found(e):
    return render_template("404.html"), 404


if __name__ == "__main__":
    app.run(host="0.0.0.0", port=80)
