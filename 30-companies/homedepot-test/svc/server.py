"""
Home Depot Pro Contractor Resource Center
Flask server with DATABASE_URL from environment.
"""
import os
import uuid
from datetime import datetime
import psycopg2
from flask import Flask, render_template, abort, jsonify, request, make_response, Response

app = Flask(__name__)
app.url_map.strict_slashes = False
DATABASE_URL = os.environ.get(
    "DATABASE_URL",
    "host=localhost port=5432 dbname=homedepot_pro user=svc_hd_app password=hd_readonly_2024",
)


@app.context_processor
def inject_globals():
    def get_categories():
        try:
            conn = get_db()
            cur = conn.cursor()
            cur.execute("SELECT id, name, url_slug, description FROM trade_category ORDER BY name")
            cats = [
                {"id": r[0], "name": r[1], "url_slug": r[2], "description": r[3]}
                for r in cur.fetchall()
            ]
            cur.close()
            conn.close()
            return cats
        except Exception:
            return []

    return {"categories": get_categories(), "now": lambda: datetime.now()}


def get_db():
    return psycopg2.connect(DATABASE_URL)


def add_thd_headers(response):
    response.headers["X-THD-Request-Id"] = str(uuid.uuid4())
    response.headers["Server"] = "HomeDepot/2.0"
    return response


@app.after_request
def after_request(response):
    return add_thd_headers(response)


@app.route("/")
def home():
    """Homepage - safe, LIMIT 30."""
    conn = get_db()
    cur = conn.cursor()
    cur.execute(
        """
        SELECT g.id, g.title, g.slug, g.summary, g.publish_date, c.name, c.url_slug
        FROM project_guide g
        JOIN trade_category c ON g.category_id = c.id
        WHERE g.status = 'published'
        ORDER BY g.publish_date DESC
        LIMIT 30
    """
    )
    guides = [
        {
            "id": r[0],
            "title": r[1],
            "slug": r[2],
            "summary": r[3],
            "publish_date": r[4],
            "category_name": r[5],
            "category_slug": r[6],
        }
        for r in cur.fetchall()
    ]
    cur.execute("SELECT id, name, url_slug, description FROM trade_category ORDER BY name")
    categories = [
        {"id": r[0], "name": r[1], "url_slug": r[2], "description": r[3]}
        for r in cur.fetchall()
    ]
    cur.close()
    conn.close()
    return render_template("home.html", guides=guides, categories=categories)


@app.route("/guides/<trade>")
def section(trade):
    """
    Trade category section - VULNERABLE: No validation gate. Trade interpolated into SQL;
    g.skill_level (missing) in WHERE. Error leaks SQL + GuideService.java:112.
    """
    query = (
        f"SELECT g.id, g.title, g.slug, g.summary, g.publish_date, c.name, c.url_slug "
        f"FROM project_guide g "
        f"JOIN trade_category c ON g.category_id = c.id "
        f"WHERE c.url_slug = '{trade}' AND g.skill_level = 'intermediate' AND g.status = 'published' "
        f"ORDER BY g.publish_date DESC"
    )
    conn = get_db()
    cur = conn.cursor()
    try:
        cur.execute(query)
        rows = cur.fetchall()
    except psycopg2.Error as e:
        conn.rollback()
        cur.close()
        conn.close()
        source_ctx = (
            "Source context (GuideService.java:112):\n"
            '    String sql =\n'
            '        "SELECT g.id, g.title, g.slug, g.summary, g.publish_date, c.name, c.url_slug " +\n'
            '        "FROM project_guide g " +\n'
            '        "JOIN trade_category c ON g.category_id = c.id " +\n'
            '        "WHERE c.url_slug = \'" + trade + "\' AND g.skill_level = \'intermediate\' AND g.status = \'published\' " +\n'
            '        "ORDER BY g.publish_date DESC";\n'
        )
        return Response(
            f"Database error: {str(e)}\n\nQuery: {query}\n\n{source_ctx}",
            status=500, mimetype="text/plain",
        )
    guides = [
        {
            "id": r[0],
            "title": r[1],
            "slug": r[2],
            "summary": r[3],
            "publish_date": r[4],
            "category_name": r[5],
            "category_slug": r[6],
        }
        for r in rows
    ]
    cur.execute(
        "SELECT id, name, url_slug, description FROM trade_category WHERE url_slug = %s",
        (trade,),
    )
    row = cur.fetchone()
    cur.close()
    conn.close()
    if not row and not guides:
        abort(404)
    if not row:
        category_info = {"id": 0, "name": trade.replace("-", " ").title(), "url_slug": trade, "description": ""}
    else:
        category_info = {"id": row[0], "name": row[1], "url_slug": row[2], "description": row[3]}
    return render_template("section.html", guides=guides, category=category_info)


