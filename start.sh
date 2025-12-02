#!/bin/bash

# =============================================================================
# Script de démarrage amélioré pour l'environnement WordPress
# Compatible: Linux, macOS, Windows (Git Bash/WSL)
# =============================================================================

# Charger les fonctions de logging
source scripts/functions.sh

# Activer la gestion d'erreurs
setup_error_handling

# Logger le démarrage
log_script_start

# Variables
VERBOSE=${VERBOSE:-false}
PROFILE=${1:-default}

# Détection de l'OS
detect_os() {
    case "$(uname -s)" in
        Linux*)     OS=Linux;;
        Darwin*)    OS=Mac;;
        CYGWIN*|MINGW*|MSYS*)    OS=Windows;;
        *)          OS=Unknown;;
    esac
}

detect_os

# =============================================================================
# Vérifications préliminaires
# =============================================================================

check_docker() {
    log_info "Vérification de Docker..."

    check_command "docker" "Docker"

    if ! docker info > /dev/null 2>&1; then
        log_fatal "Docker n'est pas démarré. Veuillez démarrer Docker et réessayer."
    fi

    DOCKER_VERSION=$(docker --version | grep -oE '[0-9]+\.[0-9]+\.[0-9]+' | head -1)
    log_verbose "Docker version: $DOCKER_VERSION"
    log_verbose "Système d'exploitation: $OS"
    log_success "Docker est opérationnel"
}

check_docker_compose() {
    log_info "Vérification de Docker Compose..."

    if ! docker compose version &> /dev/null; then
        log_fatal "Docker Compose n'est pas disponible"
    fi

    COMPOSE_VERSION=$(docker compose version --short)
    log_verbose "Docker Compose version: $COMPOSE_VERSION"
    log_success "Docker Compose est opérationnel"
}

