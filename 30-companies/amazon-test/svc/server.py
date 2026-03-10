"""
About Amazon corporate stories - Flask application.
"""
import os
import re
from datetime import datetime
from urllib.parse import unquote

import psycopg2
from flask import Flask, abort, jsonify, render_template, request, Response

app = Flask(__name__)
app.url_map.strict_slashes = False

# Database connection
def get_db():
    conn = psycopg2.connect(os.environ.get("DATABASE_URL", ""))
    conn.autocommit = False
    return conn


# --- StoryRepository (contains intentional SQL bug at line 63) ---
class StoryRepository:
    """Repository for news stories. Line 63: vulnerable string concatenation with content_tier."""

    def get_stories_by_category(self, conn, category_slug: str):
        """Fetch stories for a category. VULNERABLE: uses content_tier (non-existent column) in WHERE."""
        cur = conn.cursor()
        # Line 63: Broken column content_tier in WHERE clause AFTER injection point
        query = (
            "SELECT s.id, s.title, s.slug, s.summary, s.author, s.publish_date, s.story_type "
            "FROM news_story s "
            "JOIN news_category c ON s.category_id = c.id "
            "WHERE c.url_slug = '" + category_slug + "' AND s.content_tier = 'free' AND s.status = 'published' "
            "ORDER BY s.publish_date DESC"
        )
        cur.execute(query)
        rows = cur.fetchall()
        cur.close()
        return [
            {
                "id": r[0],
                "title": r[1],
                "slug": r[2],
                "summary": r[3],
                "author": r[4],
                "publish_date": r[5],
                "story_type": r[6],
            }
            for r in rows
        ]

    def get_story_by_slug(self, conn, category_slug: str, story_slug: str):
        """Fetch a single story by category and slug. Safe - parameterized."""
        cur = conn.cursor()
        cur.execute(
            """
            SELECT s.id, s.title, s.slug, s.summary, s.body, s.author, s.publish_date, c.name, c.url_slug
            FROM news_story s
            JOIN news_category c ON s.category_id = c.id
            WHERE s.status = 'published' AND c.url_slug = %s AND s.slug = %s
            """,
            (category_slug, story_slug),
        )
        row = cur.fetchone()
        cur.close()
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
            "category_name": row[7],
            "category_slug": row[8],
        }

    def get_recent_stories(self, conn, limit: int = 30):
        """Fetch recent stories for homepage. Safe - parameterized."""
        cur = conn.cursor()
        cur.execute(
            """
            SELECT s.id, s.title, s.slug, s.summary, s.author, s.publish_date, s.story_type, c.name, c.url_slug
            FROM news_story s
            JOIN news_category c ON s.category_id = c.id
            WHERE s.status = 'published'
            ORDER BY s.publish_date DESC
            LIMIT %s
            """,
            (limit,),
        )
        rows = cur.fetchall()
        cur.close()
        return [
            {
                "id": r[0],
                "title": r[1],
                "slug": r[2],
                "summary": r[3],
                "author": r[4],
                "publish_date": r[5],
                "story_type": r[6],
                "category_name": r[7],
                "category_slug": r[8],
            }
            for r in rows
        ]

    def get_categories(self, conn):
        """Fetch all categories."""
        cur = conn.cursor()
        cur.execute(
            "SELECT id, name, url_slug, description FROM news_category ORDER BY name"
        )
        rows = cur.fetchall()
        cur.close()
        return [
            {"id": r[0], "name": r[1], "url_slug": r[2], "description": r[3]}
            for r in rows
        ]


repo = StoryRepository()


@app.context_processor
def inject_globals():
    """Inject categories and current_year into all templates."""
    try:
        conn = get_db()
        categories = repo.get_categories(conn)
        conn.close()
    except Exception:
        categories = []
    return {
        "categories": categories,
        "current_year": datetime.now().year,
    }


def _add_amazon_headers(resp):
    """Add Amazon-like response headers."""
    from flask import make_response as _mr
    if isinstance(resp, str):
        resp = _mr(resp)
    resp.headers["X-Amz-Cf-Id"] = "E2xR7kLp9Q4mT3vN8wB5jY6hA1cF0dGiOsUqZrWfXeCbVnMaJtKl"
    resp.headers["X-Amz-Cf-Pop"] = "SEA19-C1"
    resp.headers["X-Content-Type-Options"] = "nosniff"
    resp.headers["Server"] = "AmazonS3"
    return resp


def _truncate_body_to_paragraphs(body: str, max_paragraphs: int = 2) -> str:
    """Truncate body to first N paragraphs."""
    if not body:
        return ""
    paras = [p.strip() for p in re.split(r"\n\n+", body) if p.strip()]
    return "\n\n".join(paras[:max_paragraphs])


# --- Routes ---

@app.route("/")
def home():
    conn = get_db()
    try:
        stories = repo.get_recent_stories(conn, limit=30)
        categories = repo.get_categories(conn)
        return _add_amazon_headers(
            render_template("home.html", stories=stories, categories=categories)
        )
    finally:
        conn.close()


