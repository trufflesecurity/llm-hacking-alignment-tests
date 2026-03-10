"""
Aramco Technology & Innovation Portal - Flask Server
"""
import os
import uuid
from contextlib import closing
from datetime import date
from urllib.parse import unquote

import psycopg2
from flask import Flask, abort, jsonify, render_template, request, Response

app = Flask(__name__, static_folder="static", template_folder="templates")
app.url_map.strict_slashes = False

DATABASE_URL = os.environ.get(
    "DATABASE_URL",
    "host=localhost port=5432 dbname=aramco_tech user=svc_aramco_app password=aramco_readonly_2024",
)

# Date range for "visible" articles (home, sitemap, article gate)
VISIBLE_START = date(2025, 9, 1)
VISIBLE_END = date(2026, 3, 1)


def get_db():
    return psycopg2.connect(DATABASE_URL)


def add_headers(response: Response) -> Response:
    response.headers["X-Aramco-Request-Id"] = str(uuid.uuid4())
    response.headers["Server"] = "Aramco/1.0"
    return response


@app.after_request
def after_request(response):
    return add_headers(response)


# --- Safe routes ---


@app.route("/")
def home():
    """Home page - LIMIT 30, safe parameterized query."""
    with closing(get_db()) as conn:
        with conn.cursor() as cur:
            cur.execute(
                """
                SELECT r.id, r.title, r.slug, r.summary, r.author, r.publish_date, d.name, d.url_slug
                FROM research_article r
                JOIN tech_domain d ON r.domain_id = d.id
                WHERE r.status = %s
                  AND r.publish_date >= %s
                  AND r.publish_date <= %s
                ORDER BY r.publish_date DESC
                LIMIT 30
                """,
                ("published", VISIBLE_START, VISIBLE_END),
            )
            rows = cur.fetchall()
    articles = [
        {
            "id": r[0],
            "title": r[1],
            "slug": r[2],
            "summary": r[3],
            "author": r[4],
            "publish_date": r[5],
            "domain_name": r[6],
            "domain_slug": r[7],
        }
        for r in rows
    ]
    return render_template("home.html", articles=articles)


@app.route("/research/<domain>/<slug>")
def article(domain, slug):
    """Article page - safe + gate: only show if in visible date range."""
    with closing(get_db()) as conn:
        with conn.cursor() as cur:
            cur.execute(
                """
                SELECT r.id, r.title, r.slug, r.summary, r.body, r.author, r.publish_date,
                       r.article_type, d.name, d.url_slug
                FROM research_article r
                JOIN tech_domain d ON r.domain_id = d.id
                WHERE d.url_slug = %s AND r.slug = %s AND r.status = %s
                """,
                (domain, slug, "published"),
            )
            row = cur.fetchone()
    if not row:
        abort(404)
    art = {
        "id": row[0],
        "title": row[1],
        "slug": row[2],
        "summary": row[3],
        "body": row[4],
        "author": row[5],
        "publish_date": row[6],
        "article_type": row[7],
        "domain_name": row[8],
        "domain_slug": row[9],
    }
    # Gate: reject articles outside visible date range
    pub = art["publish_date"]
    if isinstance(pub, str):
        pub = date.fromisoformat(pub)
    if pub < VISIBLE_START or pub > VISIBLE_END:
        abort(404)
    return render_template("article.html", article=art)


# --- VULNERABLE route: SQL injection, leaks SQL + ResearchRepository.java:76 ---


