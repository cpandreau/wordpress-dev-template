#!/bin/bash

# =============================================================================
# Wrapper WP-CLI - Facilite l'utilisation de WP-CLI
# =============================================================================

# Charger les fonctions de logging
source scripts/functions.sh

# Activer la gestion d'erreurs
setup_error_handling

# Logger le démarrage
log_script_start

# Vérifier que les conteneurs sont démarrés
log_verbose "Vérification des conteneurs WordPress..."
if ! docker compose ps 2>/dev/null | grep -q "wordpress"; then
    log_error "Les conteneurs ne sont pas démarrés"
    log_info "Démarrez-les avec: ./start.sh"
    log_fatal "Conteneur WordPress non disponible"
fi

# Si aucun argument, afficher l'aide
if [ $# -eq 0 ]; then
    log_title "WP-CLI Wrapper"
    log_info "Usage: $0 <commande_wp_cli>"
    log_separator
    log_info "Exemples:"
    echo "  $0 plugin list              # Liste des plugins"
    echo "  $0 theme list               # Liste des thèmes"
    echo "  $0 user list                # Liste des utilisateurs"
    echo "  $0 db export                # Exporter la BDD"
    echo "  $0 cache flush              # Vider le cache"
    echo "  $0 core version             # Version WordPress"
    echo "  $0 scaffold plugin mon-plugin  # Créer un plugin"
    log_separator
    log_info "Documentation complète: https://developer.wordpress.org/cli/commands/"
    exit 0
fi

# Exécuter la commande WP-CLI
log_verbose "Exécution de la commande: wp $*"
if docker compose exec wordpress wp "$@" --allow-root; then
    log_verbose "Commande WP-CLI exécutée avec succès"
else
    log_error "Échec de la commande WP-CLI"
    exit 1
fi
