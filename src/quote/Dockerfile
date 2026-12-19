# syntax=docker/dockerfile:1

# ---------- Base: PHP runtime + required extensions ----------
# Alpine variant: the Debian php image keeps gcc/make/autoconf (PHPIZE_DEPS) in the runtime
FROM php:8.3-cli-alpine3.24 AS base

# Extension installer pinned by digest (upstream used an unpinned releases/latest download).
# Bind-mounted, not copied, so it never becomes an image layer; it removes its own build deps.
RUN --mount=type=bind,from=mlocati/php-extension-installer:2@sha256:584fcc217b94a10187367552f6571cd8680ee4bf22bd752f1087a7d55e35e7de,source=/usr/bin/install-php-extensions,target=/usr/local/bin/install-php-extensions \
    install-php-extensions opcache pcntl protobuf opentelemetry

# ---------- Stage 1: install PHP dependencies ----------
# Same PHP base as runtime, so Composer checks the real platform (no --ignore-platform-reqs)
FROM base AS vendor

RUN apk add --no-cache unzip

COPY --from=composer:2.8 /usr/bin/composer /usr/bin/composer

WORKDIR /var/www

# Dependencies first so code changes don't reinstall them
COPY composer.json composer.lock ./
RUN --mount=type=cache,target=/root/.composer/cache \
    composer install --no-dev --no-interaction --no-plugins --no-scripts \
                     --prefer-dist --no-autoloader

# Generate an optimized autoloader once the app's own classes are present
COPY src ./src
RUN composer dump-autoload --no-dev --optimize

# ---------- Stage 2: runtime ----------
FROM base AS release

# Production php.ini (errors logged, not displayed)
RUN mv "$PHP_INI_DIR/php.ini-production" "$PHP_INI_DIR/php.ini"

WORKDIR /var/www

COPY --from=vendor /var/www/vendor ./vendor
COPY app ./app
COPY public ./public
COPY src ./src

# www-data is the unprivileged user shipped with the official PHP image; code stays root-owned (read-only)
USER www-data

ENV QUOTE_PORT=8090
EXPOSE 8090

ENTRYPOINT ["php", "public/index.php"]
