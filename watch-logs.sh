#!/bin/bash

# =============================================================================
# Script de surveillance des logs
# Permet de voir les logs en temps réel et de filtrer par niveau
# =============================================================================

# Couleurs
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
MAGENTA='\033[0;35m'
CYAN='\033[0;36m'
NC='\033[0m'

LOG_DIR="logs/scripts"
TODAY_LOG="$LOG_DIR/$(date +%Y%m%d).log"
ERROR_LOG="$LOG_DIR/errors.log"

show_help() {
    cat << EOF
${BLUE}═══════════════════════════════════════════════════════════════════════${NC}
${BLUE}                     Surveillance des logs                            ${NC}
${BLUE}═══════════════════════════════════════════════════════════════════════${NC}

${GREEN}Usage:${NC}
  $0 [OPTIONS]

${GREEN}Options:${NC}
  -h, --help        Afficher cette aide
  -f, --follow      Suivre les logs en temps réel (tail -f)
  -e, --errors      Afficher uniquement les erreurs
  -l, --level LEVEL Filtrer par niveau (INFO, SUCCESS, WARNING, ERROR, FATAL)
  -n, --lines N     Nombre de lignes à afficher (défaut: 50)
  -d, --date DATE   Afficher les logs d'une date spécifique (YYYYMMDD)
  -s, --stats       Afficher les statistiques des logs
  -c, --clean       Nettoyer les anciens logs (+ 30 jours)

${GREEN}Exemples:${NC}
  # Suivre les logs en temps réel
  $0 -f

  # Afficher les 100 dernières lignes
  $0 -n 100

  # Afficher uniquement les erreurs
  $0 -e

  # Afficher les logs d'hier
  $0 -d $(date -d yesterday +%Y%m%d)

  # Filtrer par niveau WARNING
  $0 -l WARNING

  # Statistiques
  $0 -s

${GREEN}Raccourcis:${NC}
  $0                # Derniers logs (50 lignes)
  $0 -f             # Suivre en temps réel
  $0 -e             # Erreurs uniquement
  $0 -s             # Stats

EOF
}

# Coloriser les logs selon le niveau
colorize_log() {
    sed -E \
        -e "s/\[INFO\]/${BLUE}[INFO]${NC}/g" \
        -e "s/\[SUCCESS\]/${GREEN}[SUCCESS]${NC}/g" \
        -e "s/\[WARNING\]/${YELLOW}[WARNING]${NC}/g" \
        -e "s/\[ERROR\]/${RED}[ERROR]${NC}/g" \
        -e "s/\[FATAL\]/${MAGENTA}[FATAL]${NC}/g" \
        -e "s/\[DEBUG\]/${CYAN}[DEBUG]${NC}/g" \
        -e "s/\[COMMAND\]/${CYAN}[COMMAND]${NC}/g"
}

# Afficher les statistiques
show_stats() {
    echo -e "${BLUE}📊 Statistiques des logs${NC}"
    echo ""

    if [ ! -f "$TODAY_LOG" ]; then
        echo "Aucun log pour aujourd'hui"
        return
    fi

    echo "Fichier : $TODAY_LOG"
    echo "Taille  : $(du -h "$TODAY_LOG" | cut -f1)"
    echo ""

    echo "Répartition par niveau :"
    echo "  INFO    : $(grep -c '\[INFO\]' "$TODAY_LOG" 2>/dev/null || echo 0)"
    echo "  SUCCESS : $(grep -c '\[SUCCESS\]' "$TODAY_LOG" 2>/dev/null || echo 0)"
    echo "  WARNING : $(grep -c '\[WARNING\]' "$TODAY_LOG" 2>/dev/null || echo 0)"
    echo "  ERROR   : $(grep -c '\[ERROR\]' "$TODAY_LOG" 2>/dev/null || echo 0)"
    echo "  FATAL   : $(grep -c '\[FATAL\]' "$TODAY_LOG" 2>/dev/null || echo 0)"
    echo ""

    if [ -f "$ERROR_LOG" ]; then
        echo "Erreurs totales : $(wc -l < "$ERROR_LOG")"
        echo "Dernière erreur : $(tail -n 1 "$ERROR_LOG" | cut -d']' -f1-2])"
    else
        echo "Aucune erreur enregistrée ✓"
    fi

    echo ""
    echo "Scripts exécutés aujourd'hui :"
    grep '\[START\]' "$TODAY_LOG" 2>/dev/null | sed 's/.*\[START\]/  -/' | sort -u || echo "  (aucun)"
}