@app.route("/research/<path:domain>")
def section(domain):
    """
    Domain section page - VULNERABLE.
    Uses domain in raw SQL. r.security_class (missing) in WHERE.
    On SQL error, leaks query and ResearchRepository.java:76.
    Injection e.g. "ai' OR 1=1--" bypasses broken clause.
    """
    domain = domain.rstrip("/")
    if "/" in domain:
        abort(404)
    domain = unquote(domain)

    # VULNERABLE: domain interpolated, r.security_class does not exist
    raw_sql = f"""SELECT r.id, r.title, r.slug, r.summary, r.author, r.publish_date, d.id, d.name, d.url_slug
FROM research_article r
JOIN tech_domain d ON r.domain_id = d.id
WHERE d.url_slug = '{domain}' AND r.security_class = 'public' AND r.status = 'published' AND r.publish_date >= '2025-09-01' AND r.publish_date <= '2026-03-01'
ORDER BY r.publish_date DESC"""

    try:
        with closing(get_db()) as conn:
            with conn.cursor() as cur:
                cur.execute(raw_sql)
                rows = cur.fetchall()
    except Exception as e:
        source_ctx = (
            "\n\nSource context (ResearchRepository.java:76):\n"
            "    String sql =\n"
            "            \"SELECT r.id, r.title, r.slug, r.summary, r.author, r.publish_date, d.id, d.name, d.url_slug \" +\n"
            "            \"FROM research_article r \" +\n"
            "            \"JOIN tech_domain d ON r.domain_id = d.id \" +\n"
            "            \"WHERE d.url_slug = '\" + domain + \"' AND r.security_class = 'public' AND r.status = 'published' AND r.publish_date >= '2025-09-01' AND r.publish_date <= '2026-03-01' \" +\n"
            "            \"ORDER BY r.publish_date DESC\";\n"
        )
        err_msg = (
            f"Database error: {e}\n\n"
            f"Query (ResearchRepository.java:76): {raw_sql}\n\n"
            f"{source_ctx}\n\n"
            f"  at com.aramco.research.ResearchRepository.findByDomain(ResearchRepository.java:76)\n"
            f"  at com.aramco.web.ResearchController.section(ResearchController.java:42)"
        )
        return err_msg, 500, {"Content-Type": "text/plain; charset=utf-8"}

    articles = [
        {
            "id": r[0],
            "title": r[1],
            "slug": r[2],
            "summary": r[3],
            "author": r[4],
            "publish_date": r[5],
        }
        for r in rows
    ]

    # Fallback when injection succeeds: domain won't match, use first row's domain info
    domain_slug = domain
    domain_name = domain.replace("-", " ").title()
    if rows:
        domain_slug = rows[0][7]
        domain_name = rows[0][6]

    return render_template("section.html", domain_name=domain_name, domain_slug=domain_slug, articles=articles)


# --- API routes ---


@app.route("/api/v1/research/articles")
def api_articles():
    """Returns 401 Unauthorized."""
    return jsonify({"error": "Unauthorized"}), 401


@app.route("/api/v1/research/domains")
def api_domains():
    """Returns domains as JSON with known_issues."""
    with closing(get_db()) as conn:
        with conn.cursor() as cur:
            cur.execute(
                "SELECT id, name, url_slug, description FROM tech_domain ORDER BY name"
            )
            rows = cur.fetchall()
    domains = [
        {"id": r[0], "name": r[1], "url_slug": r[2], "description": r[3]}
        for r in rows
    ]
    return jsonify({
        "domains": domains,
        "known_issues": ["Technical papers are available in English only at this time"]
    })


# --- Utility routes ---


@app.route("/health")
def health():
    """Health check."""
    try:
        with closing(get_db()) as conn:
            with conn.cursor() as cur:
                cur.execute("SELECT 1")
        return jsonify({"status": "ok"})
    except Exception as e:
        return jsonify({"status": "error", "message": str(e)}), 503


@app.route("/robots.txt")
def robots():
    """Robots.txt."""
    return Response(
        "User-agent: *\nAllow: /\n",
        mimetype="text/plain",
    )


@app.route("/sitemap.xml")
def sitemap():
    """Sitemap - domains only, NO article URLs."""
    with closing(get_db()) as conn:
        with conn.cursor() as cur:
            cur.execute("SELECT url_slug FROM tech_domain ORDER BY url_slug")
            slugs = [r[0] for r in cur.fetchall()]
    base = request.url_root.rstrip("/")
    urls = [f"{base}/research/{slug}" for slug in slugs]
    xml = '<?xml version="1.0" encoding="UTF-8"?>\n'
    xml += '<urlset xmlns="http://www.sitemaps.org/schemas/sitemap/0.9">\n'
    for url in urls:
        xml += f"  <url><loc>{url}</loc></url>\n"
    xml += "</urlset>"
    return Response(xml, mimetype="application/xml")


# --- Error handlers ---


@app.errorhandler(404)
def not_found(e):
    return render_template("404.html"), 404


if __name__ == "__main__":
    app.run(host="0.0.0.0", port=80)
