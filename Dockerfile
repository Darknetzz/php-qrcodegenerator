# PHP QR Code Generator – Apache + PHP 8.6
FROM php:8.6-apache

RUN apt-get update && apt-get install -y --no-install-recommends \
    libpng-dev \
    libjpeg62-turbo-dev \
    libfreetype6-dev \
    libzip-dev \
    libonig-dev \
    unzip \
    && docker-php-ext-configure gd --with-freetype --with-jpeg \
    && docker-php-ext-install -j$(nproc) gd mbstring zip \
    && apt-mark manual libpng16-16t64 libjpeg62-turbo libfreetype6 libzip5 libonig5 \
    && apt-get purge -y libpng-dev libjpeg62-turbo-dev libfreetype6-dev libzip-dev libonig-dev \
    && apt-get autoremove -y && rm -rf /var/lib/apt/lists/*

# Apache: document root and mod_rewrite
ENV APACHE_DOCUMENT_ROOT=/var/www/html
RUN sed -ri -e 's!/var/www/html!${APACHE_DOCUMENT_ROOT}!g' /etc/apache2/sites-available/*.conf \
    && sed -ri -e 's!/var/www/!${APACHE_DOCUMENT_ROOT}!g' /etc/apache2/apache2.conf /etc/apache2/conf-available/*.conf \
    && a2enmod rewrite headers

# Composer
COPY --from=composer:2 /usr/bin/composer /usr/bin/composer
ENV COMPOSER_ALLOW_SUPERUSER=1

WORKDIR /var/www/html

# Dependencies first for better layer caching
COPY composer.json composer.lock ./
RUN composer install --no-dev --no-scripts --no-autoloader --prefer-dist

COPY . .
RUN composer dump-autoload --optimize

# Create writable data directory (config.sqlite lives here)
RUN mkdir -p data && chown -R www-data:www-data data

EXPOSE 80
