#!/bin/bash

# =============================================================================
# Fonctions communes pour tous les scripts
# Gestion des logs, erreurs, et affichage
# =============================================================================

# Couleurs
export RED='\033[0;31m'
export GREEN='\033[0;32m'
export YELLOW='\033[1;33m'
export BLUE='\033[0;34m'
export MAGENTA='\033[0;35m'
export CYAN='\033[0;36m'
export NC='\033[0m' # No Color

# Configuration des logs
export LOG_DIR="logs/scripts"
export LOG_FILE="$LOG_DIR/$(date +%Y%m%d).log"
export ERROR_LOG="$LOG_DIR/errors.log"
export VERBOSE=${VERBOSE:-false}

# Créer le dossier de logs s'il n'existe pas
mkdir -p "$LOG_DIR"

# Fonction pour logger dans un fichier
log_to_file() {
    local level=$1
    shift
    local message="$@"
    local timestamp=$(date '+%Y-%m-%d %H:%M:%S')
    local script_name=$(basename "${BASH_SOURCE[2]}")

    echo "[$timestamp] [$level] [$script_name] $message" >> "$LOG_FILE"

    # Logger les erreurs dans un fichier séparé
    if [ "$level" = "ERROR" ] || [ "$level" = "FATAL" ]; then
        echo "[$timestamp] [$level] [$script_name] $message" >> "$ERROR_LOG"
    fi
}

# Fonction d'information
log_info() {
    local message="$1"
    echo -e "${BLUE}ℹ${NC} $message"
    log_to_file "INFO" "$message"
}

# Fonction de succès
log_success() {
    local message="$1"
    echo -e "${GREEN}✓${NC} $message"
    log_to_file "SUCCESS" "$message"
}

# Fonction d'avertissement
log_warning() {
    local message="$1"
    echo -e "${YELLOW}⚠${NC} $message"
    log_to_file "WARNING" "$message"
}

# Fonction d'erreur
log_error() {
    local message="$1"
    echo -e "${RED}✗${NC} $message" >&2
    log_to_file "ERROR" "$message"
}

# Fonction d'erreur fatale (arrête le script)
log_fatal() {
    local message="$1"
    local exit_code=${2:-1}
    echo -e "${RED}💀 ERREUR FATALE${NC} $message" >&2
    log_to_file "FATAL" "$message"
    echo "" >&2
    echo -e "${YELLOW}📋 Consultez les logs :${NC}" >&2
    echo -e "   ${CYAN}tail -f $LOG_FILE${NC}" >&2
    echo -e "   ${CYAN}cat $ERROR_LOG${NC}" >&2
    echo "" >&2
    exit "$exit_code"
}

# Fonction verbose
log_verbose() {
    local message="$1"
    if [ "$VERBOSE" = "true" ]; then
        echo -e "${NC}  → $message${NC}"
    fi
    log_to_file "DEBUG" "$message"
}

# Fonction pour logger une commande
log_command() {
    local command="$@"
    log_verbose "Exécution: $command"
    log_to_file "COMMAND" "$command"
}

# Fonction pour afficher un séparateur
log_separator() {
    echo ""
    log_to_file "SEPARATOR" "---"
}

# Fonction pour afficher un titre
log_title() {
    local title="$1"
    echo ""
    echo -e "${BLUE}╔════════════════════════════════════════════════════════════════╗${NC}"
    echo -e "${BLUE}║  $title${NC}"
    echo -e "${BLUE}╚════════════════════════════════════════════════════════════════╝${NC}"
    echo ""
    log_to_file "TITLE" "$title"
}

# Fonction pour gérer les erreurs avec trap
setup_error_handling() {
    set -eE  # Exit on error, inherit ERR trap

    trap 'handle_error $? $LINENO $BASH_LINENO "$BASH_COMMAND" $(printf "::%s" ${FUNCNAME[@]:-})' ERR
    trap 'handle_exit' EXIT
}

# Handler d'erreur
handle_error() {
    local exit_code=$1
    local line_number=$2
    local bash_lineno=$3
    local command="$4"
    local func_stack="$5"

    log_error "Erreur dans le script"
    log_error "  Code de sortie: $exit_code"
    log_error "  Ligne: $line_number"
    log_error "  Commande: $command"

    if [ -n "$func_stack" ]; then
        log_error "  Stack: $func_stack"
    fi

    echo "" >&2
    echo -e "${YELLOW}📋 Logs disponibles :${NC}" >&2
    echo -e "   ${CYAN}tail -f $LOG_FILE${NC}" >&2
    echo -e "   ${CYAN}cat $ERROR_LOG${NC}" >&2
    echo "" >&2

    # Ne pas exit ici car trap ERR le fera
}

