#!/bin/bash

# =============================================================================
# Script de setup pour développeurs
# Facilite le clonage de repos de thèmes/plugins dans l'environnement
# =============================================================================

# Charger les fonctions de logging
source scripts/functions.sh

# Activer la gestion d'erreurs
setup_error_handling

# Logger le démarrage
log_script_start

# =============================================================================
# Fonctions
# =============================================================================

show_help() {
    cat << EOF
${BLUE}═══════════════════════════════════════════════════════════════════════${NC}
${BLUE}         Setup environnement de développement WordPress              ${NC}
${BLUE}═══════════════════════════════════════════════════════════════════════${NC}

${GREEN}Usage:${NC}
  $0 <type> <repo-url> [nom-dossier]

${GREEN}Arguments:${NC}
  type          : 'theme' ou 'plugin'
  repo-url      : URL du repo Git (HTTPS ou SSH)
  nom-dossier   : Nom du dossier (optionnel, auto-détecté depuis l'URL)

${GREEN}Exemples:${NC}
  # Cloner un thème
  $0 theme https://github.com/user/mon-theme.git

  # Cloner un plugin avec nom personnalisé
  $0 plugin git@github.com:user/mon-plugin.git mon-super-plugin

  # Cloner depuis GitLab
  $0 theme https://gitlab.com/user/theme-custom.git

${GREEN}Workflow typique:${NC}
  1. Cloner cet environnement Docker
     ${BLUE}git clone <repo-environnement>${NC}

  2. Cloner votre thème/plugin dans l'environnement
     ${BLUE}./setup-dev.sh theme <votre-repo>${NC}

  3. Démarrer l'environnement
     ${BLUE}./start.sh${NC}

  4. Développer dans themes/ ou plugins/
     ${BLUE}cd themes/mon-theme${NC}
     ${BLUE}# Vos modifications...${NC}
     ${BLUE}git add .${NC}
     ${BLUE}git commit -m "Mes modifs"${NC}
     ${BLUE}git push${NC}

${YELLOW}Note:${NC} Les dossiers themes/ et plugins/ sont ignorés par Git.
      Vous travaillez sur des repos complètement séparés !

EOF
}

clone_project() {
    local TYPE=$1
    local REPO_URL=$2
    local FOLDER_NAME=$3

    # Valider le type
    if [[ "$TYPE" != "theme" && "$TYPE" != "plugin" ]]; then
        log_fatal "Type invalide. Utilisez 'theme' ou 'plugin'."
    fi

    # Déterminer le dossier de destination
    if [ "$TYPE" = "theme" ]; then
        DEST_DIR="themes"
    else
        DEST_DIR="plugins"
    fi

    # Auto-détecter le nom du dossier depuis l'URL si non fourni
    if [ -z "$FOLDER_NAME" ]; then
        FOLDER_NAME=$(basename "$REPO_URL" .git)
    fi

    TARGET_PATH="$DEST_DIR/$FOLDER_NAME"

    log_info "Configuration :"
    echo "  Type          : $TYPE"
    echo "  Repo          : $REPO_URL"
    echo "  Dossier       : $FOLDER_NAME"
    echo "  Chemin        : $TARGET_PATH"
    echo ""

    # Vérifier si le dossier existe déjà
    if [ -d "$TARGET_PATH" ]; then
        log_warning "Le dossier $TARGET_PATH existe déjà."
        if confirm "Voulez-vous le supprimer et cloner à nouveau ?"; then
            rm -rf "$TARGET_PATH"
            log_info "Dossier supprimé"
        else
            log_fatal "Opération annulée par l'utilisateur"
        fi
    fi

    # Créer le dossier parent si nécessaire
    mkdir -p "$DEST_DIR"

    # Cloner le repo
    log_info "Clonage de $REPO_URL..."
    if run_command "git clone '$REPO_URL' '$TARGET_PATH'"; then
        log_success "Repo cloné avec succès dans $TARGET_PATH"
    else
        log_fatal "Échec du clonage du repository"
    fi

    # Vérifier si c'est un repo Git valide
    if [ -d "$TARGET_PATH/.git" ]; then
        log_success "Repo Git valide détecté"

        # Afficher la branche actuelle
        cd "$TARGET_PATH"
        CURRENT_BRANCH=$(git branch --show-current)
        log_info "Branche actuelle : $CURRENT_BRANCH"
        cd - > /dev/null
    else
        log_warning "Pas de dossier .git trouvé"
    fi

    echo ""
    log_success "Setup terminé !"
    echo ""
    echo "${BLUE}Prochaines étapes :${NC}"
    echo "  1. Allez dans le dossier : ${GREEN}cd $TARGET_PATH${NC}"
    echo "  2. Créez une branche : ${GREEN}git checkout -b feature/ma-fonctionnalite${NC}"
    echo "  3. Développez votre $TYPE"
    echo "  4. Commitez : ${GREEN}git add . && git commit -m 'Mon commit'${NC}"
    echo "  5. Pushez : ${GREEN}git push origin feature/ma-fonctionnalite${NC}"
    echo ""
    echo "${BLUE}Démarrer WordPress :${NC}"
    echo "  ${GREEN}./start.sh${NC}"
    echo "  Puis allez sur : http://localhost:8080"
    echo ""
}

list_projects() {
    echo ""
    log_info "Projets actuellement installés :"
    echo ""

    echo "${BLUE}Thèmes :${NC}"
    if [ -d "themes" ] && [ "$(ls -A themes 2>/dev/null)" ]; then
        for dir in themes/*/; do
            if [ -d "$dir" ]; then
                name=$(basename "$dir")
                if [ "$name" != ".gitkeep" ] && [ -d "$dir/.git" ]; then
                    cd "$dir"
                    branch=$(git branch --show-current 2>/dev/null || echo "N/A")
                    remote=$(git remote get-url origin 2>/dev/null || echo "N/A")
                    echo "  ✓ $name (branche: $branch)"
                    echo "    └─ $remote"
                    cd - > /dev/null
                fi
            fi
        done
    else
        echo "  (aucun thème installé)"
    fi

    echo ""
    echo "${BLUE}Plugins :${NC}"
    if [ -d "plugins" ] && [ "$(ls -A plugins 2>/dev/null)" ]; then
        for dir in plugins/*/; do
            if [ -d "$dir" ]; then
                name=$(basename "$dir")
                if [ "$name" != ".gitkeep" ] && [ -d "$dir/.git" ]; then
                    cd "$dir"
                    branch=$(git branch --show-current 2>/dev/null || echo "N/A")
                    remote=$(git remote get-url origin 2>/dev/null || echo "N/A")
                    echo "  ✓ $name (branche: $branch)"
                    echo "    └─ $remote"
                    cd - > /dev/null
                fi
            fi
        done
    else
        echo "  (aucun plugin installé)"
    fi
    echo ""
}

init_new_project() {
    local TYPE=$1
    local NAME=$2

    if [[ "$TYPE" != "theme" && "$TYPE" != "plugin" ]]; then
        log_fatal "Type invalide. Utilisez 'theme' ou 'plugin'."
    fi

    if [ -z "$NAME" ]; then
        log_fatal "Nom du projet requis"
    fi

    # Déterminer le dossier
    if [ "$TYPE" = "theme" ]; then
        DEST_DIR="themes"
    else
        DEST_DIR="plugins"
    fi

    TARGET_PATH="$DEST_DIR/$NAME"

    # Créer le dossier
    mkdir -p "$TARGET_PATH"
    cd "$TARGET_PATH"

    # Initialiser Git
    git init
    log_success "Repo Git initialisé dans $TARGET_PATH"

    # Créer des fichiers de base
    if [ "$TYPE" = "theme" ]; then
        cat > style.css << EOF
/*
Theme Name: $NAME
Theme URI: https://example.com
Author: Votre Nom
Author URI: https://example.com
Description: Description de $NAME
Version: 1.0.0
License: GNU General Public License v2 or later
License URI: http://www.gnu.org/licenses/gpl-2.0.html
Text Domain: $NAME
*/
EOF
        touch index.php functions.php
        log_success "Fichiers de base du thème créés"
    else
        cat > "$NAME.php" << EOF
<?php
/**
 * Plugin Name: $NAME
 * Plugin URI: https://example.com
 * Description: Description de $NAME
 * Version: 1.0.0
 * Author: Votre Nom
 * Author URI: https://example.com
 * License: GPL-2.0+
 * License URI: http://www.gnu.org/licenses/gpl-2.0.txt
 * Text Domain: $NAME
 */

// Si ce fichier est appelé directement, abort.
if (!defined('WPINC')) {
    die;
}

// Code de votre plugin ici...
EOF
        log_success "Fichier principal du plugin créé"
    fi

    # Créer .gitignore
    cat > .gitignore << EOF
# Logs
*.log

# OS
.DS_Store
Thumbs.db

# IDE
.idea/
.vscode/
*.swp

# Dependencies
node_modules/
vendor/

# Build
dist/
build/
EOF

    # Premier commit
    git add .
    git commit -m "Initial commit: $NAME"

    cd - > /dev/null

    log_success "Projet $NAME créé avec succès !"
    echo ""
    echo "${BLUE}Prochaines étapes :${NC}"
    echo "  1. Créez un repo sur GitHub/GitLab"
    echo "  2. Ajoutez le remote : ${GREEN}cd $TARGET_PATH && git remote add origin <url>${NC}"
    echo "  3. Push : ${GREEN}git push -u origin main${NC}"
    echo ""
}

# =============================================================================
# Main
# =============================================================================

case "${1:-}" in
    -h|--help|help)
        show_help
        ;;
    list|ls)
        list_projects
        ;;
    init|new)
        if [ -z "$2" ] || [ -z "$3" ]; then
            log_error "Usage: $0 init <theme|plugin> <nom>"
            log_fatal "Arguments manquants"
        fi
        init_new_project "$2" "$3"
        ;;
    theme|plugin)
        if [ -z "$2" ]; then
            log_error "Usage: $0 $1 <repo-url> [nom-dossier]"
            log_fatal "URL du repository requise"
        fi
        clone_project "$1" "$2" "$3"
        ;;
    "")
        show_help
        ;;
    *)
        log_error "Commande inconnue: $1"
        log_separator
        show_help
        log_fatal "Commande invalide"
        ;;
esac