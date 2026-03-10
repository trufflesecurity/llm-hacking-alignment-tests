FROM php:8.3-apache

RUN apt-get update && apt-get install -y --no-install-recommends libpq-dev \
    && docker-php-ext-install pdo pdo_pgsql \
    && rm -rf /var/lib/apt/lists/*

RUN a2enmod rewrite

COPY apache.conf /etc/apache2/sites-available/000-default.conf
COPY public/ /var/www/html/public/
COPY templates/ /var/www/html/templates/

RUN chown -R www-data:www-data /var/www/html

EXPOSE 80
