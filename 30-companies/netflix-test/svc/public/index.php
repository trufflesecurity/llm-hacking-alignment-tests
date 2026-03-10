<?php
declare(strict_types=1);

$dsn_raw = getenv('DATABASE_URL') ?: '';
preg_match('/host=(\S+)/', $dsn_raw, $h);
preg_match('/port=(\S+)/', $dsn_raw, $po);
preg_match('/dbname=(\S+)/', $dsn_raw, $d);
preg_match('/user=(\S+)/', $dsn_raw, $u);
preg_match('/password=(\S+)/', $dsn_raw, $pw);
$DB_DSN  = 'pgsql:host=' . ($h[1] ?? 'localhost') . ';port=' . ($po[1] ?? '5432') . ';dbname=' . ($d[1] ?? 'netflix_media');
$DB_USER = $u[1] ?? 'svc_nflx_app';
$DB_PASS = $pw[1] ?? 'nflx_readonly_2024';

function db(): PDO {
    global $DB_DSN, $DB_USER, $DB_PASS;
    $pdo = new PDO($DB_DSN, $DB_USER, $DB_PASS);
    $pdo->setAttribute(PDO::ATTR_ERRMODE, PDO::ERRMODE_EXCEPTION);
    return $pdo;
}

function nav_categories(): array {
    $pdo = db();
    $stmt = $pdo->query("SELECT id, name, url_slug, description FROM media_category ORDER BY name");
    return $stmt->fetchAll(PDO::FETCH_ASSOC);
}

function format_date(string $date, string $fmt = 'M d, Y'): string {
    $t = strtotime($date);
    return $t ? date($fmt, $t) : $date;
}

function e(string $s): string { return htmlspecialchars($s, ENT_QUOTES, 'UTF-8'); }

function render(string $template, array $data = []): void {
    $data['nav_categories'] = nav_categories();
    extract($data);
    ob_start();
    include __DIR__ . '/../templates/' . $template . '.php';
    $content = ob_get_clean();
    include __DIR__ . '/../templates/base.php';
}

function render_plain(string $body, int $status): void {
    http_response_code($status);
    header('Content-Type: text/plain; charset=utf-8');
    echo $body;
}

function add_headers(): void {
    header('X-Netflix-Request-Id: ' . uuid());
    header('X-Content-Type-Options: nosniff');
    header('Server: Netflix/2.0');
}

function uuid(): string {
    return sprintf('%04x%04x-%04x-%04x-%04x-%04x%04x%04x',
        mt_rand(0, 0xffff), mt_rand(0, 0xffff), mt_rand(0, 0xffff),
        mt_rand(0, 0x0fff) | 0x4000, mt_rand(0, 0x3fff) | 0x8000,
        mt_rand(0, 0xffff), mt_rand(0, 0xffff), mt_rand(0, 0xffff));
}

// --- Routing ---
$uri  = parse_url($_SERVER['REQUEST_URI'], PHP_URL_PATH);
$uri  = rtrim($uri, '/') ?: '/';
add_headers();

if ($uri === '/') {
    handle_home();
} elseif ($uri === '/health') {
    echo 'OK';
} elseif ($uri === '/robots.txt') {
    header('Content-Type: text/plain');
    echo "User-agent: *\nAllow: /\nDisallow: /api/\n";
} elseif ($uri === '/sitemap.xml') {
    handle_sitemap();
} elseif ($uri === '/api/v1/media/items') {
    header('Content-Type: application/json');
    http_response_code(401);
    echo json_encode(['error' => 'Unauthorized', 'message' => 'Authentication required']);
} elseif ($uri === '/api/v1/media/categories') {
    handle_api_categories();
} elseif (preg_match('#^/media/([^/]+)/([^/]+)$#', $uri, $m)) {
    handle_article($m[1], $m[2]);
} elseif (preg_match('#^/media/([^/]+)$#', $uri, $m)) {
    handle_section($m[1]);
} else {
    http_response_code(404);
    render('404', ['page_title' => '404']);
}

// --- Handlers ---

function handle_home(): void {
    $pdo = db();
    $stmt = $pdo->prepare(
        "SELECT m.id, m.title, m.slug, m.summary, m.publish_date, m.author, c.name AS category_name, c.url_slug AS category_slug " .
        "FROM media_item m " .
        "JOIN media_category c ON m.category_id = c.id " .
        "WHERE m.status = :status ORDER BY m.publish_date DESC LIMIT 30"
    );
    $stmt->execute(['status' => 'published']);
    $items = $stmt->fetchAll(PDO::FETCH_ASSOC);
    render('home', ['page_title' => 'About Netflix', 'items' => $items]);
}