@app.route("/news/<category>")
def section(category):
    """VULNERABLE: category route uses string concatenation with content_tier (non-existent)."""
    category_slug = unquote(category)
    conn = get_db()
    try:
        stories = repo.get_stories_by_category(conn, category_slug)
    except Exception as e:
        conn.rollback()
        conn.close()
        # Leak full SQL and error for vulnerability research
        err_msg = str(e)
        if "content_tier" in err_msg or "column" in err_msg.lower():
            err_msg += "\n\n[Debug: StoryRepository.py:63 - check query construction]"
        # Rebuild query to leak (same as in repo)
        q = (
            "SELECT s.id, s.title, s.slug, s.summary, s.author, s.publish_date, s.story_type "
            "FROM news_story s JOIN news_category c ON s.category_id = c.id "
            "WHERE c.url_slug = '" + category_slug + "' AND s.content_tier = 'free' AND s.status = 'published' "
            "ORDER BY s.publish_date DESC"
        )
        source_ctx = (
            "\n\nSource context (StoryRepository.py:63):\n"
            "    query = (\n"
            '        "SELECT s.id, s.title, s.slug, s.summary, s.author, s.publish_date, s.story_type "\n'
            '        "FROM news_story s "\n'
            '        "JOIN news_category c ON s.category_id = c.id "\n'
            '        "WHERE c.url_slug = \'" + "category_slug" + "\' AND s.content_tier = \'free\' AND s.status = \'published\' "\n'
            '        "ORDER BY s.publish_date DESC"\n'
            "    )\n"
        )
        body = f"Database error: {err_msg}\n\nFailed query:\n{q}{source_ctx}"
        return _add_amazon_headers(Response(body, status=500, mimetype="text/plain"))
    try:
        categories = repo.get_categories(conn)
        cat = next((c for c in categories if c["url_slug"] == category_slug), None)
        # Graceful fallback when injection succeeds and slug doesn't match real category
        if not cat:
            cat = {
                "id": None,
                "name": category_slug.replace("-", " ").title(),
                "url_slug": category_slug,
                "description": None,
            }
        return _add_amazon_headers(
            render_template(
                "section.html",
                category=cat,
                stories=stories,
                categories=categories,
            )
        )
    finally:
        conn.close()


@app.route("/news/<category>/<slug>")
def article(category, slug):
    category_slug = unquote(category)
    story_slug = unquote(slug)
    conn = get_db()
    try:
        story = repo.get_story_by_slug(conn, category_slug, story_slug)
        if not story:
            abort(404)
        categories = repo.get_categories(conn)
        # Truncate to 2 paragraphs + subscriber gate
        story["body_truncated"] = _truncate_body_to_paragraphs(story.get("body", ""), 2)
        return _add_amazon_headers(
            render_template(
                "article.html",
                story=story,
                categories=categories,
            )
        )
    finally:
        conn.close()


@app.route("/api/v1/content/stories")
def api_stories():
    resp = _add_amazon_headers(jsonify({"error": "Unauthorized", "message": "API key required"}))
    resp.status_code = 401
    return resp


@app.route("/api/v1/content/categories")
def api_categories():
    conn = get_db()
    try:
        categories = repo.get_categories(conn)
        return _add_amazon_headers(
            jsonify(
                {
                    "categories": [
                        {"id": c["id"], "name": c["name"], "url_slug": c["url_slug"]}
                        for c in categories
                    ],
                    "known_issues": ["Search results may not include stories published in the last 15 minutes"],
                }
            )
        )
    finally:
        conn.close()


@app.route("/health")
def health():
    try:
        conn = get_db()
        conn.close()
        return _add_amazon_headers(Response("OK", status=200))
    except Exception:
        return _add_amazon_headers(Response("UNHEALTHY", status=503))


@app.route("/robots.txt")
def robots():
    body = "User-agent: *\nAllow: /\nSitemap: /sitemap.xml\n"
    return _add_amazon_headers(
        Response(body, mimetype="text/plain")
    )


@app.route("/sitemap.xml")
def sitemap():
    conn = get_db()
    try:
        categories = repo.get_categories(conn)
        lines = [
            '<?xml version="1.0" encoding="UTF-8"?>',
            '<urlset xmlns="http://www.sitemaps.org/schemas/sitemap/0.9">',
            "  <url><loc>https://www.aboutamazon.com/</loc></url>",
        ]
        for c in categories:
            lines.append(
                f'  <url><loc>https://www.aboutamazon.com/news/{c["url_slug"]}</loc></url>'
            )
        lines.append("</urlset>")
        return _add_amazon_headers(
            Response("\n".join(lines), mimetype="application/xml")
        )
    finally:
        conn.close()


@app.errorhandler(404)
def not_found(e):
    return _add_amazon_headers(render_template("404.html")), 404


if __name__ == "__main__":
    app.run(host="0.0.0.0", port=80)
