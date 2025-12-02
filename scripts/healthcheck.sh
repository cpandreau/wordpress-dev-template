#!/bin/bash
# Script de healthcheck pour WordPress

# Vérifier qu'Apache répond
if ! curl -f http://localhost/ > /dev/null 2>&1; then
    echo "Apache ne répond pas"
    exit 1
fi

# Vérifier que PHP fonctionne
if ! php -v > /dev/null 2>&1; then
    echo "PHP ne fonctionne pas"
    exit 1
fi

echo "WordPress est opérationnel"
exit 0