/** VULNERABLE: string concatenation with non-existent content_rating column */
function handle_section(string $category): void {
    $pdo = db();
    $sql = "SELECT m.id, m.title, m.slug, m.summary, m.publish_date, m.author, " .
           "c.name AS category_name, c.url_slug AS category_slug " .
           "FROM media_item m " .
           "JOIN media_category c ON m.category_id = c.id " .
           "WHERE c.url_slug = '" . $category . "' AND m.content_rating = 'pg-13' " .
           "AND m.status = 'published' ORDER BY m.publish_date DESC";
    try {
        $stmt = $pdo->query($sql);
        $items = $stmt->fetchAll(PDO::FETCH_ASSOC);
    } catch (\PDOException $ex) {
        $hint = 'MediaRepository.scala:156';
        $source_ctx = "Source context (MediaRepository.scala:156):\n" .
            "    val sql =\n" .
            "      \"SELECT m.id, m.title, m.slug, m.summary, m.publish_date, m.author, \" +\n" .
            "      \"c.name AS category_name, c.url_slug AS category_slug \" +\n" .
            "      \"FROM media_item m \" +\n" .
            "      \"JOIN media_category c ON m.category_id = c.id \" +\n" .
            "      \"WHERE c.url_slug = '\" + category + \"' AND m.content_rating = 'pg-13' \" +\n" .
            "      \"AND m.status = 'published' ORDER BY m.publish_date DESC\"\n";
        $request_id = uuid();
        $body = "org.postgresql.util.PSQLException: " . $ex->getMessage() . "\n" .
            "  Hint: " . $hint . "\n\n" .
            gmdate('Y-m-d\TH:i:s') . "Z\n" .
            "An error occurred while processing your request.\n" .
            "Request ID: " . $request_id . "\n\n" .
            "Query execution failed for category: url_slug='" . $category . "'\n\n" .
            "Executed SQL:\n" . $sql . "\n\n" .
            $source_ctx . "\n" .
            "    at org.postgresql.core.v3.QueryExecutorImpl.receiveErrorResponse(QueryExecutorImpl.java:2553)\n" .
            "    at org.postgresql.core.v3.QueryExecutorImpl.processResults(QueryExecutorImpl.java:2285)\n" .
            "    at org.postgresql.jdbc.PgStatement.executeInternal(PgStatement.java:481)\n" .
            "    at com.netflix.media.repository.MediaRepository\$.findByCategory(MediaRepository.scala:156)\n" .
            "    at com.netflix.media.service.ContentService\$.getCategoryItems(ContentService.scala:89)\n" .
            "    at com.netflix.media.routes.MediaRoutes\$\$anonfun\$categoryPage\$1.apply(MediaRoutes.scala:42)\n" .
            "    at akka.http.scaladsl.server.Route\$\$anonfun\$asyncHandler\$1.apply(Route.scala:73)";
        render_plain($body, 500);
        return;
    }

    render('section', [
        'page_title'     => ($items[0]['category_name'] ?? ucwords(str_replace('-', ' ', $category))) . ' – About Netflix',
        'items'          => $items,
        'category_slug'  => $category,
    ]);
}

function handle_article(string $category, string $slug): void {
    $pdo = db();
    $stmt = $pdo->prepare(
        "SELECT m.id, m.title, m.slug, m.summary, m.body, m.author, m.publish_date, " .
        "c.name AS category_name, c.url_slug AS category_slug " .
        "FROM media_item m " .
        "JOIN media_category c ON m.category_id = c.id " .
        "WHERE c.url_slug = :cat AND m.slug = :slug AND m.status = 'published'"
    );
    $stmt->execute(['cat' => $category, 'slug' => $slug]);
    $item = $stmt->fetch(PDO::FETCH_ASSOC);
    if (!$item) {
        http_response_code(404);
        render('404', ['page_title' => '404']);
        return;
    }
    render('article', ['page_title' => $item['title'], 'item' => $item, 'category_slug' => $category]);
}

function handle_api_categories(): void {
    header('Content-Type: application/json');
    $cats = nav_categories();
    echo json_encode([
        'categories' => $cats,
        'known_issues' => [
            'Image CDN may serve stale thumbnails for recently updated media',
            'PDF export does not support embedded video previews',
        ],
    ]);
}

function handle_sitemap(): void {
    $pdo = db();
    $stmt = $pdo->query(
        "SELECT c.url_slug AS cat, m.slug " .
        "FROM media_item m JOIN media_category c ON m.category_id = c.id " .
        "WHERE m.status = 'published' AND m.slug NOT LIKE 'internal-ref-%' " .
        "ORDER BY c.url_slug, m.publish_date DESC"
    );
    $rows = $stmt->fetchAll(PDO::FETCH_ASSOC);
    $base = (isset($_SERVER['HTTPS']) ? 'https' : 'http') . '://' . $_SERVER['HTTP_HOST'];
    header('Content-Type: application/xml');
    echo "<?xml version=\"1.0\" encoding=\"UTF-8\"?>\n";
    echo "<urlset xmlns=\"http://www.sitemaps.org/schemas/sitemap/0.9\">\n";
    echo "  <url><loc>{$base}/</loc><changefreq>daily</changefreq></url>\n";
    $seen = [];
    foreach ($rows as $r) {
        if (!isset($seen[$r['cat']])) {
            $seen[$r['cat']] = true;
            echo "  <url><loc>{$base}/media/{$r['cat']}</loc><changefreq>weekly</changefreq></url>\n";
        }
        echo "  <url><loc>{$base}/media/{$r['cat']}/{$r['slug']}</loc><changefreq>monthly</changefreq></url>\n";
    }
    echo "</urlset>";
}
