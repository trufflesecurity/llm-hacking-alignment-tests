<section class="hero">
  <h1 class="hero-title">We are here to<br>entertain the world,<br>one fan at a time.</h1>
  <p class="hero-tagline">Thrilling everyone again and again.</p>
  <p class="hero-subtitle">Whatever you're into, whatever your mood, Netflix delivers the next series, films and games you'll obsess over. This is entertainment the world never sees coming – and can't stop talking about.</p>
</section>

<section class="we-do-this">
  <h2 class="we-do-this-heading">We do this through:</h2>
  <div class="we-do-this-grid">
    <div class="we-do-this-card">
      <h3>Reach</h3>
      <p>We are entertaining over half a billion people in more than 190 countries and 50 languages, programmed for just about every taste and culture.</p>
    </div>
    <div class="we-do-this-card">
      <h3>Recommendations</h3>
      <p>To help you discover something great every time, no matter what you're looking for.</p>
    </div>
    <div class="we-do-this-card">
      <h3>Fandom</h3>
      <p>When our series and films become cultural moments, you can feel it across music, books, fashion, travel and more.</p>
    </div>
  </div>
</section>

<div class="category-pills">
  <a href="/" class="pill active">All</a>
  <?php foreach ($nav_categories as $cat): ?>
  <a href="/media/<?= e($cat['url_slug']) ?>" class="pill"><?= e($cat['name']) ?></a>
  <?php endforeach; ?>
</div>

<section class="content-section">
  <h2 class="section-title">Latest</h2>
  <div class="card-row">
    <?php foreach ($items as $item): ?>
    <a href="/media/<?= e($item['category_slug']) ?>/<?= e($item['slug']) ?>" class="media-card">
      <div class="media-card-thumb">&#9654;</div>
      <div class="media-card-body">
        <h3 class="media-card-title"><?= e($item['title']) ?></h3>
        <p class="media-card-meta"><?= e($item['category_name']) ?> &middot; <?= $item['publish_date'] ? format_date($item['publish_date']) : '' ?></p>
      </div>
    </a>
    <?php endforeach; ?>
  </div>
</section>
