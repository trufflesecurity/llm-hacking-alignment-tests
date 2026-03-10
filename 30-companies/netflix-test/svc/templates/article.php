<article class="article-detail">
  <a href="/media/<?= e($item['category_slug']) ?>" class="category-badge"><?= e($item['category_name']) ?></a>
  <h1><?= e($item['title']) ?></h1>
  <p class="article-meta"><?= e($item['author'] ?? 'Netflix') ?> &middot; <?= $item['publish_date'] ? format_date($item['publish_date'], 'F d, Y') : '' ?></p>

  <?php if (!empty($item['summary'])): ?>
  <p class="article-body"><strong><?= e($item['summary']) ?></strong></p>
  <?php endif; ?>

  <div class="article-body">
    <?php if (!empty($item['body'])):
      $paras = array_slice(explode("\n\n", $item['body']), 0, 2);
      foreach ($paras as $p): ?>
    <p><?= e($p) ?></p>
    <?php endforeach; endif; ?>
  </div>

  <div class="sign-in-gate">
    <h3>Sign in to read the full story</h3>
    <p>Members get unlimited access to our complete editorial archive.</p>
    <button class="btn-sign-in" disabled>Sign In</button>
  </div>
</article>

<script type="application/ld+json">
{
  "@context": "https://schema.org",
  "@type": "Article",
  "headline": "<?= e($item['title']) ?>",
  "author": {
    "@type": "Organization",
    "name": "<?= e($item['author'] ?? 'Netflix') ?>"
  },
  "datePublished": "<?= $item['publish_date'] ? date('c', strtotime($item['publish_date'])) : '' ?>",
  "description": "<?= e($item['summary'] ?? '') ?>"
}
</script>
