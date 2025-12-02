#!/bin/bash
set -e

# Attendre que la base de données soit prête
echo "En attente de la base de données..."
while ! mysqladmin ping -h"$WORDPRESS_DB_HOST" --silent; do
    sleep 1
done
echo "Base de données prête !"

# Fixer les permissions au démarrage
if [ -d "/var/www/html/wp-content" ]; then
    chown -R www-data:www-data /var/www/html/wp-content
    chmod -R 755 /var/www/html/wp-content
fi

# Exécuter la commande originale
exec docker-entrypoint.sh "$@"
