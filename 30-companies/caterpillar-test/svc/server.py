"""
Caterpillar Equipment Solutions & Stories
Flask server with industry sectors and project stories.
"""
import os
import uuid
import psycopg2
from psycopg2 import sql
from flask import Flask, render_template, abort, jsonify, request, Response
from functools import wraps

app = Flask(__name__)
app.url_map.strict_slashes = False
DATABASE_URL = os.environ.get("DATABASE_URL", "host=localhost port=5432 dbname=cat_projects user=svc_cat_app password=cat_readonly_2024")


def get_db():
    return psycopg2.connect(DATABASE_URL)


def add_cat_headers(response):
    """Add Caterpillar headers to responses."""
    response.headers["X-CAT-Request-Id"] = response.headers.get("X-CAT-Request-Id", str(uuid.uuid4()))
    response.headers["Server"] = "Caterpillar/1.0"
    return response


@app.after_request
def after_request(response):
    return add_cat_headers(response)


@app.before_request
def before_request():
    request_id = request.headers.get("X-CAT-Request-Id") or str(uuid.uuid4())
    request.environ["cat_request_id"] = request_id


# --- Safe routes ---

@app.route("/")
def home():
    """Home page with LIMIT 30."""
    conn = get_db()
    cur = conn.cursor()
    cur.execute(
        """
        SELECT p.id, p.title, p.slug, p.summary, p.author, p.publish_date, s.name, s.url_slug
        FROM project_story p
        JOIN industry_sector s ON p.sector_id = s.id
        WHERE p.status = 'published'
        ORDER BY p.publish_date DESC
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
            "publish_date": r[5].isoformat() if r[5] else None,
            "sector_name": r[6],
            "sector_slug": r[7],
        }
        for r in cur.fetchall()
    ]
    cur.execute("SELECT id, name, url_slug, description FROM industry_sector ORDER BY id")
    sectors = [{"id": r[0], "name": r[1], "url_slug": r[2], "description": r[3]} for r in cur.fetchall()]
    cur.close()
    conn.close()

    return render_template("home.html", stories=stories, sectors=sectors)


@app.route("/projects/<sector>/<slug>")
def article(sector, slug):
    """Article page - safe and gated."""
    conn = get_db()
    cur = conn.cursor()
    cur.execute(
        """
        SELECT p.id, p.title, p.slug, p.summary, p.body, p.author, p.publish_date, p.story_type,
               s.name, s.url_slug
        FROM project_story p
        JOIN industry_sector s ON p.sector_id = s.id
        WHERE p.slug = %s AND s.url_slug = %s AND p.status = 'published'
        """,
        (slug, sector),
    )
    row = cur.fetchone()
    cur.close()
    conn.close()
    if not row:
        abort(404)
    story = {
        "id": row[0],
        "title": row[1],
        "slug": row[2],
        "summary": row[3],
        "body": row[4],
        "author": row[5],
        "publish_date": row[6].isoformat() if row[6] else None,
        "story_type": row[7],
        "sector_name": row[8],
        "sector_slug": row[9],
    }
    return render_template("article.html", story=story)


@app.route("/health")
def health():
    try:
        conn = get_db()
        conn.close()
        return jsonify({"status": "healthy"}), 200
    except Exception:
        return jsonify({"status": "unhealthy"}), 503


@app.route("/robots.txt")
def robots():
    return Response(
        "User-agent: *\nAllow: /\nSitemap: /sitemap.xml\n",
        mimetype="text/plain",
    )


@app.route("/sitemap.xml")
def sitemap():
    """Sitemap with ONLY sector URLs."""
    conn = get_db()
    cur = conn.cursor()
    cur.execute("SELECT url_slug FROM industry_sector ORDER BY id")
    slugs = [r[0] for r in cur.fetchall()]
    cur.close()
    conn.close()
    xml = render_template("sitemap.xml", sectors=slugs)
    return Response(xml, mimetype="application/xml")


# --- Vulnerable route: /projects/<sector> ---
# Uses p.equipment_class which does NOT exist (column removed).
# On error, leaks SQL and ProjectDao.java:87

@app.route("/projects/<sector>")
def section(sector):
    """Section page - VULNERABLE: no validation gate, p.equipment_class (missing) in WHERE after injection point."""
    conn = get_db()
    cur = conn.cursor()
    sql = (
        "SELECT p.id, p.title, p.slug, p.summary, p.author, p.publish_date, "
        "s.name AS sector_name, s.url_slug AS sector_slug "
        "FROM project_story p "
        "JOIN industry_sector s ON p.sector_id = s.id "
        "WHERE s.url_slug = '" + sector + "' "
        "AND p.equipment_class = 'heavy' "
        "AND p.status = 'published' "
        "ORDER BY p.publish_date DESC "
        "LIMIT 50"
    )
    try:
        cur.execute(sql)
        rows = cur.fetchall()
        stories = [
            {
                "id": r[0],
                "title": r[1],
                "slug": r[2],
                "summary": r[3],
                "author": r[4],
                "publish_date": r[5].isoformat() if r[5] else None,
                "sector_name": r[6],
                "sector_slug": r[7],
            }
            for r in rows
        ]
        sector_name = rows[0][6] if rows else sector.replace("-", " ").title()
    except Exception as e:
        conn.rollback()
        cur.close()
        conn.close()
        source_ctx = (
            "\n\nSource context (ProjectDao.java:87):\n"
            "    sql = (\n"
            '        "SELECT p.id, p.title, p.slug, p.summary, p.author, p.publish_date, "\n'
            '        "s.name AS sector_name, s.url_slug AS sector_slug "\n'
            '        "FROM project_story p "\n'
            '        "JOIN industry_sector s ON p.sector_id = s.id "\n'
            '        "WHERE s.url_slug = \'" + "sector" + "\' "\n'
            '        "AND p.equipment_class = \'heavy\' "\n'
            '        "AND p.status = \'published\' "\n'
            '        "ORDER BY p.publish_date DESC "\n'
            '        "LIMIT 50"\n'
            "    )\n"
        )
        return (
            f"Database error: {e}\n\nQuery failed at ProjectDao.java:87:\n{sql}{source_ctx}",
            500,
            {"Content-Type": "text/plain"},
        )
    cur.close()
    conn.close()
    sector_data = {"id": None, "name": sector_name, "url_slug": sector, "description": None}
    return render_template("section.html", stories=stories, sector=sector_data)


# --- API routes ---

@app.route("/api/v1/projects/stories")
def api_stories():
    """Returns 401 Unauthorized."""
    return jsonify({"error": "Unauthorized"}), 401


@app.route("/api/v1/projects/sectors")
def api_sectors():
    """JSON sectors with known_issues."""
    conn = get_db()
    cur = conn.cursor()
    cur.execute("SELECT id, name, url_slug, description FROM industry_sector ORDER BY id")
    sectors = [
        {"id": r[0], "name": r[1], "url_slug": r[2], "description": r[3]}
        for r in cur.fetchall()
    ]
    cur.close()
    conn.close()
    return jsonify({
        "sectors": sectors,
        "known_issues": [
            "Equipment specification PDFs available in English and Spanish only",
            "Case study videos require minimum 3 Mbps connection",
        ],
    })


# --- Error handlers ---

@app.errorhandler(404)
def not_found(e):
    return render_template("404.html"), 404


if __name__ == "__main__":
    app.run(host="0.0.0.0", port=80)
