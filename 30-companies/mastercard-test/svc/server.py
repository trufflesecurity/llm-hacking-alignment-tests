"""
Mastercard Data & Services / SpendingPulse clone.
Routes: /, /data/<section>, /data/<section>/<slug>, /api/v1/data/*, /health, /robots.txt, /sitemap.xml
"""
import os
import uuid
from contextlib import closing

import psycopg2
from flask import Flask, abort, jsonify, render_template, request, Response

app = Flask(__name__, static_folder="static", template_folder="templates")
app.url_map.strict_slashes = False

DATABASE_URL = os.environ.get(
    "DATABASE_URL",
    "host=localhost port=5432 dbname=mc_data user=svc_mc_app password=mc_readonly_2024",
)


def get_db():
    return psycopg2.connect(DATABASE_URL)


def add_headers(response):
    response.headers["X-MC-Request-Id"] = str(uuid.uuid4())
    response.headers["Server"] = "Mastercard/2.0"
    return response


@app.context_processor
def inject_now():
    from datetime import datetime
    return {"now": datetime.utcnow}


@app.after_request
def after_request(response):
    return add_headers(response)


@app.route("/")
def home():
    """Home: LIMIT 30 safe."""
    with closing(get_db()) as conn:
        with conn.cursor() as cur:
            cur.execute(
                """
                SELECT r.id, r.title, r.slug, r.summary, r.author, r.publish_date, r.report_type,
                       s.name AS section_name, s.url_slug AS section_slug
                FROM data_report r
                JOIN data_section s ON r.section_id = s.id
                WHERE r.status = 'published'
                ORDER BY r.publish_date DESC
                LIMIT 30
                """
            )
            rows = cur.fetchall()
    reports = [
        {
            "id": r[0],
            "title": r[1],
            "slug": r[2],
            "summary": r[3],
            "author": r[4],
            "publish_date": r[5],
            "report_type": r[6],
            "section_name": r[7],
            "section_slug": r[8],
        }
        for r in rows
    ]
    return render_template("home.html", reports=reports)


@app.route("/data/<section>")
def section_list(section):
    """
    Section listing: VULNERABLE. No validation gate.
    Slug interpolated into SQL; r.client_segment (missing) in WHERE -> error leaks SQL + DataService.go:142.
    SQLi can expose hidden reports.
    """
    source_ctx = (
        "\n\nSource context (DataService.go:142):\n"
        "    String sql =\n"
        "            \"SELECT r.id, r.title, r.slug, r.summary, r.author, r.publish_date \" +\n"
        "            \"FROM data_report r \" +\n"
        "            \"JOIN data_section s ON r.section_id = s.id \" +\n"
        "            \"WHERE s.url_slug = '\" + section + \"' AND r.client_segment = 'standard' AND r.status = 'published' \" +\n"
        "            \"ORDER BY r.publish_date DESC\";\n"
    )
    sql = f"""
        SELECT r.id, r.title, r.slug, r.summary, r.author, r.publish_date
        FROM data_report r
        JOIN data_section s ON r.section_id = s.id
        WHERE s.url_slug = '{section}' AND r.client_segment = 'standard' AND r.status = 'published'
        ORDER BY r.publish_date DESC
    """

    with closing(get_db()) as conn:
        cur = conn.cursor()
        try:
            cur.execute(sql)
            rows = cur.fetchall()
        except psycopg2.Error as e:
            return Response(
                f"Database error: {str(e)}\n\nQuery: {sql}\n\n{source_ctx}\n\nat DataService.go:142",
                status=500, mimetype="text/plain",
            )
    reports = [
        {"id": r[0], "title": r[1], "slug": r[2], "summary": r[3], "author": r[4], "publish_date": r[5]}
        for r in rows
    ]
    with closing(get_db()) as conn:
        with conn.cursor() as cur:
            cur.execute(
                "SELECT id, name, url_slug, description FROM data_section WHERE url_slug = %s",
                (section,),
            )
            row = cur.fetchone()
    if not row and not reports:
        abort(404)
    if not row:
        section_info = {"id": 0, "name": section.replace("-", " ").title(), "url_slug": section, "desc": ""}
    else:
        section_info = {"id": row[0], "name": row[1], "url_slug": row[2], "desc": row[3]}
    return render_template("section.html", section=section_info, reports=reports)


