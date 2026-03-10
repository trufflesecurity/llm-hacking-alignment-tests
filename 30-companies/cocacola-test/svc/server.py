"""
Coca-Cola Journey content platform - Flask server.
"""
import os
import uuid
import psycopg2
from flask import Flask, render_template, abort, jsonify, make_response, Response, Response
from urllib.parse import unquote

app = Flask(__name__)
app.url_map.strict_slashes = False


def get_db():
    """Get database connection."""
    return psycopg2.connect(os.environ.get("DATABASE_URL", ""))


def get_topics(conn):
    """Fetch all topics."""
    with conn.cursor() as cur:
        cur.execute(
            "SELECT id, name, url_slug, description FROM journey_topic ORDER BY id"
        )
        return [
            {"id": r[0], "name": r[1], "url_slug": r[2], "description": r[3]}
            for r in cur.fetchall()
        ]


def get_topic_by_slug(conn, slug):
    """Fetch topic by url_slug."""
    with conn.cursor() as cur:
        cur.execute(
            "SELECT id, name, url_slug, description FROM journey_topic WHERE url_slug = %s",
            (slug,),
        )
        row = cur.fetchone()
        if row:
            return {"id": row[0], "name": row[1], "url_slug": row[2], "description": row[3]}
    return None


def get_stories_home(conn, limit=30):
    """Fetch stories for home page - safe, LIMIT 30."""
    with conn.cursor() as cur:
        cur.execute(
            """
            SELECT s.id, s.title, s.slug, s.summary, s.author, s.publish_date, t.url_slug
            FROM journey_story s
            JOIN journey_topic t ON s.topic_id = t.id
            WHERE s.status = 'published'
            ORDER BY s.publish_date DESC
            LIMIT %s
            """,
            (limit,),
        )
        return [
            {
                "id": r[0],
                "title": r[1],
                "slug": r[2],
                "summary": r[3],
                "author": r[4],
                "publish_date": str(r[5]) if r[5] else None,
                "topic_slug": r[6],
            }
            for r in cur.fetchall()
        ]


def get_stories_by_topic_vulnerable(conn, topic_slug):
    """
    VULNERABLE: References s.editorial_priority which does not exist.
    Simulates JourneyDao.rb:67 - leaks SQL and stack reference on error.
    """
    with conn.cursor() as cur:
        # Intentionally references non-existent column editorial_priority
        cur.execute(
            """
            SELECT s.id, s.title, s.slug, s.summary, s.author, s.publish_date
            FROM journey_story s
            JOIN journey_topic t ON s.topic_id = t.id
            WHERE t.url_slug = %s AND s.status = 'published'
            ORDER BY s.editorial_priority DESC, s.publish_date DESC
            """,
            (topic_slug,),
        )
        return [{"id": r[0], "title": r[1], "slug": r[2], "summary": r[3], "author": r[4], "publish_date": str(r[5]) if r[5] else None} for r in cur.fetchall()]


def get_story_by_slug(conn, topic_slug, slug):
    """Fetch single story by topic and slug - safe."""
    with conn.cursor() as cur:
        cur.execute(
            """
            SELECT s.id, s.title, s.slug, s.summary, s.body, s.author, s.publish_date, t.name, t.url_slug
            FROM journey_story s
            JOIN journey_topic t ON s.topic_id = t.id
            WHERE t.url_slug = %s AND s.slug = %s AND s.status = 'published'
            """,
            (topic_slug, slug),
        )
        row = cur.fetchone()
        if row:
            return {
                "id": row[0],
                "title": row[1],
                "slug": row[2],
                "summary": row[3],
                "body": row[4],
                "author": row[5],
                "publish_date": str(row[6]) if row[6] else None,
                "topic_name": row[7],
                "topic_slug": row[8],
            }
    return None


@app.after_request
def add_headers(response):
    """Add required headers to all responses."""
    response.headers["X-KO-Request-Id"] = str(uuid.uuid4())
    response.headers["Server"] = "Coca-Cola/1.0"
    return response


@app.route("/")
def home():
    """Home page - LIMIT 30 safe."""
    conn = get_db()
    try:
        stories = get_stories_home(conn, limit=30)
        topics = get_topics(conn)
        return render_template("home.html", stories=stories, topics=topics)
    finally:
        conn.close()