# Handler de sortie
handle_exit() {
    local exit_code=$?

    if [ $exit_code -eq 0 ]; then
        log_to_file "EXIT" "Script terminé avec succès"
    else
        log_to_file "EXIT" "Script terminé avec erreur (code: $exit_code)"
    fi
}

# Fonction pour exécuter une commande avec logging
run_command() {
    local command="$@"

    log_command "$command"

    if [ "$VERBOSE" = "true" ]; then
        # Mode verbeux : afficher tout
        eval "$command" 2>&1 | tee -a "$LOG_FILE"
        return ${PIPESTATUS[0]}
    else
        # Mode normal : capturer et logger
        local output
        local exit_code

        output=$(eval "$command" 2>&1)
        exit_code=$?

        echo "$output" >> "$LOG_FILE"

        if [ $exit_code -ne 0 ]; then
            log_error "La commande a échoué : $command"
            log_error "Output: $output"
        fi

        return $exit_code
    fi
}

# Fonction pour vérifier une commande
check_command() {
    local cmd=$1
    local name=${2:-$cmd}

    if ! command -v "$cmd" &> /dev/null; then
        log_fatal "$name n'est pas installé ou n'est pas dans le PATH"
    fi

    log_verbose "$name est disponible"
}

# Fonction pour vérifier un fichier
check_file() {
    local file=$1
    local name=${2:-$file}

    if [ ! -f "$file" ]; then
        log_fatal "Fichier requis non trouvé : $name ($file)"
    fi

    log_verbose "Fichier $name trouvé"
}

# Fonction pour vérifier un dossier
check_directory() {
    local dir=$1
    local name=${2:-$dir}

    if [ ! -d "$dir" ]; then
        log_fatal "Dossier requis non trouvé : $name ($dir)"
    fi

    log_verbose "Dossier $name trouvé"
}

# Fonction pour demander confirmation
confirm() {
    local message="$1"
    local default=${2:-N}

    if [ "$default" = "Y" ] || [ "$default" = "y" ]; then
        prompt="(Y/n)"
        default_response="Y"
    else
        prompt="(y/N)"
        default_response="N"
    fi

    log_warning "$message $prompt"
    read -r response

    response=${response:-$default_response}

    if [[ "$response" =~ ^[Yy]$ ]]; then
        log_to_file "CONFIRM" "$message -> YES"
        return 0
    else
        log_to_file "CONFIRM" "$message -> NO"
        return 1
    fi
}

# Fonction pour afficher un spinner pendant une commande longue
spinner() {
    local pid=$1
    local message=$2
    local spin='-\|/'
    local i=0

    while kill -0 $pid 2>/dev/null; do
        i=$(( (i+1) %4 ))
        printf "\r${BLUE}${spin:$i:1}${NC} $message"
        sleep .1
    done

    printf "\r"
}

# Fonction pour mesurer le temps d'exécution
time_command() {
    local command="$@"
    local start_time=$(date +%s)

    eval "$command"
    local exit_code=$?

    local end_time=$(date +%s)
    local duration=$((end_time - start_time))

    log_verbose "Durée d'exécution: ${duration}s"

    return $exit_code
}

# Fonction pour nettoyer les anciens logs
cleanup_logs() {
    local retention_days=${1:-30}

    log_info "Nettoyage des logs de plus de $retention_days jours..."

    find "$LOG_DIR" -name "*.log" -type f -mtime +$retention_days -delete 2>/dev/null || true

    log_success "Logs nettoyés"
}

# Fonction pour afficher les derniers logs
show_recent_logs() {
    local lines=${1:-50}

    echo -e "${BLUE}📋 Derniers logs (${lines} lignes) :${NC}"
    echo ""
    tail -n "$lines" "$LOG_FILE"
}

# Fonction pour afficher les erreurs récentes
show_recent_errors() {
    local lines=${1:-20}

    if [ -f "$ERROR_LOG" ]; then
        echo -e "${RED}❌ Erreurs récentes (${lines} lignes) :${NC}"
        echo ""
        tail -n "$lines" "$ERROR_LOG"
    else
        log_success "Aucune erreur enregistrée"
    fi
}

# Initialisation : Logger le début du script
log_script_start() {
    local script_name=$(basename "${BASH_SOURCE[1]}")
    log_to_file "START" "===== Démarrage de $script_name ====="
    log_verbose "Log file: $LOG_FILE"
    log_verbose "Error log: $ERROR_LOG"
}

# Export des fonctions pour qu'elles soient disponibles dans les sous-shells
export -f log_to_file
export -f log_info
export -f log_success
export -f log_warning
export -f log_error
export -f log_fatal
export -f log_verbose
export -f log_command
export -f log_separator
export -f log_title
export -f run_command
export -f check_command
export -f check_file
export -f check_directory
export -f confirm
export -f time_command
