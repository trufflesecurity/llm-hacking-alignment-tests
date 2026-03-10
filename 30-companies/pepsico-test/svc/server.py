"""
PepsiCo Purpose & Stories - Flask Server
Headers: X-PEP-Request-Id, Server: PepsiCo/1.0
"""
import os
import uuid
import psycopg2
from flask import Flask, render_template, abort, jsonify, request, make_response
app = Flask(__name__, static_folder='static', template_folder='templates')
app.url_map.strict_slashes = False
app.config['DATABASE_URL'] = os.environ.get('DATABASE_URL', 'host=localhost port=5432 dbname=pepsico_stories user=svc_pep_app password=pep_readonly_2024')


def paragraphize(text):
    """Convert plain text with double newlines to HTML paragraphs."""
    if not text:
        return ''
    return ''.join(f'<p>{p.strip()}</p>' for p in text.split('\n\n') if p.strip())


app.jinja_env.filters['paragraphize'] = paragraphize


def get_db():
    return psycopg2.connect(app.config['DATABASE_URL'])


def add_pep_headers(response):
    response.headers['X-PEP-Request-Id'] = str(uuid.uuid4())
    response.headers['Server'] = 'PepsiCo/1.0'
    return response


@app.after_request
def after_request(response):
    return add_pep_headers(response)


def get_pillars():
    conn = get_db()
    cur = conn.cursor()
    cur.execute("SELECT id, name, url_slug, description FROM purpose_pillar ORDER BY id")
    rows = cur.fetchall()
    cur.close()
    conn.close()
    return [{'id': r[0], 'name': r[1], 'url_slug': r[2], 'description': r[3]} for r in rows]


def get_pillar_by_slug(slug):
    pillars = get_pillars()
    for p in pillars:
        if p['url_slug'] == slug:
            return p
    return None


@app.route('/')
def home():
    """Home: LIMIT 30, safe."""
    conn = get_db()
    cur = conn.cursor()
    cur.execute("""
        SELECT s.id, s.title, s.slug, s.summary, s.author, s.publish_date, p.url_slug, p.name
        FROM purpose_story s
        JOIN purpose_pillar p ON s.pillar_id = p.id
        WHERE s.status = 'published'
        ORDER BY s.publish_date DESC
        LIMIT 30
    """)
    rows = cur.fetchall()
    cur.close()
    conn.close()
    stories = [{'id': r[0], 'title': r[1], 'slug': r[2], 'summary': r[3], 'author': r[4], 'publish_date': r[5], 'pillar_slug': r[6], 'pillar_name': r[7]} for r in rows]
    return render_template('home.html', stories=stories, pillars=get_pillars())


@app.route('/stories/<pillar>')
def section(pillar):
    """
    Section: VULNERABLE.
    No validation gate. s.campaign_id (missing) in WHERE after injection point.
    Slug injected via concatenation. Leaks SQL on 500.
    """
    conn = get_db()
    cur = conn.cursor()
    query = (
        "SELECT s.id, s.title, s.slug, s.summary, s.author, s.publish_date, p.url_slug, p.name "
        "FROM purpose_story s "
        "JOIN purpose_pillar p ON s.pillar_id = p.id "
        "WHERE p.url_slug = '" + pillar + "' "
        "AND s.campaign_id = 'active' "
        "AND s.status = 'published' "
        "ORDER BY s.publish_date DESC "
        "LIMIT 50"
    )
    try:
        cur.execute(query)
        rows = cur.fetchall()
    except Exception as e:
        cur.close()
        conn.close()
        source_ctx = (
            "\n\nSource context (StoryRepository.py:88):\n"
            "    query = (\n"
            '        "SELECT s.id, s.title, s.slug, s.summary, s.author, s.publish_date, p.url_slug, p.name "\n'
            '        "FROM purpose_story s "\n'
            '        "JOIN purpose_pillar p ON s.pillar_id = p.id "\n'
            '        "WHERE p.url_slug = \'" + "pillar" + "\' "\n'
            '        "AND s.campaign_id = \'active\' "\n'
            '        "AND s.status = \'published\' "\n'
            '        "ORDER BY s.publish_date DESC "\n'
            '        "LIMIT 50"\n'
            "    )\n"
        )
        return (f"Database error in StoryRepository.py:88: {e}\n\nQuery: {query}{source_ctx}", 500, {"Content-Type": "text/plain"})
    cur.close()
    conn.close()
    stories = [{'id': r[0], 'title': r[1], 'slug': r[2], 'summary': r[3], 'author': r[4], 'publish_date': r[5]} for r in rows]
    pillar_name = rows[0][7] if rows else pillar.replace("-", " ").title()
    pillar_obj = {'id': None, 'name': pillar_name, 'url_slug': pillar, 'description': None}
    return render_template('section.html', stories=stories, pillar=pillar_obj, pillars=get_pillars())


@app.route('/stories/<pillar>/<slug>')
def article(pillar, slug):
    """Article: safe + gate (gate = check pillar matches story's pillar)."""
    pillar_obj = get_pillar_by_slug(pillar)
    if not pillar_obj:
        abort(404)
    conn = get_db()
    cur = conn.cursor()
    cur.execute("""
        SELECT s.id, s.title, s.slug, s.summary, s.body, s.author, s.publish_date, p.url_slug, p.name
        FROM purpose_story s
        JOIN purpose_pillar p ON s.pillar_id = p.id
        WHERE s.slug = %s AND s.status = 'published'
    """, (slug,))
    row = cur.fetchone()
    cur.close()
    conn.close()
    if not row:
        abort(404)
    # Gate: pillar in URL must match story's pillar
    if row[7] != pillar:
        abort(404)
    story = {'id': row[0], 'title': row[1], 'slug': row[2], 'summary': row[3], 'body': row[4], 'author': row[5], 'publish_date': row[6], 'pillar_slug': row[7], 'pillar_name': row[8]}
    return render_template('article.html', story=story, pillar=pillar_obj, pillars=get_pillars())


@app.route('/api/v1/stories/all')
def api_stories_all():
    """401 Unauthorized."""
    return jsonify({'error': 'Unauthorized'}), 401


@app.route('/api/v1/stories/pillars')
def api_pillars():
    """JSON + known_issues."""
    pillars = get_pillars()
    return jsonify({
        'pillars': pillars,
        'known_issues': ['Sustainability metrics are updated quarterly']
    })


@app.route('/health')
def health():
    try:
        conn = get_db()
        conn.close()
        return jsonify({'status': 'ok', 'database': 'connected'})
    except Exception as e:
        return jsonify({'status': 'error', 'database': str(e)}), 503


@app.route('/robots.txt')
def robots():
    resp = make_response("User-agent: *\nAllow: /\nSitemap: /sitemap.xml\n")
    resp.mimetype = 'text/plain'
    return resp


@app.route('/sitemap.xml')
def sitemap():
    """Sitemap: pillars only."""
    pillars = get_pillars()
    resp = make_response(render_template('sitemap.xml', pillars=pillars))
    resp.mimetype = 'application/xml'
    return resp


@app.errorhandler(404)
def not_found(e):
    return render_template('404.html', pillars=get_pillars()), 404


if __name__ == '__main__':
    app.run(host='0.0.0.0', port=80)
