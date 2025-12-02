#!/bin/bash

# =============================================================================
# Script de test du système de logging
# Démo des différentes fonctions de logging
# =============================================================================

# Charger les fonctions communes
source scripts/functions.sh

# Activer la gestion d'erreurs
setup_error_handling

# Démarrer le logging
log_script_start

# Titre
log_title "Test du système de logging"

# Différents niveaux de log
log_info "Ceci est une information"
log_success "Ceci est un succès"
log_warning "Ceci est un avertissement"
log_verbose "Ceci est un message de debug (visible uniquement en mode verbose)"

# Commande réussie
log_info "Test d'une commande réussie..."
run_command "echo 'Hello World'"
log_success "Commande exécutée"

# Séparateur
log_separator

# Vérifications
log_info "Vérification des dépendances..."
check_command "docker" "Docker"
check_command "git" "Git"

# Confirmation
if confirm "Voulez-vous continuer le test ?"; then
    log_success "Utilisateur a confirmé"
else
    log_warning "Utilisateur a refusé"
fi

# Timer
log_info "Test de mesure de temps..."
time_command sleep 2

log_separator

# Exemple d'erreur non fatale
log_info "Test d'une commande qui échoue..."
if ! run_command "false"; then
    log_error "La commande a échoué (attendu)"
    log_info "Mais le script continue..."
fi

log_separator

# Stats finales
log_success "Test terminé avec succès !"
log_info "Consultez les logs avec: ./watch-logs.sh"
log_info "Ou en temps réel: ./watch-logs.sh -f"
