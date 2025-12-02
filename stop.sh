#!/bin/bash

# =============================================================================
# Script d'arrêt pour l'environnement WordPress
# =============================================================================

# Charger les fonctions de logging
source scripts/functions.sh

# Activer la gestion d'erreurs
setup_error_handling

# Logger le démarrage
log_script_start

# Options
REMOVE_VOLUMES=false
REMOVE_ORPHANS=false

# Parser les arguments
while [[ $# -gt 0 ]]; do
    case $1 in
        -v|--volumes)
            REMOVE_VOLUMES=true
            shift
            ;;
        --clean)
            REMOVE_VOLUMES=true
            REMOVE_ORPHANS=true
            shift
            ;;
        -h|--help)
            echo "Usage: $0 [OPTIONS]"
            echo ""
            echo "Options:"
            echo "  -v, --volumes    Supprimer aussi les volumes (base de données)"
            echo "  --clean          Tout supprimer (volumes + conteneurs orphelins)"
            echo "  -h, --help       Affiche cette aide"
            echo ""
            echo "Exemples:"
            echo "  $0              # Arrête les conteneurs"
            echo "  $0 -v           # Arrête et supprime les volumes"
            echo "  $0 --clean      # Nettoyage complet"
            exit 0
            ;;
        *)
            log_warning "Option inconnue: $1"
            shift
            ;;
    esac
done

log_title "Arrêt de l'environnement WordPress"

# Construire la commande
CMD="docker compose down"

if [ "$REMOVE_VOLUMES" = true ]; then
    CMD="$CMD -v"
    log_warning "Les volumes seront supprimés (base de données perdue !)"
fi

if [ "$REMOVE_ORPHANS" = true ]; then
    CMD="$CMD --remove-orphans"
    log_verbose "Suppression des conteneurs orphelins activée"
fi

log_separator

# Exécuter
log_info "Arrêt des conteneurs..."
if run_command "$CMD"; then
    log_success "Environnement arrêté"
else
    log_fatal "Échec de l'arrêt de l'environnement"
fi

if [ "$REMOVE_VOLUMES" = true ]; then
    log_warning "Base de données supprimée"
    log_info "Pour restaurer: ./restore.sh <backup_file>"
fi

log_separator