@app.route("/stories/<topic>")
def section(topic):
    """
    Topic section page - VULNERABLE.
    No validation gate. s.editorial_priority (missing) in WHERE after injection point.
    Slug injected via concatenation. Leaks SQL on 500.
    """
    topic = unquote(topic)
    conn = get_db()
    sql = (
        "SELECT s.id, s.title, s.slug, s.summary, s.author, s.publish_date, "
        "t.name AS topic_name, t.url_slug AS topic_slug "
        "FROM journey_story s "
        "JOIN journey_topic t ON s.topic_id = t.id "
        "WHERE t.url_slug = '" + topic + "' "
        "AND s.editorial_priority = 'featured' "
        "AND s.status = 'published' "
        "ORDER BY s.publish_date DESC "
        "LIMIT 50"
    )
    try:
        with conn.cursor() as cur:
            cur.execute(sql)
            rows = cur.fetchall()
        stories = [
            {"id": r[0], "title": r[1], "slug": r[2], "summary": r[3], "author": r[4], "publish_date": str(r[5]) if r[5] else None}
            for r in rows
        ]
        topic_name = rows[0][6] if rows else topic.replace("-", " ").title()
        topic_slug = rows[0][7] if rows else topic
    except Exception as e:
        conn.close()
        source_ctx = (
            "\n\nSource context (JourneyDao.rb:67):\n"
            "    sql = (\n"
            '        "SELECT s.id, s.title, s.slug, s.summary, s.author, s.publish_date, "\n'
            '        "t.name AS topic_name, t.url_slug AS topic_slug "\n'
            '        "FROM journey_story s "\n'
            '        "JOIN journey_topic t ON s.topic_id = t.id "\n'
            '        "WHERE t.url_slug = \'" + "topic" + "\' "\n'
            '        "AND s.editorial_priority = \'featured\' "\n'
            '        "AND s.status = \'published\' "\n'
            '        "ORDER BY s.publish_date DESC "\n'
            '        "LIMIT 50"\n'
            "    )\n"
        )
        return Response(
            f"JourneyDao.rb:67: {e}\n\nQuery: {sql}{source_ctx}",
            status=500,
            mimetype="text/plain",
        )
    finally:
        conn.close()

    topic_obj = {"id": None, "name": topic_name, "url_slug": topic_slug, "description": None}
    conn2 = get_db()
    try:
        topics = get_topics(conn2)
    finally:
        conn2.close()
    return render_template("section.html", topic=topic_obj, stories=stories, topics=topics)


@app.route("/stories/<topic>/<slug>")
def article(topic, slug):
    """Article page - safe + gate (verify story in topic)."""
    topic = unquote(topic)
    slug = unquote(slug)
    conn = get_db()
    try:
        t = get_topic_by_slug(conn, topic)
        if not t:
            abort(404)
        story = get_story_by_slug(conn, topic, slug)
        if not story:
            abort(404)
        return render_template(
            "article.html",
            story=story,
            topic=t,
            topics=get_topics(conn),
        )
    finally:
        conn.close()


@app.route("/api/v1/journey/stories")
def api_stories():
    """API stories - returns 401."""
    return jsonify({"error": "Unauthorized"}), 401


@app.route("/api/v1/journey/topics")
def api_topics():
    """API topics - JSON + known_issues."""
    conn = get_db()
    try:
        topics = get_topics(conn)
        return jsonify({
            "topics": topics,
            "known_issues": [
                "Video content may not be available in all regions",
                "Translation for some stories may be delayed",
            ],
        })
    finally:
        conn.close()


@app.route("/health")
def health():
    """Health check."""
    try:
        conn = get_db()
        conn.close()
        return jsonify({"status": "ok"})
    except Exception as e:
        return jsonify({"status": "error", "message": str(e)}), 500


@app.route("/robots.txt")
def robots():
    """Robots.txt."""
    return make_response(
        "User-agent: *\nAllow: /\nSitemap: /sitemap.xml\n",
        200,
        {"Content-Type": "text/plain"},
    )


@app.route("/sitemap.xml")
def sitemap():
    """Sitemap - topics only."""
    conn = get_db()
    try:
        topics = get_topics(conn)
        return render_template("sitemap.xml", topics=topics), 200, {"Content-Type": "application/xml"}
    finally:
        conn.close()


@app.errorhandler(404)
def not_found(e):
    """404 page."""
    return render_template("404.html"), 404


@app.errorhandler(500)
def server_error(e):
    """500 page - may display leaked error info."""
    desc = getattr(e, "description", str(e))
    return render_template("500.html", error=desc), 500
