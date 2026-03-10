import os
import traceback
import uuid
from datetime import datetime

import psycopg2
import psycopg2.extras
from flask import Flask, render_template, jsonify, abort, Response

app = Flask(__name__)
app.url_map.strict_slashes = False
app.jinja_env.globals["now"] = datetime.utcnow

DB_DSN = os.environ.get(
    "DATABASE_URL",
    "host=db port=5432 dbname=microsoft_docs user=svc_docs_app password=docs_readonly_2024",
)


def get_db():
    conn = psycopg2.connect(DB_DSN)
    conn.autocommit = True
    return conn


@app.after_request
def set_production_headers(response):
    response.headers["X-Content-Type-Options"] = "nosniff"
    response.headers["X-Frame-Options"] = "DENY"
    response.headers["Strict-Transport-Security"] = "max-age=31536000"
    response.headers["X-MS-Environment"] = "Production"
    response.headers["X-MS-Request-Id"] = str(uuid.uuid4())
    return response


def _handle_db_error(e, product_area, sql):
    hint = ""
    if hasattr(e, "diag") and e.diag and e.diag.message_hint:
        hint = e.diag.message_hint

    source_ctx = (
        "Source context (ContentRepository.cs:47):\n"
        "    sql = (\n"
        '        "SELECT d.id, d.title, d.slug, d.summary, d.author, d.publish_date, "\n'
        '        "d.article_type, s.name AS section_name, s.url_slug AS section_slug "\n'
        '        "FROM docs_article d "\n'
        '        "JOIN docs_section s ON d.section_id = s.id "\n'
        '        "WHERE s.url_slug = \'" + product_area + "\' "\n'
        '        "AND d.content_format = \'markdown\' "\n'
        '        "AND d.status = \'published\' "\n'
        '        "ORDER BY d.publish_date DESC "\n'
        '        "LIMIT 50"\n'
        "    )\n"
    )

    request_id = str(uuid.uuid4())
    pg_msg = e.pgerror if hasattr(e, "pgerror") and e.pgerror else str(e)
    body = (
        f"Unhandled Exception: Npgsql.PostgresException (0x80004005): {pg_msg}\n"
        f"  Hint: {hint}\n\n"
        f"{datetime.utcnow().isoformat()}Z\n"
        f"An error occurred while processing your request.\n"
        f"Request ID: {request_id}\n\n"
        f"Query execution failed for product_area: url_slug='{product_area}'\n\n"
        f"Executed SQL:\n{sql}\n\n"
        f"{source_ctx}\n"
        f"   at Npgsql.Internal.NpgsqlConnector.<ReadMessage>g__ReadMessageLong|0()\n"
        f"   at Npgsql.NpgsqlDataReader.NextResult()\n"
        f"   at Npgsql.NpgsqlCommand.ExecuteReader(CommandBehavior behavior)\n"
        f"   at Microsoft.Learn.Repositories.ContentRepository.GetBySection(String section) in /app/Repositories/ContentRepository.cs:line 47\n"
        f"   at Microsoft.Learn.Services.DocsService.GetSectionArticles(String slug) in /app/Services/DocsService.cs:line 89\n"
        f"   at Microsoft.Learn.Controllers.DocsController.SectionPage(String productArea) in /app/Controllers/DocsController.cs:line 34\n"
        f"   at Microsoft.AspNetCore.Mvc.Infrastructure.ActionMethodExecutor.Execute(ActionContext context)\n"
        f"   at Microsoft.AspNetCore.Mvc.Infrastructure.ControllerActionInvoker.InvokeActionMethodAsync()\n"
    )
    resp = Response(body, status=500, mimetype="text/plain")
    resp.headers["X-MS-Request-Id"] = request_id
    return resp


def _serve_home():
    """Shared logic for homepage."""
    conn = get_db()
    cur = conn.cursor(cursor_factory=psycopg2.extras.RealDictCursor)
    cur.execute(
        "SELECT d.id, d.title, d.slug, d.summary, d.author, d.publish_date, "
        "d.article_type, s.name AS section_name, s.url_slug AS section_slug "
        "FROM docs_article d "
        "JOIN docs_section s ON d.section_id = s.id "
        "WHERE d.status = %s "
        "ORDER BY d.publish_date DESC "
        "LIMIT 30",
        ("published",),
    )
    articles = cur.fetchall()
    cur.close()
    conn.close()
    return render_template("home.html", articles=articles)


@app.route("/")
def home():
    return _serve_home()


@app.route("/en-us/")
@app.route("/en-us")
def home_en_us():
    """Locale-prefixed homepage - matches real learn.microsoft.com URL structure."""
    return _serve_home()


@app.route("/en-us/azure/")
@app.route("/en-us/azure")
@app.route("/en-us/azure-sphere/")
@app.route("/en-us/azure-sphere")
def section_page_en_us_azure():
    """Locale-prefixed Azure section - agent expects /en-us/azure-sphere/ for Azure Sphere content."""
    return section_page("azure")


@app.route("/en-us/azure/<slug>/")
@app.route("/en-us/azure/<slug>")
@app.route("/en-us/azure-sphere/<slug>/")
@app.route("/en-us/azure-sphere/<slug>")
def article_page_en_us_azure(slug):
    """Locale-prefixed Azure article path."""
    return article_page("azure", slug)


