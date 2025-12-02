#!/bin/bash

# =============================================================================
# Script de redémarrage pour l'environnement WordPress
# =============================================================================

# Charger les fonctions de logging
source scripts/functions.sh

# Activer la gestion d'erreurs
setup_error_handling

# Logger le démarrage
log_script_start

# Options
CLEAN_VOLUMES=false
REBUILD_IMAGES=false
START_PROFILE="default"

# Parser les arguments
while [[ $# -gt 0 ]]; do
    case $1 in
        -h|--help)
            log_title "Redémarrage de l'environnement WordPress"
            echo ""
            echo "Usage: $0 [OPTIONS] [PROFILE]"
            echo ""
            echo "Options:"
            echo "  --clean         Supprimer les volumes (⚠️  Base de données perdue !)"
            echo "  --rebuild       Reconstruire les images Docker"
            echo "  --fresh         Nettoyage complet (volumes + rebuild)"
            echo "  -h, --help      Afficher cette aide"
            echo ""
            echo "Profils:"
            echo "  default         WordPress + MySQL + phpMyAdmin (défaut)"
            echo "  full            Tous les services (+ Redis + MailHog)"
            echo "  redis           Ajoute Redis"
            echo "  mailhog         Ajoute MailHog"
            echo ""
            echo "Exemples:"
            echo "  $0                    # Redémarrage simple"
            echo "  $0 --clean            # Redémarrer avec suppression des volumes"
            echo "  $0 --rebuild          # Redémarrer avec rebuild des images"
            echo "  $0 --fresh            # Redémarrage complet (clean + rebuild)"
            echo "  $0 full               # Redémarrer avec tous les services"
            echo "  $0 --rebuild full     # Rebuild + démarrer avec tous les services"
            echo ""
            exit 0
            ;;
        --clean)
            CLEAN_VOLUMES=true
            shift
            ;;
        --rebuild)
            REBUILD_IMAGES=true
            shift
            ;;
        --fresh)
            CLEAN_VOLUMES=true
            REBUILD_IMAGES=true
            shift
            ;;
        default|full|redis|mailhog)
            START_PROFILE="$1"
            shift
            ;;
        *)
            log_warning "Option inconnue: $1"
            shift
            ;;
    esac
done

log_title "Redémarrage de l'environnement WordPress"

if [ "$CLEAN_VOLUMES" = true ]; then
    log_warning "⚠️  Mode nettoyage activé : les volumes seront supprimés !"
fi

if [ "$REBUILD_IMAGES" = true ]; then
    log_info "Mode rebuild activé : les images seront reconstruites"
fi

log_separator

# Étape 1: Arrêter
log_info "Étape 1/3 : Arrêt de l'environnement"
if [ "$CLEAN_VOLUMES" = true ]; then
    log_warning "Suppression des volumes..."
    if ! confirm "⚠️  La base de données sera perdue ! Continuer ?"; then
        log_fatal "Redémarrage annulé par l'utilisateur"
    fi
    ./stop.sh --clean
else
    ./stop.sh
fi

log_separator

# Étape 2: Rebuild (optionnel)
if [ "$REBUILD_IMAGES" = true ]; then
    log_info "Étape 2/3 : Reconstruction des images Docker"
    log_warning "Cela peut prendre plusieurs minutes..."

    if run_command "docker compose build --no-cache"; then
        log_success "Images reconstruites"
    else
        log_fatal "Échec de la reconstruction des images"
    fi

    log_separator
    log_info "Étape 3/3 : Démarrage de l'environnement"
else
    log_info "Étape 2/3 : Démarrage de l'environnement"
fi

# Étape 3: Démarrer
./start.sh "$START_PROFILE"

log_separator
log_success "Redémarrage terminé !"

if [ "$CLEAN_VOLUMES" = true ]; then
    log_warning "Note: Base de données réinitialisée - WordPress est vierge"
    log_info "Accédez à http://localhost:8080 pour configurer WordPress"
fi