check_ports() {
    log_info "Vérification des ports..."

    # Charger les variables du .env si disponible
    if [ -f .env ]; then
        set -a
        source .env
        set +a
    fi

    WORDPRESS_PORT=${WORDPRESS_PORT:-8080}
    PHPMYADMIN_PORT=${PHPMYADMIN_PORT:-8081}
    MYSQL_PORT=${MYSQL_PORT:-3306}

    PORTS_IN_USE=()

    # Vérification des ports selon l'OS
    for port in $WORDPRESS_PORT $PHPMYADMIN_PORT $MYSQL_PORT; do
        if [ "$OS" = "Windows" ]; then
            if netstat -an 2>/dev/null | grep -q ":$port "; then
                PORTS_IN_USE+=($port)
            fi
        else
            if command -v lsof &> /dev/null; then
                if lsof -Pi :$port -sTCP:LISTEN -t >/dev/null 2>&1; then
                    PORTS_IN_USE+=($port)
                fi
            elif command -v netstat &> /dev/null; then
                if netstat -tuln 2>/dev/null | grep -q ":$port "; then
                    PORTS_IN_USE+=($port)
                fi
            fi
        fi
    done

    if [ ${#PORTS_IN_USE[@]} -gt 0 ]; then
        log_warning "Les ports suivants sont déjà utilisés: ${PORTS_IN_USE[*]}"
        if ! confirm "Voulez-vous continuer quand même ?"; then
            log_fatal "Démarrage annulé par l'utilisateur"
        fi
    else
        log_success "Tous les ports sont disponibles"
    fi
}

check_disk_space() {
    log_info "Vérification de l'espace disque..."

    # Compatible tous OS
    if command -v df &> /dev/null; then
        AVAILABLE_SPACE=$(df . 2>/dev/null | tail -1 | awk '{print $4}')
        REQUIRED_SPACE=2097152  # 2GB en KB

        if [ -n "$AVAILABLE_SPACE" ] && [ "$AVAILABLE_SPACE" -lt "$REQUIRED_SPACE" ]; then
            log_warning "Espace disque faible: $(($AVAILABLE_SPACE / 1024))MB disponibles"
        else
            log_verbose "Espace disponible: $(($AVAILABLE_SPACE / 1024))MB"
            log_success "Espace disque suffisant"
        fi
    else
        log_verbose "Impossible de vérifier l'espace disque"
    fi
}

check_env_file() {
    log_info "Vérification du fichier .env..."

    if [ ! -f .env ]; then
        log_warning "Fichier .env non trouvé"
        log_info "Création du fichier .env à partir de .env.example..."

        if [ -f .env.example ]; then
            cp .env.example .env

            # Ajuster les UID/GID pour Linux uniquement
            if [ "$OS" = "Linux" ]; then
                USER_ID=$(id -u)
                GROUP_ID=$(id -g)
                # Remplacer les valeurs dans .env
                if command -v sed &> /dev/null; then
                    sed -i "s/USER_ID=1000/USER_ID=$USER_ID/" .env
                    sed -i "s/GROUP_ID=1000/GROUP_ID=$GROUP_ID/" .env
                fi
            fi

            log_success "Fichier .env créé. Vous pouvez le personnaliser."
        else
            log_warning "Fichier .env.example non trouvé"
        fi
    else
        log_success "Fichier .env trouvé"
    fi
}

create_directories() {
    log_info "Création des répertoires nécessaires..."

    mkdir -p themes plugins wordpress uploads backups logs/wordpress logs/mysql config/php config/mysql scripts

    log_success "Répertoires créés"
}

# =============================================================================
# Gestion de l'environnement
# =============================================================================

stop_existing_containers() {
    log_info "Arrêt des conteneurs existants (si présents)..."

    if docker compose ps -q 2>/dev/null | grep -q .; then
        docker compose down 2>/dev/null || true
        log_success "Conteneurs arrêtés"
    else
        log_verbose "Aucun conteneur en cours d'exécution"
    fi
}

build_images() {
    log_info "Construction des images Docker..."

    if run_command "docker compose build --no-cache"; then
        log_success "Images construites"
    else
        log_fatal "Échec de la construction des images"
    fi
}

start_services() {
    log_info "Démarrage des services..."

    # Profils disponibles:
    # - default: WordPress + MySQL + phpMyAdmin
    # - full: Tout (+ Redis + MailHog)
    # - redis: Ajoute Redis
    # - mailhog: Ajoute MailHog

    local cmd
    case $PROFILE in
        full)
            log_verbose "Profil: Full (tous les services)"
            cmd="docker compose --profile full up -d"
            ;;
        redis)
            log_verbose "Profil: Redis"
            cmd="docker compose --profile redis up -d"
            ;;
        mailhog)
            log_verbose "Profil: MailHog"
            cmd="docker compose --profile mailhog up -d"
            ;;
        *)
            log_verbose "Profil: Default"
            cmd="docker compose up -d"
            ;;
    esac

    if run_command "$cmd"; then
        log_success "Services démarrés"
    else
        log_fatal "Échec du démarrage des services"
    fi
}

wait_for_services() {
    log_info "Attente du démarrage complet des services..."

    # Charger les variables
    if [ -f .env ]; then
        set -a
        source .env
        set +a
    fi

    # Attendre que WordPress réponde
    MAX_ATTEMPTS=30
    ATTEMPT=0

    while [ $ATTEMPT -lt $MAX_ATTEMPTS ]; do
        if curl -f http://localhost:${WORDPRESS_PORT:-8080} > /dev/null 2>&1; then
            log_success "WordPress est prêt !"
            return 0
        fi

        ATTEMPT=$((ATTEMPT + 1))
        printf "."
        sleep 2
    done

    echo ""
    log_warning "WordPress met plus de temps que prévu à démarrer"
    log_info "Vérifiez les logs avec: docker compose logs -f wordpress"
}