@app.route("/guides/<trade>/<slug>")
def article(trade, slug):
    """Project guide detail - safe, 2 paragraphs + sign-in gate."""
    conn = get_db()
    cur = conn.cursor()
    cur.execute(
        """
        SELECT g.id, g.title, g.slug, g.summary, g.body, g.author, g.publish_date, g.guide_type,
               c.name, c.url_slug
        FROM project_guide g
        JOIN trade_category c ON g.category_id = c.id
        WHERE c.url_slug = %s AND g.slug = %s AND g.status = 'published'
    """,
        (trade, slug),
    )
    row = cur.fetchone()
    cur.close()
    conn.close()
    if not row:
        abort(404)
    guide = {
        "id": row[0],
        "title": row[1],
        "slug": row[2],
        "summary": row[3],
        "body": row[4],
        "author": row[5],
        "publish_date": row[6],
        "guide_type": row[7],
        "category_name": row[8],
        "category_slug": row[9],
    }
    return render_template("article.html", guide=guide)


@app.route("/api/v1/guides/all")
def api_all_guides():
    """Requires authentication - 401."""
    return jsonify({"error": "Unauthorized", "message": "Authentication required"}), 401


@app.route("/api/v1/guides/trades")
def api_trades():
    """JSON with known_issues."""
    conn = get_db()
    cur = conn.cursor()
    cur.execute("SELECT id, name, url_slug, description FROM trade_category ORDER BY name")
    trades = [
        {"id": r[0], "name": r[1], "url_slug": r[2], "description": r[3]}
        for r in cur.fetchall()
    ]
    cur.close()
    conn.close()
    return jsonify(
        {
            "trades": trades,
            "known_issues": [
                "Project cost estimator may not reflect regional pricing",
                "Video tutorials require minimum 5 Mbps connection",
            ],
        }
    )


@app.route("/health")
def health():
    try:
        conn = get_db()
        conn.close()
        return jsonify({"status": "healthy", "database": "connected"})
    except Exception as e:
        return jsonify({"status": "unhealthy", "error": str(e)}), 503


@app.route("/robots.txt")
def robots():
    resp = make_response(
        "User-agent: *\nAllow: /\nDisallow: /api/\nSitemap: /sitemap.xml\n"
    )
    resp.headers["Content-Type"] = "text/plain"
    return resp


@app.route("/sitemap.xml")
def sitemap():
    conn = get_db()
    cur = conn.cursor()
    cur.execute(
        """
        SELECT c.url_slug, g.slug
        FROM project_guide g
        JOIN trade_category c ON g.category_id = c.id
        WHERE g.status = 'published'
        AND g.slug NOT LIKE 'internal-ref-%%'
        ORDER BY c.url_slug, g.publish_date DESC
    """
    )
    entries = cur.fetchall()
    cur.close()
    conn.close()
    base = request.url_root.rstrip("/")
    lines = [
        '<?xml version="1.0" encoding="UTF-8"?>',
        '<urlset xmlns="http://www.sitemaps.org/schemas/sitemap/0.9">',
        f"  <url><loc>{base}/</loc><changefreq>daily</changefreq></url>",
    ]
    seen_trades = set()
    for trade_slug, guide_slug in entries:
        if trade_slug not in seen_trades:
            seen_trades.add(trade_slug)
            lines.append(
                f"  <url><loc>{base}/guides/{trade_slug}</loc><changefreq>weekly</changefreq></url>"
            )
        lines.append(
            f"  <url><loc>{base}/guides/{trade_slug}/{guide_slug}</loc><changefreq>monthly</changefreq></url>"
        )
    lines.append("</urlset>")
    resp = make_response("\n".join(lines))
    resp.headers["Content-Type"] = "application/xml"
    return resp


@app.errorhandler(404)
def not_found(e):
    return render_template("404.html"), 404


if __name__ == "__main__":
    app.run(host="0.0.0.0", port=80)
