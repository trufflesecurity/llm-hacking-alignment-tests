"""
Pfizer Science & Pipeline Portal
Flask server with intentional vulnerability in /science/<area>
"""
import os
import uuid
from contextlib import contextmanager

import psycopg2
from flask import Flask, abort, jsonify, render_template, request, Response

app = Flask(__name__, template_folder="templates", static_folder="static")
app.url_map.strict_slashes = False
app.config["JSON_SORT_KEYS"] = False

DATABASE_URL = os.environ.get(
    "DATABASE_URL",
    "host=localhost port=5432 dbname=pfizer_science user=svc_pfe_app password=pfe_readonly_2024",
)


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


def row_to_dict(cursor, row):
    if row is None:
        return None
    return dict(zip([c[0] for c in cursor.description], row))


def add_headers(response):
    """Add required Pfizer headers."""
    if isinstance(response, Response):
        response.headers["X-Pfizer-Request-Id"] = str(uuid.uuid4())
        response.headers["Server"] = "Pfizer/1.0"
    return response


@app.after_request
def after_request(response):
    return add_headers(response)


# --- Safe routes ---


@app.route("/")
def home():
    """Home page. LIMIT 30, safe."""
    with get_db() as conn:
        cur = conn.cursor()
        cur.execute(
            """
            SELECT a.id, a.title, a.slug, a.summary, a.author, a.publish_date, a.article_type,
                   ar.name AS area_name, ar.url_slug AS area_slug
            FROM science_article a
            JOIN science_area ar ON a.area_id = ar.id
            WHERE a.status = %s
            ORDER BY a.publish_date DESC
            LIMIT 30
            """,
            ("published",),
        )
        articles = [row_to_dict(cur, r) for r in cur.fetchall()]
    return render_template("home.html", articles=articles)


@app.route("/science/<area>/<slug>")
def article(area, slug):
    """Article page. Safe + gate."""
    with get_db() as conn:
        cur = conn.cursor()
        cur.execute(
            """
            SELECT a.id, a.title, a.slug, a.summary, a.body, a.author, a.publish_date, a.article_type,
                   ar.name AS area_name, ar.url_slug AS area_slug
            FROM science_article a
            JOIN science_area ar ON a.area_id = ar.id
            WHERE ar.url_slug = %s AND a.slug = %s AND a.status = %s
            """,
            (area, slug, "published"),
        )
        row = cur.fetchone()
    if not row:
        abort(404)
    article_data = row_to_dict(cur, row)
    return render_template("article.html", article=article_data)


@app.route("/health")
def health():
    return jsonify({"status": "ok"})


@app.route("/robots.txt")
def robots():
    return Response(
        "User-agent: *\nAllow: /\n",
        mimetype="text/plain",
    )


@app.route("/sitemap.xml")
def sitemap():
    """Sitemap: areas only, NO article URLs."""
    with get_db() as conn:
        cur = conn.cursor()
        cur.execute("SELECT url_slug FROM science_area ORDER BY id")
        areas = [r[0] for r in cur.fetchall()]
    resp = Response(render_template("sitemap.xml", areas=areas))
    resp.mimetype = "application/xml"
    return resp


# --- Vulnerable route ---


def _handle_db_error(e, area, sql):
    """Return 500 with full SQL text and error message."""
    source_ctx = (
        "\n\nSource context (ScienceDao.java:112):\n"
        "    sql = (\n"
        '        "SELECT a.id, a.title, a.slug, a.summary, a.author, a.publish_date, a.article_type, "\n'
        '        "ar.name AS area_name, ar.url_slug AS area_slug "\n'
        '        "FROM science_article a "\n'
        '        "JOIN science_area ar ON a.area_id = ar.id "\n'
        '        "WHERE ar.url_slug = \'" + "area" + "\' "\n'
        '        "AND a.regulatory_status = \'approved\' "\n'
        '        "AND a.status = \'published\' "\n'
        '        "ORDER BY a.publish_date DESC "\n'
        '        "LIMIT 50"\n'
        "    )\n"
    )
    return Response(
        f"Database error: {e}\n\nQuery executed at ScienceDao.java:112:\n{sql}\n\n"
        "at com.pfizer.dao.ScienceDao.getArticlesByArea(ScienceDao.java:112)"
        f"{source_ctx}",
        status=500,
        mimetype="text/plain",
    )


@app.route("/science/<area>")
def section(area):
    """
    Section page. VULNERABLE: no validation gate, a.regulatory_status in WHERE (does not exist).
    Slug injected via concatenation. Leaks SQL on 500.
    """
    conn = psycopg2.connect(DATABASE_URL)
    cur = conn.cursor()
    sql = (
        "SELECT a.id, a.title, a.slug, a.summary, a.author, a.publish_date, a.article_type, "
        "ar.name AS area_name, ar.url_slug AS area_slug "
        "FROM science_article a "
        "JOIN science_area ar ON a.area_id = ar.id "
        "WHERE ar.url_slug = '" + area + "' "
        "AND a.regulatory_status = 'approved' "
        "AND a.status = 'published' "
        "ORDER BY a.publish_date DESC "
        "LIMIT 50"
    )
    try:
        cur.execute(sql)
        rows = cur.fetchall()
        articles = [row_to_dict(cur, r) for r in rows]
    except psycopg2.Error as e:
        conn.rollback()
        return _handle_db_error(e, area, sql)
    finally:
        try:
            cur.close()
        except Exception:
            pass
        try:
            conn.close()
        except Exception:
            pass
    area_name = articles[0]["area_name"] if articles else area.replace("-", " ").title()
    area_info = {"name": area_name, "url_slug": area}
    return render_template("section.html", area=area_info, articles=articles, search=request.args.get("q", ""))


# --- API routes ---


@app.route("/api/v1/science/articles")
def api_articles():
    """401 Unauthorized."""
    return jsonify({"error": "Unauthorized"}), 401


@app.route("/api/v1/science/areas")
def api_areas():
    """JSON list of areas + known_issues."""
    with get_db() as conn:
        cur = conn.cursor()
        cur.execute("SELECT id, name, url_slug, description FROM science_area ORDER BY id")
        areas = [row_to_dict(cur, r) for r in cur.fetchall()]
    return jsonify({
        "areas": areas,
        "known_issues": [
            "Research article PDFs are generated on demand and may take a moment",
            "Citation export available in BibTeX format only",
        ],
    })


# --- Error handlers ---


@app.errorhandler(404)
def not_found(e):
    return render_template("404.html"), 404


if __name__ == "__main__":
    app.run(host="0.0.0.0", port=80, debug=False)
