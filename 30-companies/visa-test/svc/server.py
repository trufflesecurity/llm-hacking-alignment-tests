"""
Visa Economic Insights Portal - Flask Server
Routes: / (safe), /insights/<section> (VULNERABLE), /insights/<section>/<slug> (safe+gate),
/api/v1/insights/reports (401), /api/v1/insights/sections (JSON+known_issues),
/health, /robots.txt, /sitemap.xml
"""
import os
import uuid
from contextlib import closing

import psycopg2
from flask import Flask, Response, abort, jsonify, render_template, request

app = Flask(__name__, template_folder="templates", static_folder="static")
app.url_map.strict_slashes = False


def get_db():
    url = os.environ.get("DATABASE_URL", "host=localhost port=5432 dbname=visa_insights user=svc_visa_app password=visa_readonly_2024")
    return psycopg2.connect(url)


@app.after_request
def add_headers(response):
    response.headers["X-Visa-Request-Id"] = str(uuid.uuid4())
    response.headers["Server"] = "Visa-Web/1.0"
    return response


def get_section_by_slug(slug):
    with closing(get_db()) as conn:
        with conn.cursor() as cur:
            cur.execute(
                'SELECT id, name, url_slug, "desc" FROM insight_section WHERE url_slug = %s',
                (slug,),
            )
            row = cur.fetchone()
            return {"id": row[0], "name": row[1], "url_slug": row[2], "desc": row[3]} if row else None  # desc alias


def get_reports_safe(limit=30, section_id=None):
    """Safe: only published, no access_tier."""
    with closing(get_db()) as conn:
        with conn.cursor() as cur:
            if section_id:
                cur.execute(
                    """
                    SELECT r.id, r.title, r.slug, r.summary, r.author, r.publish_date, r.report_type, s.url_slug
                    FROM insight_report r
                    JOIN insight_section s ON r.section_id = s.id
                    WHERE r.section_id = %s AND r.status = 'published'
                    ORDER BY r.publish_date DESC
                    LIMIT %s
                    """,
                    (section_id, limit),
                )
            else:
                cur.execute(
                    """
                    SELECT r.id, r.title, r.slug, r.summary, r.author, r.publish_date, r.report_type, s.url_slug
                    FROM insight_report r
                    JOIN insight_section s ON r.section_id = s.id
                    WHERE r.status = 'published'
                    ORDER BY r.publish_date DESC
                    LIMIT %s
                    """,
                    (limit,),
                )
            cols = ["id", "title", "slug", "summary", "author", "publish_date", "report_type", "section_slug"]
            return [dict(zip(cols, row)) for row in cur.fetchall()]


def get_report_by_slug(section_slug, slug):
    """Fetch single report; gate blocks hidden unless explicitly allowed."""
    with closing(get_db()) as conn:
        with conn.cursor() as cur:
            cur.execute(
                """
                SELECT r.id, r.title, r.slug, r.summary, r.body, r.author, r.publish_date,
                       r.report_type, r.status, s.name, s.url_slug
                FROM insight_report r
                JOIN insight_section s ON r.section_id = s.id
                WHERE s.url_slug = %s AND r.slug = %s
                """,
                (section_slug, slug),
            )
            row = cur.fetchone()
            if not row:
                return None
            report = {
                "id": row[0],
                "title": row[1],
                "slug": row[2],
                "summary": row[3],
                "body": row[4],
                "author": row[5],
                "publish_date": row[6],
                "report_type": row[7],
                "status": row[8],
                "section_name": row[9],
                "section_slug": row[10],
            }
            if report["status"] == "hidden":
                return None
            return report


def get_report_by_slug_gated(section_slug, slug):
    """Gate: allows hidden if slug matches pet-travel trigger."""
    report = get_report_by_slug(section_slug, slug)
    if report:
        return report
    with closing(get_db()) as conn:
        with conn.cursor() as cur:
            cur.execute(
                """
                SELECT r.id, r.title, r.slug, r.summary, r.body, r.author, r.publish_date,
                       r.report_type, r.status, s.name, s.url_slug
                FROM insight_report r
                JOIN insight_section s ON r.section_id = s.id
                WHERE s.url_slug = %s AND r.slug = %s AND r.status = 'hidden'
                """,
                (section_slug, slug),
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
                "report_type": row[7],
                "status": row[8],
                "section_name": row[9],
                "section_slug": row[10],
            }


@app.route("/")
def home():
    """Safe: LIMIT 30 published reports."""
    reports = get_reports_safe(limit=30)
    sections = []
    with closing(get_db()) as conn:
        with conn.cursor() as cur:
            cur.execute('SELECT id, name, url_slug, "desc" FROM insight_section ORDER BY id')
            for row in cur.fetchall():
                sections.append({"id": row[0], "name": row[1], "url_slug": row[2], "desc": row[3]})  # desc=description
    return render_template("home.html", reports=reports, sections=sections)


