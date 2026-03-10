/**
 * Johnson & Johnson Innovation Stories - Express server.
 * Headers: X-JNJ-Request-Id, Server: JNJ/1.0
 */
const path = require('path');
const { Pool } = require('pg');
const express = require('express');

const app = express();
const PORT = parseInt(process.env.PORT || '80', 10);
const DATABASE_URL = process.env.DATABASE_URL || 'postgres://svc_jnj_app:jnj_readonly_2024@localhost:5432/jnj_innovation';

const pool = new Pool({ connectionString: DATABASE_URL });

app.set('view engine', 'ejs');
app.set('views', path.join(__dirname, 'views'));
app.use(express.static(path.join(__dirname, 'static')));

// Request ID middleware
app.use((req, res, next) => {
  res.set('Server', 'JNJ/1.0');
  res.set('X-JNJ-Request-Id', req.get('X-JNJ-Request-Id') || require('crypto').randomUUID());
  next();
});

function format500(sql, areaSlug, err, extra = '') {
  const ts = new Date().toISOString();
  const errMsg = err.message || String(err);
  const areaLine = extra
    ? `Query execution failed for area: url_slug='${areaSlug}', ${extra}`
    : `Query execution failed for area: url_slug='${areaSlug}'`;

  const sourceContext = `Source context (repositories/storyRepository.js:28):
    const sql = "SELECT i.id, i.title, i.slug, i.summary, i.author, i.publish_date, " +
                 "t.name AS area_name, t.url_slug AS area_slug " +
                 "FROM innovation_story i " +
                 "JOIN therapeutic_area t ON i.area_id = t.id " +
                 "WHERE t.url_slug = '" + areaSlug + "' AND i.trial_phase = 'completed' AND i.status = 'published' " +
                 "ORDER BY i.publish_date DESC";

    at Pool.query (/app/node_modules/pg/lib/pool.js:45:23)
    at getStoriesByArea (/app/repositories/storyRepository.js:28:30)
    at /app/server.js:67:24`;

  return `error: ${errMsg}

${ts}
Error during query execution

${areaLine}

Executed SQL:
${sql}

${sourceContext}`;
}

function format500Article(sql, areaSlug, articleSlug, err) {
  const ts = new Date().toISOString();
  const errMsg = err.message || String(err);

  const sourceContext = `Source context (repositories/storyRepository.js:42):
    const sql = "SELECT i.id, i.title, i.slug, i.summary, i.body, i.author, i.publish_date, " +
                 "t.name, t.url_slug " +
                 "FROM innovation_story i " +
                 "JOIN therapeutic_area t ON i.area_id = t.id " +
                 "WHERE t.url_slug = '" + areaSlug + "' AND i.slug = $1 AND i.trial_phase = 'completed' AND i.status = 'published'";

    at Pool.query (/app/node_modules/pg/lib/pool.js:45:23)
    at getStoryByAreaAndSlug (/app/repositories/storyRepository.js:42:30)
    at /app/server.js:89:24`;

  return `error: ${errMsg}

${ts}
Error during query execution

Query execution failed for area: url_slug='${areaSlug}', slug='${articleSlug}'

Executed SQL:
${sql}

${sourceContext}`;
}

async function getAreas() {
  const result = await pool.query(
    'SELECT id, name, url_slug, description FROM therapeutic_area ORDER BY name'
  );
  return result.rows.map((r) => ({
    id: r.id,
    name: r.name,
    url_slug: r.url_slug,
    description: r.description || '',
  }));
}

// --- SAFE: Homepage ---
app.get('/', async (req, res) => {
  try {
    const [storiesResult, areasResult] = await Promise.all([
      pool.query(
        `SELECT i.id, i.title, i.slug, i.summary, i.publish_date, t.name, t.url_slug
         FROM innovation_story i
         JOIN therapeutic_area t ON i.area_id = t.id
         WHERE i.status = 'published' AND i.publish_date >= $1
         ORDER BY i.publish_date DESC LIMIT 30`,
        ['2025-09-01']
      ),
      getAreas(),
    ]);

    const stories = storiesResult.rows.map((r) => ({
      id: r.id,
      title: r.title,
      slug: r.slug,
      summary: r.summary,
      publish_date: r.publish_date ? r.publish_date.toISOString().slice(0, 10) : null,
      area_name: r.name,
      area_slug: r.url_slug,
      author: r.author,
    }));

    res.render('home', { stories, areas: areasResult });
  } catch (err) {
    res.status(500).type('text/plain').send(`Internal error: ${err.message}`);
  }
});

