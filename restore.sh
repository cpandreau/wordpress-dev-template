#!/bin/bash

# =============================================================================
# Script de restauration pour WordPress
# =============================================================================

# Charger les fonctions de logging
source scripts/functions.sh

# Activer la gestion d'erreurs
setup_error_handling

# Logger le démarrage
log_script_start

log_title "Restauration de WordPress"

# Vérifier l'argument
if [ -z "$1" ]; then
    log_error "Usage: $0 <backup_file.tar.gz>"
    log_info "Exemples: $0 backups/wordpress_backup_20250102_120000.tar.gz"
    log_separator
    log_info "Sauvegardes disponibles:"
    find backups -name "wordpress_backup_*.tar.gz" 2>/dev/null | sort -r | head -5 | while read f; do
        echo "  - $f"
    done
    log_fatal "Fichier de sauvegarde requis"
fi

BACKUP_FILE="$1"

check_file "$BACKUP_FILE" "Fichier de sauvegarde"

# Charger les variables
if [ -f .env ]; then
    set -a
    source .env
    set +a
fi

MYSQL_USER=${MYSQL_USER:-wordpress}
MYSQL_PASSWORD=${MYSQL_PASSWORD:-wordpress}
MYSQL_DATABASE=${MYSQL_DATABASE:-wordpress}

log_verbose "Configuration: $MYSQL_USER @ $MYSQL_DATABASE"
log_separator

log_warning "Cette opération va écraser les données actuelles !"
if ! confirm "Voulez-vous vraiment continuer ?"; then
    log_fatal "Restauration annulée par l'utilisateur"
fi

log_separator
log_info "Restauration depuis: $BACKUP_FILE"

# Créer un dossier temporaire
TEMP_DIR=$(mktemp -d)
trap "rm -rf $TEMP_DIR" EXIT

# Extraire l'archive
log_info "Extraction de l'archive..."
if run_command "tar -xzf '$BACKUP_FILE' -C '$TEMP_DIR'"; then
    log_success "Archive extraite"
else
    log_fatal "Échec de l'extraction de l'archive"
fi

log_separator

# Identifier les fichiers
log_verbose "Identification des fichiers dans l'archive..."
DB_FILE=$(find "$TEMP_DIR" -name "*_database.sql" | head -1)
FILES_ARCHIVE=$(find "$TEMP_DIR" -name "*_files.tar.gz" | head -1)
ENV_FILE=$(find "$TEMP_DIR" -name "*_env" | head -1)

# Restaurer la base de données
if [ -f "$DB_FILE" ]; then
    log_info "Restauration de la base de données..."
    if docker compose exec -T db mysql \
        -u"$MYSQL_USER" \
        -p"$MYSQL_PASSWORD" \
        "$MYSQL_DATABASE" \
        < "$DB_FILE" 2>&1; then
        log_success "Base de données restaurée"
    else
        log_fatal "Échec de la restauration de la base de données"
    fi
else
    log_warning "Fichier de base de données non trouvé dans l'archive"
fi

# Restaurer les fichiers
if [ -f "$FILES_ARCHIVE" ]; then
    log_info "Restauration des fichiers..."
    if run_command "tar -xzf '$FILES_ARCHIVE' -C ."; then
        log_success "Fichiers restaurés"
    else
        log_warning "Échec de la restauration de certains fichiers"
    fi
else
    log_warning "Archive de fichiers non trouvée"
fi

# Restaurer le .env (optionnel)
if [ -f "$ENV_FILE" ]; then
    log_info "Fichier .env trouvé dans la sauvegarde"
    if confirm "Voulez-vous restaurer le fichier .env ?"; then
        cp "$ENV_FILE" .env
        log_success "Fichier .env restauré"
    else
        log_verbose "Fichier .env non restauré"
    fi
fi

log_separator

# Fixer les permissions
log_info "Application des permissions..."
if sudo chown -R $(id -u):$(id -g) wordpress/ themes/ plugins/ uploads/ 2>/dev/null; then
    log_success "Permissions appliquées"
else
    log_verbose "Impossible d'appliquer les permissions (sudo non disponible ou non nécessaire)"
fi

# Redémarrer les services
log_info "Redémarrage des services..."
if run_command "docker compose restart wordpress"; then
    log_success "Services redémarrés"
else
    log_warning "Échec du redémarrage des services"
fi

log_separator
log_success "Restauration terminée avec succès !"
log_info "Vérifiez que tout fonctionne: http://localhost:${WORDPRESS_PORT:-8080}"
log_separator
