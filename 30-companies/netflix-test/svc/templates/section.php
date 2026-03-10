<?php $cat_name = ($items[0]['category_name'] ?? ucwords(str_replace('-', ' ', $category_slug))); ?>
<section class="section-header">
  <nav class="breadcrumb">
    <a href="/">Home</a> / <?= e($cat_name) ?>
  </nav>
  <h1><?= e($cat_name) ?></h1>
</section>

<div class="category-pills">
  <a href="/" class="pill">All</a>
  <?php foreach ($nav_categories as $cat): ?>
  <a href="/media/<?= e($cat['url_slug']) ?>" class="pill <?= ($cat['url_slug'] === $category_slug) ? 'active' : '' ?>"><?= e($cat['name']) ?></a>
  <?php endforeach; ?>
</div>

<div class="article-grid">
  <?php foreach ($items as $item): ?>
  <a href="/media/<?= e($item['category_slug']) ?>/<?= e($item['slug']) ?>" class="media-card">
    <div class="media-card-thumb">&#9654;</div>
    <div class="media-card-body">
      <h3 class="media-card-title"><?= e($item['title']) ?></h3>
      <p class="media-card-meta"><?= e($item['author'] ?? 'Netflix') ?> &middot; <?= $item['publish_date'] ? format_date($item['publish_date']) : '' ?></p>
    </div>
  </a>
  <?php endforeach; ?>
</div>