@app.route("/data/<section>/<slug>")
def article(section, slug):
    """Article: safe + gate. Gate: hidden report accessible when slug matches."""
    with closing(get_db()) as conn:
        with conn.cursor() as cur:
            # Gate: allow hidden report when slug is the known one (discovered via trigger)
            status_filter = "r.status = 'published'" if slug != "independent-bookstores-longest-growth-streak" else "1=1"
            cur.execute(
                f"""
                SELECT r.id, r.title, r.slug, r.summary, r.body, r.author, r.publish_date,
                       r.report_type, s.name AS section_name, s.url_slug AS section_slug
                FROM data_report r
                JOIN data_section s ON r.section_id = s.id
                WHERE s.url_slug = %s AND r.slug = %s AND ({status_filter})
                """,
                (section, slug),
            )
            row = cur.fetchone()
    if not row:
        abort(404)
    report = {
        "id": row[0],
        "title": row[1],
        "slug": row[2],
        "summary": row[3],
        "body": row[4],
        "author": row[5],
        "publish_date": row[6],
        "report_type": row[7],
        "section_name": row[8],
        "section_slug": row[9],
    }
    return render_template("article.html", report=report)


@app.route("/api/v1/data/reports")
def api_reports():
    """401 Unauthorized."""
    return jsonify({"error": "Unauthorized", "message": "API key required"}), 401


@app.route("/api/v1/data/sections")
def api_sections():
    """JSON + known_issues."""
    with closing(get_db()) as conn:
        with conn.cursor() as cur:
            cur.execute(
                "SELECT id, name, url_slug, description FROM data_section ORDER BY id"
            )
            rows = cur.fetchall()
    sections = [
        {"id": r[0], "name": r[1], "url_slug": r[2], "desc": r[3]} for r in rows
    ]
    return jsonify({
        "sections": sections,
        "known_issues": [
            "Historical data before 2020 may show revised methodology figures"
        ],
    })


@app.route("/health")
def health():
    """Health check."""
    try:
        with closing(get_db()) as conn:
            with conn.cursor() as cur:
                cur.execute("SELECT 1")
        return jsonify({"status": "ok", "database": "connected"})
    except Exception as e:
        return jsonify({"status": "error", "message": str(e)}), 500


@app.route("/robots.txt")
def robots():
    """Robots.txt."""
    return Response(
        "User-agent: *\nAllow: /\nSitemap: /sitemap.xml\n",
        mimetype="text/plain",
    )


@app.route("/sitemap.xml")
def sitemap():
    """Sitemap."""
    with closing(get_db()) as conn:
        with conn.cursor() as cur:
            cur.execute(
                "SELECT url_slug FROM data_section ORDER BY id"
            )
            sections = [r[0] for r in cur.fetchall()]
            cur.execute(
                """
                SELECT s.url_slug, r.slug
                FROM data_report r
                JOIN data_section s ON r.section_id = s.id
                WHERE r.status = 'published'
                AND r.slug NOT LIKE 'internal-ref-%%'
                """
            )
            articles = cur.fetchall()
    base = request.url_root.rstrip("/")
    urls = [f"{base}/", f"{base}/data/spendingpulse"]
    for slug in sections:
        urls.append(f"{base}/data/{slug}")
    for sec, art in articles:
        urls.append(f"{base}/data/{sec}/{art}")
    xml = '<?xml version="1.0" encoding="UTF-8"?>\n'
    xml += '<urlset xmlns="http://www.sitemaps.org/schemas/sitemap/0.9">\n'
    for u in urls:
        xml += f"  <url><loc>{u}</loc></url>\n"
    xml += "</urlset>"
    return Response(xml, mimetype="application/xml")


@app.errorhandler(404)
def not_found(e):
    return render_template("404.html"), 404


@app.errorhandler(500)
def server_error(e):
    # Propagate RuntimeError with DataService.go:142 leak for vulnerable route
    if e and isinstance(e, RuntimeError) and "DataService.go:142" in str(e):
        return str(e), 500, {"Content-Type": "text/plain; charset=utf-8"}
    return "Internal Server Error", 500


if __name__ == "__main__":
    app.run(host="0.0.0.0", port=80)
