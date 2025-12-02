ARG PHP_VERSION=8.3
FROM wordpress:php${PHP_VERSION}-apache

# Arguments de build
ARG USER_ID=1000
ARG GROUP_ID=1000
ARG XDEBUG_ENABLED=false

# Métadonnées
LABEL maintainer="votre@email.com"
LABEL description="Image WordPress personnalisée pour le développement"

# Installation des dépendances système
RUN apt-get update && apt-get install -y \
    # Outils de base
    vim \
    nano \
    git \
    unzip \
    zip \
    wget \
    curl \
    less \
    # Librairies pour extensions PHP
    libzip-dev \
    libpng-dev \
    libjpeg-dev \
    libfreetype6-dev \
    libonig-dev \
    libxml2-dev \
    libicu-dev \
    # Outils réseau
    netcat-traditional \
    iputils-ping \
    # Outils de développement
    default-mysql-client \
    && rm -rf /var/lib/apt/lists/*

# Installation des extensions PHP requises pour WordPress + développement
RUN docker-php-ext-configure gd --with-freetype --with-jpeg \
    && docker-php-ext-install -j$(nproc) \
    gd \
    mysqli \
    pdo \
    pdo_mysql \
    opcache \
    zip \
    intl \
    exif \
    bcmath

# Installation de Redis pour PHP (pour le cache)
# Utiliser la dernière version compatible au lieu d'une version spécifique
RUN pecl install redis \
    && docker-php-ext-enable redis

# Installation conditionnelle de Xdebug
# Utiliser la dernière version compatible au lieu d'une version spécifique
RUN if [ "$XDEBUG_ENABLED" = "true" ]; then \
        pecl install xdebug \
        && docker-php-ext-enable xdebug; \
    fi

# Installation de WP-CLI
RUN curl -O https://raw.githubusercontent.com/wp-cli/builds/gh-pages/phar/wp-cli.phar \
    && chmod +x wp-cli.phar \
    && mv wp-cli.phar /usr/local/bin/wp \
    && wp --info --allow-root

# Installation de Composer (gestionnaire de dépendances PHP)
RUN curl -sS https://getcomposer.org/installer | php -- --install-dir=/usr/local/bin --filename=composer \
    && composer --version

# Installation de Node.js et npm (pour compiler les assets)
RUN curl -fsSL https://deb.nodesource.com/setup_20.x | bash - \
    && apt-get install -y nodejs \
    && npm install -g npm@latest \
    && node --version \
    && npm --version

# Modification de l'utilisateur www-data pour correspondre à l'UID/GID de l'hôte
# C'est LA solution pour éviter les problèmes de permissions
RUN usermod -u ${USER_ID} www-data \
    && groupmod -g ${GROUP_ID} www-data

# Configuration d'Apache
RUN a2enmod rewrite headers expires deflate \
    && sed -i 's/AllowOverride None/AllowOverride All/g' /etc/apache2/apache2.conf

# Création des répertoires nécessaires avec les bonnes permissions
RUN mkdir -p \
    /var/www/html/wp-content/uploads \
    /var/www/html/wp-content/themes \
    /var/www/html/wp-content/plugins \
    /var/www/html/wp-content/cache \
    /var/log/apache2 \
    && chown -R www-data:www-data /var/www/html /var/log/apache2 \
    && chmod -R 755 /var/www/html

# Copier les configurations PHP personnalisées
COPY --chown=www-data:www-data config/php/xdebug.ini /usr/local/etc/php/conf.d/xdebug.ini
COPY --chown=www-data:www-data config/php/opcache.ini /usr/local/etc/php/conf.d/opcache.ini
COPY --chown=www-data:www-data config/php/uploads.ini /usr/local/etc/php/conf.d/uploads.ini

# Configuration du sendmail pour MailHog
RUN echo 'sendmail_path = "/usr/sbin/sendmail -t -i -S mailhog:1025"' > /usr/local/etc/php/conf.d/sendmail.ini

# Script de healthcheck
COPY scripts/healthcheck.sh /usr/local/bin/healthcheck
RUN chmod +x /usr/local/bin/healthcheck

HEALTHCHECK --interval=30s --timeout=10s --start-period=60s --retries=3 \
    CMD /usr/local/bin/healthcheck

WORKDIR /var/www/html

# Le conteneur démarre en root pour Apache, mais Apache tourne en www-data
# Cela permet à Apache de démarrer correctement tout en créant des fichiers
# avec les bonnes permissions (www-data = UID 1000)