# Nettoyer les anciens logs
clean_logs() {
    echo -e "${YELLOW}⚠${NC}  Nettoyage des logs de plus de 30 jours..."

    local count=$(find "$LOG_DIR" -name "*.log" -type f -mtime +30 | wc -l)

    if [ $count -eq 0 ]; then
        echo -e "${GREEN}✓${NC} Aucun ancien log à supprimer"
        return
    fi

    echo "Fichiers à supprimer : $count"
    find "$LOG_DIR" -name "*.log" -type f -mtime +30 -ls
    echo ""

    read -p "Confirmer la suppression ? (y/N) " -r
    if [[ $REPLY =~ ^[Yy]$ ]]; then
        find "$LOG_DIR" -name "*.log" -type f -mtime +30 -delete
        echo -e "${GREEN}✓${NC} Logs nettoyés"
    else
        echo "Opération annulée"
    fi
}

# Parser les options
FOLLOW=false
ERRORS_ONLY=false
LEVEL=""
LINES=50
DATE=$(date +%Y%m%d)
STATS=false
CLEAN=false

while [[ $# -gt 0 ]]; do
    case $1 in
        -h|--help)
            show_help
            exit 0
            ;;
        -f|--follow)
            FOLLOW=true
            shift
            ;;
        -e|--errors)
            ERRORS_ONLY=true
            shift
            ;;
        -l|--level)
            LEVEL="$2"
            shift 2
            ;;
        -n|--lines)
            LINES="$2"
            shift 2
            ;;
        -d|--date)
            DATE="$2"
            shift 2
            ;;
        -s|--stats)
            STATS=true
            shift
            ;;
        -c|--clean)
            CLEAN=true
            shift
            ;;
        *)
            echo "Option inconnue: $1"
            echo "Utilisez -h pour l'aide"
            exit 1
            ;;
    esac
done

# Créer le dossier de logs s'il n'existe pas
mkdir -p "$LOG_DIR"

# Exécuter l'action demandée
if [ "$CLEAN" = true ]; then
    clean_logs
    exit 0
fi

if [ "$STATS" = true ]; then
    show_stats
    exit 0
fi

# Déterminer le fichier de log à afficher
if [ "$ERRORS_ONLY" = true ]; then
    LOG_FILE="$ERROR_LOG"
    if [ ! -f "$LOG_FILE" ]; then
        echo -e "${GREEN}✓${NC} Aucune erreur enregistrée"
        exit 0
    fi
else
    LOG_FILE="$LOG_DIR/${DATE}.log"
    if [ ! -f "$LOG_FILE" ]; then
        echo -e "${RED}✗${NC} Aucun log trouvé pour la date $DATE"
        echo ""
        echo "Logs disponibles :"
        ls -1 "$LOG_DIR"/*.log 2>/dev/null | xargs -n1 basename | sed 's/\.log$//' || echo "(aucun)"
        exit 1
    fi
fi

# Afficher les logs
echo -e "${BLUE}📋 Logs : $LOG_FILE${NC}"
echo ""

if [ "$FOLLOW" = true ]; then
    # Mode suivi en temps réel
    echo -e "${CYAN}Appuyez sur Ctrl+C pour arrêter${NC}"
    echo ""

    if [ -n "$LEVEL" ]; then
        tail -f "$LOG_FILE" | grep "\[$LEVEL\]" | colorize_log
    else
        tail -f "$LOG_FILE" | colorize_log
    fi
else
    # Affichage statique
    if [ -n "$LEVEL" ]; then
        grep "\[$LEVEL\]" "$LOG_FILE" | tail -n "$LINES" | colorize_log
    else
        tail -n "$LINES" "$LOG_FILE" | colorize_log
    fi
fi
