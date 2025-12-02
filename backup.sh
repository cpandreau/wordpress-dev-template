#!/bin/bash

# =============================================================================
# Script de sauvegarde pour WordPress
# =============================================================================

# Charger les fonctions de logging
source scripts/functions.sh

# Activer la gestion d'erreurs
setup_error_handling

# Logger le démarrage
log_script_start

# Charger les variables
if [ -f .env ]; then
    source .env
fi

# Variables
BACKUP_DIR=${BACKUP_DIR:-./backups}
TIMESTAMP=$(date +%Y%m%d_%H%M%S)
BACKUP_NAME="wordpress_backup_${TIMESTAMP}"
MYSQL_USER=${MYSQL_USER:-wordpress}
MYSQL_PASSWORD=${MYSQL_PASSWORD:-wordpress}
MYSQL_DATABASE=${MYSQL_DATABASE:-wordpress}
RETENTION=${BACKUP_RETENTION:-7}

log_title "Création de la sauvegarde WordPress"

log_verbose "Backup: $BACKUP_NAME"
log_verbose "Rétention: $RETENTION jours"

# Créer le dossier de backup
log_info "Préparation du dossier de sauvegarde..."
if run_command "mkdir -p '$BACKUP_DIR'"; then
    log_success "Dossier prêt: $BACKUP_DIR"
else
    log_fatal "Impossible de créer le dossier de sauvegarde"
fi

log_separator

# 1. Sauvegarde de la base de données
log_info "Sauvegarde de la base de données..."
if docker compose exec -T db mysqldump \
    -u"$MYSQL_USER" \
    -p"$MYSQL_PASSWORD" \
    "$MYSQL_DATABASE" \
    > "$BACKUP_DIR/${BACKUP_NAME}_database.sql" 2>&1; then
    log_success "Base de données sauvegardée"
else
    log_fatal "Échec de la sauvegarde de la base de données"
fi

# 2. Sauvegarde des fichiers WordPress
log_info "Sauvegarde des fichiers WordPress..."
if tar -czf "$BACKUP_DIR/${BACKUP_NAME}_files.tar.gz" \
    wordpress/ \
    themes/ \
    plugins/ \
    uploads/ \
    2>/dev/null; then
    log_success "Fichiers sauvegardés"
else
    log_warning "Certains fichiers n'ont pas pu être sauvegardés"
fi

# 3. Sauvegarde du fichier .env
if [ -f .env ]; then
    if cp .env "$BACKUP_DIR/${BACKUP_NAME}_env"; then
        log_success "Fichier .env sauvegardé"
    else
        log_warning "Échec de la sauvegarde du fichier .env"
    fi
else
    log_verbose "Pas de fichier .env à sauvegarder"
fi

# 4. Créer un fichier manifest
cat > "$BACKUP_DIR/${BACKUP_NAME}_manifest.txt" << EOF
Backup créé le: $(date)
Base de données: ${BACKUP_NAME}_database.sql
Fichiers: ${BACKUP_NAME}_files.tar.gz
Config: ${BACKUP_NAME}_env
EOF

# 5. Créer une archive complète
log_info "Création de l'archive complète..."
if cd "$BACKUP_DIR" && \
   tar -czf "${BACKUP_NAME}.tar.gz" \
       "${BACKUP_NAME}_database.sql" \
       "${BACKUP_NAME}_files.tar.gz" \
       "${BACKUP_NAME}_env" \
       "${BACKUP_NAME}_manifest.txt" && \
   cd - > /dev/null; then
    log_success "Archive créée"
else
    log_fatal "Échec de la création de l'archive"
fi

# Supprimer les fichiers temporaires
log_verbose "Nettoyage des fichiers temporaires..."
rm -f \
    "$BACKUP_DIR/${BACKUP_NAME}_database.sql" \
    "$BACKUP_DIR/${BACKUP_NAME}_files.tar.gz" \
    "$BACKUP_DIR/${BACKUP_NAME}_env" \
    "$BACKUP_DIR/${BACKUP_NAME}_manifest.txt"

BACKUP_SIZE=$(du -h "$BACKUP_DIR/${BACKUP_NAME}.tar.gz" | cut -f1)
log_success "Archive finale: ${BACKUP_NAME}.tar.gz ($BACKUP_SIZE)"

log_separator

# 6. Nettoyage des anciennes sauvegardes
log_info "Nettoyage des anciennes sauvegardes (> $RETENTION jours)..."
OLD_FILES=$(find "$BACKUP_DIR" -name "wordpress_backup_*.tar.gz" -mtime +$RETENTION)
OLD_COUNT=$(echo "$OLD_FILES" | grep -c . 2>/dev/null || echo 0)

if [ "$OLD_COUNT" -gt 0 ]; then
    find "$BACKUP_DIR" -name "wordpress_backup_*.tar.gz" -mtime +$RETENTION -delete
    log_success "$OLD_COUNT anciennes sauvegardes supprimées"
else
    log_verbose "Aucune ancienne sauvegarde à supprimer"
fi

log_separator
log_success "Sauvegarde terminée avec succès !"

log_info "Emplacement: $BACKUP_DIR/${BACKUP_NAME}.tar.gz"
log_info "Taille: $BACKUP_SIZE"
log_info "Pour restaurer: ./restore.sh $BACKUP_DIR/${BACKUP_NAME}.tar.gz"

log_separator