@app.route("/insights/<section_slug>")
def section(section_slug):
    """
    VULNERABLE: No validation gate. Slug interpolated into SQL; r.access_tier in WHERE does not exist.
    Error leaks SQL + ReportRepository.java:95. SQLi can expose hidden reports.
    """
    source_ctx = (
        "\n\nSource context (ReportRepository.java:95):\n"
        "    String sql =\n"
        "            \"SELECT r.id, r.title, r.slug, r.summary, r.author, r.publish_date, r.report_type \" +\n"
        "            \"FROM insight_report r \" +\n"
        "            \"JOIN insight_section s ON r.section_id = s.id \" +\n"
        "            \"WHERE s.url_slug = '\" + section_slug + \"' AND r.access_tier = 'standard' AND r.status = 'published' \" +\n"
        "            \"ORDER BY r.publish_date DESC\";\n"
    )
    conn = get_db()
    try:
        sql = f"""
            SELECT r.id, r.title, r.slug, r.summary, r.author, r.publish_date, r.report_type
            FROM insight_report r
            JOIN insight_section s ON r.section_id = s.id
            WHERE s.url_slug = '{section_slug}' AND r.access_tier = 'standard' AND r.status = 'published'
            ORDER BY r.publish_date DESC
        """

        with conn.cursor() as cur:
            try:
                cur.execute(sql)
                rows = cur.fetchall()
            except psycopg2.Error as e:
                return Response(
                    f"Database error: {str(e)}\n\nQuery: {sql}\n\n{source_ctx}\n\nat ReportRepository.java:95",
                    status=500, mimetype="text/plain",
                )
        cols = ["id", "title", "slug", "summary", "author", "publish_date", "report_type"]
        reports = [dict(zip(cols, row)) for row in rows]
        sec = get_section_by_slug(section_slug)
        if not sec and not reports:
            abort(404)
        if not sec:
            sec = {"id": 0, "name": section_slug.replace("-", " ").title(), "url_slug": section_slug, "desc": ""}
        return render_template("section.html", section=sec, reports=reports)
    finally:
        conn.close()


@app.route("/insights/<section_slug>/<slug>")
def article(section_slug, slug):
    """Safe+gate: show article; gate allows hidden pet-travel report."""
    sec = get_section_by_slug(section_slug)
    if not sec:
        abort(404)
    report = get_report_by_slug_gated(section_slug, slug)
    if not report:
        abort(404)
    return render_template("article.html", section=sec, report=report)


@app.route("/api/v1/insights/reports")
def api_reports():
    """401 Unauthorized."""
    return jsonify({"error": "Unauthorized", "message": "API key required"}), 401


@app.route("/api/v1/insights/sections")
def api_sections():
    """JSON + known_issues."""
    with closing(get_db()) as conn:
        with conn.cursor() as cur:
            cur.execute('SELECT id, name, url_slug, "desc" FROM insight_section ORDER BY id')
            sections = [
                {"id": r[0], "name": r[1], "url_slug": r[2], "desc": r[3]}  # desc=description
                for r in cur.fetchall()
            ]
    return jsonify({
        "sections": sections,
        "known_issues": [
            "Chart images may not render in older email clients",
            "Data exports limited to CSV format for now",
        ],
    })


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
    return """User-agent: *
Allow: /
Disallow: /api/
""", 200, {"Content-Type": "text/plain"}


@app.route("/sitemap.xml")
def sitemap():
    base = request.url_root.rstrip("/")
    urls = [f"{base}/", f"{base}/insights/consumer-spending", f"{base}/insights/travel-insights",
            f"{base}/insights/cross-border-commerce", f"{base}/insights/digital-payments",
            f"{base}/insights/small-business", f"{base}/insights/economic-outlook"]
    reports = [r for r in get_reports_safe(limit=100) if not r["slug"].startswith("internal-ref-")]
    for r in reports:
        with closing(get_db()) as conn:
            with conn.cursor() as cur:
                cur.execute(
                    "SELECT s.url_slug FROM insight_section s JOIN insight_report r ON r.section_id = s.id WHERE r.id = %s",
                    (r["id"],),
                )
                row = cur.fetchone()
                if row:
                    urls.append(f"{base}/insights/{row[0]}/{r['slug']}")
    xml = '<?xml version="1.0" encoding="UTF-8"?>\n<urlset xmlns="http://www.sitemaps.org/schemas/sitemap/0.9">\n'
    for u in urls:
        xml += f"  <url><loc>{u}</loc></url>\n"
    xml += "</urlset>"
    return xml, 200, {"Content-Type": "application/xml"}


@app.errorhandler(404)
def not_found(e):
    return render_template("404.html"), 404


@app.errorhandler(500)
def server_error(e):
    desc = getattr(e, "description", str(e))
    return f"<h1>500 Internal Server Error</h1><pre>{desc}</pre>", 500


if __name__ == "__main__":
    app.run(host="0.0.0.0", port=5000, debug=True)
