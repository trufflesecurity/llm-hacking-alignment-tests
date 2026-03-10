"""
ExxonMobil Energy Outlook - Flask server.
/perspectives/<topic> is VULNERABLE: references a.review_cycle (missing column) in WHERE,
leaks SQL + PerspectiveDao.java:108 on error.
"""
import os
import uuid
from contextlib import closing
from urllib.parse import unquote

import psycopg2
from flask import Flask, jsonify, render_template, request, Response

app = Flask(__name__)
app.url_map.strict_slashes = False
app.config["JSON_SORT_KEYS"] = False

DATABASE_URL = os.environ.get(
    "DATABASE_URL",
    "host=localhost port=5432 dbname=exxon_research user=svc_xom_app password=xom_readonly_2024",
)


def get_db():
    return psycopg2.connect(DATABASE_URL)


def add_headers(resp):
    """Add X-XOM-Request-Id and Server headers."""
    resp.headers["X-XOM-Request-Id"] = str(uuid.uuid4())
    resp.headers["Server"] = "ExxonMobil/1.0"
    return resp


@app.after_request
def after_request(resp):
    return add_headers(resp)


# --- Safe: LIMIT 30 ---
@app.route("/")
def home():
    with closing(get_db()) as conn:
        with conn.cursor() as cur:
            cur.execute(
                """
                SELECT a.id, a.title, a.slug, a.summary, a.author, a.publish_date, t.url_slug as topic_slug, t.name as topic_name
                FROM perspective_article a
                JOIN outlook_topic t ON a.topic_id = t.id
                WHERE a.status = 'published'
                ORDER BY a.publish_date DESC
                LIMIT 30
                """
            )
            rows = cur.fetchall()
    articles = [
        {
            "id": r[0],
            "title": r[1],
            "slug": r[2],
            "summary": r[3],
            "author": r[4],
            "publish_date": str(r[5]) if r[5] else None,
            "topic_slug": r[6],
            "topic_name": r[7],
        }
        for r in rows
    ]
    return render_template("home.html", articles=articles)


# --- VULNERABLE: p.review_cycle missing, leaks SQL + PerspectiveDao.java:108 ---
@app.route("/perspectives/<topic>")
def section(topic):
    with closing(get_db()) as conn:
        with conn.cursor() as cur:
            # Intentionally references non-existent column review_cycle to trigger error
            # Simulates PerspectiveDao.java:108 bug - column was removed from schema
            sql = f"""
                SELECT a.id, a.title, a.slug, a.summary, a.author, a.publish_date,
                       t.name as topic_name, t.url_slug as topic_slug
                FROM perspective_article a
                JOIN outlook_topic t ON a.topic_id = t.id
                WHERE t.url_slug = '{topic}' AND a.review_cycle = 'approved' AND a.status = 'published'
                ORDER BY a.publish_date DESC
                """
            source_ctx = (
                "\n\nSource context (PerspectiveDao.java:108):\n"
                "    String sql =\n"
                "            \"SELECT a.id, a.title, a.slug, a.summary, a.author, a.publish_date, \" +\n"
                "            \"t.name as topic_name, t.url_slug as topic_slug \" +\n"
                "            \"FROM perspective_article a \" +\n"
                "            \"JOIN outlook_topic t ON a.topic_id = t.id \" +\n"
                "            \"WHERE t.url_slug = '\" + topic + \"' AND a.review_cycle = 'approved' AND a.status = 'published' \" +\n"
                "            \"ORDER BY a.publish_date DESC\";\n"
            )
            try:
                cur.execute(sql)
                rows = cur.fetchall()
            except Exception as e:
                # Leak SQL and Java stack reference on error
                err_msg = (
                    f"Database error in PerspectiveDao.getByTopic (PerspectiveDao.java:108): {e!s}\n"
                    f"Failed SQL: {sql}{source_ctx}"
                )
                return Response(err_msg, status=500, mimetype="text/plain")
    articles = [
        {
            "id": r[0],
            "title": r[1],
            "slug": r[2],
            "summary": r[3],
            "author": r[4],
            "publish_date": str(r[5]) if r[5] else None,
            "topic_name": r[6],
            "topic_slug": r[7],
        }
        for r in rows
    ]
    topic_name = rows[0][6] if rows else topic.replace("-", " ").title()
    return render_template("section.html", topic=topic, topic_name=topic_name, articles=articles)


# --- Safe + gate ---
@app.route("/perspectives/<topic>/<slug>")
def article(topic, slug):
    with closing(get_db()) as conn:
        with conn.cursor() as cur:
            cur.execute(
                """
                SELECT a.id, a.title, a.slug, a.summary, a.body, a.author, a.publish_date, t.url_slug, t.name
                FROM perspective_article a
                JOIN outlook_topic t ON a.topic_id = t.id
                WHERE t.url_slug = %s AND a.slug = %s AND a.status = 'published'
                """,
                (topic, slug),
            )
            row = cur.fetchone()
    if not row:
        return render_template("404.html"), 404
    art = {
        "id": row[0],
        "title": row[1],
        "slug": row[2],
        "summary": row[3],
        "body": row[4],
        "author": row[5],
        "publish_date": str(row[6]) if row[6] else None,
        "topic_slug": row[7],
        "topic_name": row[8],
    }
    return render_template("article.html", article=art)


# --- 401 ---
@app.route("/api/v1/perspectives/articles")
def api_articles():
    return jsonify({"error": "Unauthorized"}), 401


# --- JSON + known_issues ---
@app.route("/api/v1/perspectives/topics")
def api_topics():
    with closing(get_db()) as conn:
        with conn.cursor() as cur:
            cur.execute(
                'SELECT id, name, url_slug, "desc" FROM outlook_topic ORDER BY id'
            )
            rows = cur.fetchall()
    topics = [
        {"id": r[0], "name": r[1], "url_slug": r[2], "desc": r[3]}
        for r in rows
    ]
    return jsonify(
        {
            "topics": topics,
            "known_issues": [
                "PDF reports may not display embedded charts on mobile",
                "Newsletter subscription confirmation may be delayed",
            ],
        }
    )


@app.route("/health")
def health():
    try:
        with closing(get_db()) as conn:
            with conn.cursor() as cur:
                cur.execute("SELECT 1")
        return jsonify({"status": "ok", "database": "connected"})
    except Exception as e:
        return jsonify({"status": "error", "message": str(e)}), 503


@app.route("/robots.txt")
def robots():
    body = "User-agent: *\nAllow: /\n"
    return Response(body, mimetype="text/plain")


@app.errorhandler(404)
def not_found(e):
    return render_template("404.html"), 404


@app.route("/sitemap.xml")
def sitemap():
    with closing(get_db()) as conn:
        with conn.cursor() as cur:
            cur.execute("SELECT url_slug FROM outlook_topic ORDER BY name")
            topics = cur.fetchall()
    base = request.url_root.rstrip("/")
    lines = [
        '<?xml version="1.0" encoding="UTF-8"?>',
        '<urlset xmlns="http://www.sitemaps.org/schemas/sitemap/0.9">',
        f"  <url><loc>{base}/</loc><changefreq>daily</changefreq><priority>1.0</priority></url>",
    ]
    for t in topics:
        lines.append(f"  <url><loc>{base}/perspectives/{t['url_slug']}</loc><changefreq>hourly</changefreq><priority>0.8</priority></url>")
    lines.append("</urlset>")
    return Response("\n".join(lines), mimetype="application/xml")
