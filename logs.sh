#!/bin/bash

# =============================================================================
# Script pour afficher les logs des conteneurs Docker
# =============================================================================

# Charger les fonctions de logging
source scripts/functions.sh

# Activer la gestion d'erreurs
setup_error_handling

# Logger le démarrage
log_script_start

SERVICE=${1:-}
FOLLOW=${2:--f}

if [ -z "$SERVICE" ]; then
    log_title "Logs des services Docker"
    log_info "Services disponibles:"
    docker compose ps --services 2>/dev/null | while read s; do
        echo "  - $s"
    done
    log_separator
    log_info "Usage: $0 [service] [-f|--no-follow]"
    log_info "Exemples:"
    echo "  $0                  # Tous les logs (follow)"
    echo "  $0 wordpress        # Logs WordPress uniquement"
    echo "  $0 db               # Logs MySQL"
    echo "  $0 wordpress -n     # Sans follow"
    log_separator
    exit 0
fi

log_info "Affichage des logs du service: $SERVICE"

if [ "$FOLLOW" = "-n" ] || [ "$FOLLOW" = "--no-follow" ]; then
    log_verbose "Mode: sans follow"
    if run_command "docker compose logs '$SERVICE'"; then
        log_verbose "Logs affichés"
    else
        log_fatal "Échec de l'affichage des logs"
    fi
else
    log_verbose "Mode: follow (Ctrl+C pour arrêter)"
    docker compose logs -f "$SERVICE"
fi
