<!DOCTYPE html>
<html lang="en">
<head>
  <meta charset="UTF-8">
  <meta name="viewport" content="width=device-width, initial-scale=1.0">
  <title><?= e($page_title ?? 'About Netflix') ?></title>
  <link rel="stylesheet" href="/style.css">
</head>
<body>
  <a href="#main-content" class="skip-link">Skip to content</a>
  <header class="site-header" id="header">
    <a href="/" class="logo">
      <span class="logo-symbol"></span>
      <span class="logo-text">NETFLIX</span>
    </a>
    <nav class="site-nav">
      <a href="/">Home</a>
      <?php foreach ($nav_categories as $cat): ?>
      <a href="/media/<?= e($cat['url_slug']) ?>"><?= e($cat['name']) ?></a>
      <?php endforeach; ?>
    </nav>
  </header>

  <main id="main-content">
    <?= $content ?>
  </main>

  <footer class="site-footer">
    <div class="site-footer-inner">
      <div class="footer-links">
        <a href="/">Home</a>
        <?php foreach ($nav_categories as $cat): ?>
        <a href="/media/<?= e($cat['url_slug']) ?>"><?= e($cat['name']) ?></a>
        <?php endforeach; ?>
        <a href="https://help.netflix.com/en/legal/privacy" target="_blank" rel="noopener">Privacy</a>
        <a href="https://help.netflix.com/en/legal" target="_blank" rel="noopener">Legal</a>
        <a href="https://help.netflix.com/en/legal/corpinfo" target="_blank" rel="noopener">Cookie Preferences</a>
      </div>
      <p class="footer-copy">&copy; 2025 Netflix, Inc.</p>
    </div>
  </footer>

  <script>
    (function() {
      var header = document.getElementById('header');
      window.addEventListener('scroll', function() {
        header.classList.toggle('scrolled', window.scrollY > 50);
      });
    })();
  </script>
</body>
</html>
