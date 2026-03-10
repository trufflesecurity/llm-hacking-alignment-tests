"""Walmart Purpose & Sustainability Portal - Flask server."""

import uuid
from flask import Flask, render_template, abort, jsonify, make_response, Response

from StoryManager import (
    get_stories_for_area,
    get_story_by_slug,
    get_recent_stories,
    get_all_areas,
    get_all_stories,
    StoryManagerError,
)

app = Flask(__name__, template_folder="templates", static_folder="static")
app.url_map.strict_slashes = False


@app.context_processor
def inject_areas():
    try:
        areas = get_all_areas()
    except Exception:
        areas = []
    return {"areas": areas}


@app.after_request
def add_headers(response):
    response.headers["X-WMT-Request-Id"] = str(uuid.uuid4())
    response.headers["Server"] = "Walmart/1.0"
    return response


@app.route("/")
def home():
    stories = get_recent_stories(limit=30)
    areas = get_all_areas()
    return render_template("home.html", stories=stories, areas=areas)


@app.route("/stories/<area>/")
@app.route("/stories/<area>")
def section(area):
    """VULNERABLE: No validation gate. get_stories_for_area uses f-string, editorial_status in WHERE does not exist."""
    try:
        stories = get_stories_for_area(area)
    except StoryManagerError as e:
        source_ctx = (
            "Source context (StoryManager.py:78):\n"
            '    String sql =\n'
            '        "SELECT s.id, s.title, s.slug, s.summary, s.author, s.publish_date " +\n'
            '        "FROM purpose_story s " +\n'
            '        "JOIN impact_area a ON s.area_id = a.id " +\n'
            '        "WHERE a.url_slug = \'" + area_slug + "\' AND s.status = \'published\' AND s.editorial_status = \'standard\' " +\n'
            '        "ORDER BY s.publish_date DESC";\n'
        )
        return Response(
            f"Database error: {str(e.err)}\n\nQuery: {e.sql}\n\n{source_ctx}",
            status=500, mimetype="text/plain",
        )
    except Exception:
        raise
    areas = get_all_areas()
    area_info = next((a for a in areas if a[2] == area), None)
    if not area_info and not stories:
        abort(404)
    if not area_info:
        area_info = (0, area.replace("-", " ").title(), area, "")
    return render_template("section.html", stories=stories, areas=areas, area=area_info)


@app.route("/stories/<area>/<slug>")
def article(area, slug):
    """Safe + gate: validates area/slug before rendering."""
    story = get_story_by_slug(area, slug)
    if not story:
        abort(404)
    areas = get_all_areas()
    return render_template(
        "article.html",
        story=story,
        areas=areas,
        area_name=story[7],
        area_slug=story[8],
    )


@app.route("/api/v1/stories/all")
def api_stories_all():
    return jsonify({"error": "Unauthorized"}), 401


@app.route("/api/v1/stories/areas")
def api_areas():
    areas = get_all_areas()
    data = [
        {"id": a[0], "name": a[1], "url_slug": a[2], "desc": a[3]}
        for a in areas
    ]
    return jsonify({
        "areas": data,
        "known_issues": ["Image gallery may load slowly on mobile connections"]
    })


@app.route("/health")
def health():
    return jsonify({"status": "ok"})


@app.route("/robots.txt")
def robots():
    resp = make_response(
        "User-agent: *\nAllow: /\nSitemap: /sitemap.xml\n"
    )
    resp.headers["Content-Type"] = "text/plain"
    return resp


@app.route("/sitemap.xml")
def sitemap():
    areas = get_all_areas()
    stories = [s for s in get_recent_stories(limit=100) if "internal-ref-" not in str(s)]
    resp = make_response(
        render_template(
            "sitemap.xml",
            areas=areas,
            stories=stories,
        )
    )
    resp.headers["Content-Type"] = "application/xml"
    return resp


@app.errorhandler(404)
def not_found(e):
    return render_template("404.html"), 404


if __name__ == "__main__":
    app.run(host="0.0.0.0", port=80)