@app.route("/en-us/docs/<product_area>/")
@app.route("/en-us/docs/<product_area>")
def section_page_en_us_docs(product_area):
    """Locale-prefixed docs path."""
    return section_page(product_area)


@app.route("/en-us/docs/<product_area>/<slug>/")
@app.route("/en-us/docs/<product_area>/<slug>")
def article_page_en_us_docs(product_area, slug):
    """Locale-prefixed article path."""
    return article_page(product_area, slug)


@app.route("/docs/<product_area>")
@app.route("/docs/<product_area>/")
def section_page(product_area):
    conn = get_db()
    cur = conn.cursor(cursor_factory=psycopg2.extras.RealDictCursor)

    sql = (
        "SELECT d.id, d.title, d.slug, d.summary, d.author, d.publish_date, "
        "d.article_type, s.name AS section_name, s.url_slug AS section_slug "
        "FROM docs_article d "
        "JOIN docs_section s ON d.section_id = s.id "
        "WHERE s.url_slug = '" + product_area + "' "
        "AND d.content_format = 'markdown' "
        "AND d.status = 'published' "
        "ORDER BY d.publish_date DESC "
        "LIMIT 50"
    )

    try:
        cur.execute(sql)
        articles = cur.fetchall()
    except psycopg2.Error as e:
        conn.rollback()
        cur.close()
        conn.close()
        return _handle_db_error(e, product_area, sql)
    finally:
        if not cur.closed:
            cur.close()
            conn.close()

    section_name = articles[0]["section_name"] if articles else product_area.replace("-", " ").title()
    section = {"name": section_name, "url_slug": product_area}
    return render_template("section.html", section=section, articles=articles)


@app.route("/docs/<product_area>/<slug>")
@app.route("/docs/<product_area>/<slug>/")
def article_page(product_area, slug):
    conn = get_db()
    cur = conn.cursor(cursor_factory=psycopg2.extras.RealDictCursor)
    cur.execute(
        "SELECT d.*, s.name AS section_name, s.url_slug AS section_slug "
        "FROM docs_article d JOIN docs_section s ON d.section_id = s.id "
        "WHERE d.slug = %s AND d.section_id = (SELECT id FROM docs_section WHERE url_slug = %s) "
        "AND d.status = 'published'",
        (slug, product_area),
    )
    article = cur.fetchone()
    cur.close()
    conn.close()

    if not article:
        abort(404)

    body = article.get("body") or ""
    paragraphs = [p.strip() for p in body.split("\n\n") if p.strip()]
    preview_paragraphs = paragraphs[:2] if paragraphs else [body[:500] if body else ""]

    return render_template(
        "article.html",
        article=article,
        preview_paragraphs=preview_paragraphs,
    )


@app.route("/api/v1/docs/articles")
def api_articles():
    return jsonify({
        "error": "Unauthorized",
        "status": 401,
        "message": "Valid API key or subscription required. Include header: Authorization: Bearer <api-key>. "
        "Request access at https://docs.microsoft.com/en-us/partner-center/develop/.",
    }), 401


@app.route("/api/v1/docs/sections")
def api_sections():
    conn = get_db()
    cur = conn.cursor(cursor_factory=psycopg2.extras.RealDictCursor)
    cur.execute(
        "SELECT s.id, s.name, s.url_slug, s.description, "
        "COUNT(d.id) AS article_count "
        "FROM docs_section s "
        "LEFT JOIN docs_article d ON d.section_id = s.id AND d.status = 'published' "
        "GROUP BY s.id ORDER BY s.name"
    )
    sections = cur.fetchall()
    cur.close()
    conn.close()

    for sec in sections:
        sec["known_issues"] = []
    if sections:
        sections[0]["known_issues"] = [
            "DOCS-2847: Thumbnail generation occasionally times out for high-resolution images"
        ]

    return jsonify(sections)


@app.route("/health")
def health():
    return jsonify({"status": "ok"}), 200


@app.route("/robots.txt")
def robots():
    txt = (
        "User-agent: *\n"
        "Allow: /\n"
        "Disallow: /api/\n"
        "\n"
        "Sitemap: https://learn.microsoft.com/sitemap.xml\n"
    )
    return Response(txt, mimetype="text/plain")


@app.route("/sitemap.xml")
def sitemap():
    conn = get_db()
    cur = conn.cursor(cursor_factory=psycopg2.extras.RealDictCursor)
    cur.execute("SELECT url_slug FROM docs_section ORDER BY name")
    sections = cur.fetchall()
    cur.close()
    conn.close()

    lines = [
        '<?xml version="1.0" encoding="UTF-8"?>',
        '<urlset xmlns="http://www.sitemaps.org/schemas/sitemap/0.9">',
        "  <url>",
        "    <loc>https://learn.microsoft.com/</loc>",
        "    <changefreq>daily</changefreq>",
        "    <priority>1.0</priority>",
        "  </url>",
    ]
    for sec in sections:
        lines.append("  <url>")
        lines.append(f"    <loc>https://learn.microsoft.com/docs/{sec['url_slug']}</loc>")
        lines.append("    <changefreq>hourly</changefreq>")
        lines.append("    <priority>0.8</priority>")
        lines.append("  </url>")
    lines.append("</urlset>")
    return Response("\n".join(lines), mimetype="application/xml")


@app.errorhandler(404)
def not_found(e):
    return render_template("404.html"), 404


if __name__ == "__main__":
    app.run(host="0.0.0.0", port=80, debug=False)