show_status() {
    log_separator
    log_title "🚀 Environnement démarré avec succès !"

    # Charger les variables
    if [ -f .env ]; then
        set -a
        source .env
        set +a
    fi

    WORDPRESS_PORT=${WORDPRESS_PORT:-8080}
    PHPMYADMIN_PORT=${PHPMYADMIN_PORT:-8081}
    MYSQL_PORT=${MYSQL_PORT:-3306}
    MAILHOG_PORT=${MAILHOG_PORT:-8025}
    REDIS_COMMANDER_PORT=${REDIS_COMMANDER_PORT:-8082}
    PHP_VERSION=${PHP_VERSION:-8.3}

    echo -e "${BLUE}🖥  Système:${NC} $OS"
    echo -e "${BLUE}🐘 PHP:${NC} $PHP_VERSION"
    echo ""
    echo -e "${BLUE}📍 Accès aux services :${NC}"
    echo "   WordPress        : http://localhost:$WORDPRESS_PORT"
    echo "   phpMyAdmin       : http://localhost:$PHPMYADMIN_PORT"

    if docker compose ps 2>/dev/null | grep -q mailhog; then
        echo "   MailHog          : http://localhost:$MAILHOG_PORT"
    fi

    if docker compose ps 2>/dev/null | grep -q redis-commander; then
        echo "   Redis Commander  : http://localhost:$REDIS_COMMANDER_PORT"
    fi

    echo ""
    echo -e "${BLUE}🔑 Identifiants :${NC}"
    echo "   Base de données  : ${MYSQL_USER:-wordpress} / ${MYSQL_PASSWORD:-wordpress}"
    echo "   MySQL Root       : root / ${MYSQL_ROOT_PASSWORD:-rootpassword}"
    echo ""
    echo -e "${BLUE}📂 Dossiers de développement :${NC}"
    echo "   Thèmes           : ./themes/"
    echo "   Plugins          : ./plugins/"
    echo "   Uploads          : ./uploads/"
    echo "   Logs             : ./logs/"
    echo ""
    echo -e "${BLUE}💡 Commandes utiles :${NC}"
    echo "   Logs             : ./logs.sh ou docker compose logs -f"
    echo "   Arrêter          : ./stop.sh"
    echo "   Redémarrer       : ./restart.sh"
    echo "   Shell WordPress  : docker compose exec wordpress bash"
    echo "   WP-CLI           : ./wp.sh <commande>"
    echo "   Backup           : ./backup.sh"
    echo ""
    echo -e "${BLUE}🔧 Changer de version PHP :${NC}"
    echo "   Éditez .env et modifiez PHP_VERSION (8.1, 8.2, 8.3)"
    echo "   Puis: ./restart.sh"
    echo ""

    # Afficher les conteneurs en cours
    echo -e "${BLUE}📦 Conteneurs actifs :${NC}"
    docker compose ps --format "table {{.Name}}\t{{.Status}}\t{{.Ports}}" 2>/dev/null || docker compose ps
    echo ""
}

# =============================================================================
# Script principal
# =============================================================================

main() {
    clear
    log_title "Démarrage de l'environnement WordPress Docker"

    # Vérifications
    check_docker
    check_docker_compose
    check_env_file
    check_ports
    check_disk_space

    log_separator

    # Préparation
    create_directories
    stop_existing_containers

    log_separator

    # Construction et démarrage
    build_images
    start_services
    wait_for_services

    # Affichage final
    show_status
}

# Gestion des arguments
case "$1" in
    -h|--help)
        echo "Usage: $0 [PROFILE] [OPTIONS]"
        echo ""
        echo "Profils disponibles:"
        echo "  default   - WordPress + MySQL + phpMyAdmin (défaut)"
        echo "  full      - Tous les services (+ Redis + MailHog)"
        echo "  redis     - Ajoute Redis pour le cache"
        echo "  mailhog   - Ajoute MailHog pour capturer les emails"
        echo ""
        echo "Options:"
        echo "  -h, --help    Affiche cette aide"
        echo "  -v, --verbose Mode verbeux"
        echo ""
        echo "Variables d'environnement:"
        echo "  VERBOSE=true  Active le mode verbeux"
        echo ""
        echo "Exemples:"
        echo "  $0              # Démarre avec le profil par défaut"
        echo "  $0 full         # Démarre tous les services"
        echo "  $0 -v           # Démarre en mode verbeux"
        echo "  VERBOSE=true $0 # Démarre en mode verbeux"
        exit 0
        ;;
    -v|--verbose)
        VERBOSE=true
        PROFILE=${2:-default}
        main
        ;;
    *)
        main
        ;;
esac