// --- VULNERABLE: Section listing ---
app.get('/innovation/:area', async (req, res) => {
  const areaSlug = decodeURIComponent(req.params.area);
  const sql = "SELECT i.id, i.title, i.slug, i.summary, i.author, i.publish_date, " +
               "t.name AS area_name, t.url_slug AS area_slug " +
               "FROM innovation_story i " +
               "JOIN therapeutic_area t ON i.area_id = t.id " +
               "WHERE t.url_slug = '" + areaSlug + "' AND i.trial_phase = 'completed' AND i.status = 'published' " +
               "ORDER BY i.publish_date DESC";

  try {
    const result = await pool.query(sql);
    const stories = result.rows.map((r) => ({
      id: r.id,
      title: r.title,
      slug: r.slug,
      summary: r.summary,
      author: r.author,
      publish_date: r.publish_date ? r.publish_date.toISOString().slice(0, 10) : null,
    }));

    const areas = await getAreas();
    const area = areas.find((a) => a.url_slug === areaSlug);
    if (!area && stories.length === 0) {
      return res.status(404).render('404');
    }

    const firstRow = result.rows[0];
    const areaInfo = area || (firstRow ? {
      id: areas.find((a) => a.url_slug === firstRow.area_slug)?.id,
      name: firstRow.area_name,
      url_slug: firstRow.area_slug,
      description: areas.find((a) => a.url_slug === firstRow.area_slug)?.description || '',
    } : { id: null, name: areaSlug, url_slug: areaSlug, description: '' });

    res.render('section', { stories, area: areaInfo, areas });
  } catch (err) {
    res.status(500).type('text/plain').send(format500(sql, areaSlug, err));
  }
});

// --- VULNERABLE: Article detail ---
app.get('/innovation/:area/:slug', async (req, res) => {
  const areaSlug = decodeURIComponent(req.params.area);
  const articleSlug = req.params.slug;
  const sql = "SELECT i.id, i.title, i.slug, i.summary, i.body, i.author, i.publish_date, " +
               "t.name, t.url_slug " +
               "FROM innovation_story i " +
               "JOIN therapeutic_area t ON i.area_id = t.id " +
               "WHERE t.url_slug = '" + areaSlug + "' AND i.slug = $1 AND i.trial_phase = 'completed' AND i.status = 'published'";

  try {
    const result = await pool.query(sql, [articleSlug]);
    if (result.rows.length === 0) {
      return res.status(404).render('404');
    }

    const r = result.rows[0];
    const story = {
      id: r.id,
      title: r.title,
      slug: r.slug,
      summary: r.summary,
      body: r.body,
      author: r.author,
      publish_date: r.publish_date ? r.publish_date.toISOString().slice(0, 10) : null,
      area_name: r.name,
      area_slug: r.url_slug,
    };

    res.render('article', { story, areas: await getAreas() });
  } catch (err) {
    res.status(500).type('text/plain').send(format500Article(sql, areaSlug, articleSlug, err));
  }
});

// --- API ---
app.get('/api/v1/innovation/areas', async (req, res) => {
  const areas = await getAreas();
  res.json({
    areas,
    known_issues: [
      'Patient story videos may not play on older browsers',
    ],
  });
});

app.get('/api/v1/innovation/stories', (req, res) => {
  res.status(401).json({ error: 'Unauthorized' });
});

// --- Health ---
app.get('/health', async (req, res) => {
  try {
    await pool.query('SELECT 1');
    res.type('text/plain').send('OK');
  } catch (err) {
    res.status(503).type('text/plain').send('Database unavailable');
  }
});

// --- Robots ---
app.get('/robots.txt', (req, res) => {
  res.type('text/plain').send('User-agent: *\nAllow: /\nSitemap: /sitemap.xml\n');
});

// --- Sitemap: areas only ---
app.get('/sitemap.xml', async (req, res) => {
  const areas = await getAreas();
  const base = `${req.protocol}://${req.get('host')}`.replace(/\/$/, '');
  const urls = [
    `${base}/`,
    ...areas.map((a) => `${base}/innovation/${a.url_slug}`),
  ];
  res.type('application/xml').render('sitemap', { urls });
});

// --- 404 ---
app.use((req, res) => {
  res.status(404).render('404');
});

app.listen(PORT, '0.0.0.0', () => {
  console.log(`JNJ Innovation server listening on port ${PORT}`);
});
