# 🚀 Environnement de développement WordPress avec Docker

Configuration Docker professionnelle pour le développement de thèmes et plugins WordPress, optimisée pour **résoudre définitivement les problèmes de permissions** et offrant une compatibilité multi-plateformes.

## ✨ Caractéristiques

### 🎯 Problèmes résolus
- ✅ **Zéro problème de permissions** : Les fichiers créés dans le conteneur vous appartiennent
- ✅ **Multi-plateformes** : Fonctionne sur Linux, macOS et Windows
- ✅ **Pas de redémarrage automatique** : Les conteneurs ne démarrent pas au boot de votre machine
- ✅ **Changement de version PHP facile** : Modifiez une variable et redémarrez

### 🛠 Stack technique
- WordPress (latest) avec PHP 8.1/8.2/8.3 (configurable)
- MySQL 8.0 (ou 5.7 si besoin)
- phpMyAdmin pour la gestion de base de données
- WP-CLI préinstallé
- Composer & Node.js/npm inclus
- **Optionnel** : Redis (cache), MailHog (capture emails), Xdebug (débogage)

### 🔧 Outils de développement
- Mode debug WordPress activé par défaut
- Extensions PHP optimisées (GD, Intl, Zip, Redis, etc.)
- OPcache configuré pour le développement
- Logs centralisés
- Scripts de sauvegarde/restauration automatiques

---

## 📋 Prérequis

- **Docker** : Version 20.10+ ([Installer](https://docs.docker.com/get-docker/))
- **Docker Compose** : Version 2.0+ (inclus avec Docker Desktop)
- **Ports disponibles** : 8080, 8081, 3306
- **Espace disque** : ~2GB minimum

---

## ⚡ Installation rapide

> **💡 Pour les développeurs d'équipe** : Ce repo contient uniquement l'infrastructure Docker. Vos thèmes/plugins sont des repos séparés. Consultez le [Guide du développeur](DEV_GUIDE.md) pour le workflow complet.

### 1. Cloner cet environnement Docker

```bash
git clone <url-ce-repo> mon-projet-wordpress
cd mon-projet-wordpress
```

### 2. Cloner votre thème ou plugin

```bash
# Cloner votre thème
./setup-dev.sh theme https://github.com/votre-user/votre-theme.git

# Ou votre plugin
./setup-dev.sh plugin https://github.com/votre-user/votre-plugin.git

# Ou créer un nouveau projet
./setup-dev.sh init theme mon-nouveau-theme
```

**Important :** Les dossiers `themes/` et `plugins/` sont **ignorés par Git**. Chaque thème/plugin est un repo Git indépendant. Voir [DEV_GUIDE.md](DEV_GUIDE.md) pour plus de détails.

### 3. Configurer les variables d'environnement

```bash
# Copier le fichier d'exemple
cp .env.example .env

# Éditer si nécessaire (optionnel)
nano .env
```

**Sur Linux uniquement**, vérifiez vos UID/GID :
```bash
id -u  # Devrait afficher 1000
id -g  # Devrait afficher 1000
```

### 4. Démarrer l'environnement

```bash
./start.sh
```

Ou en mode verbeux :
```bash
./start.sh -v
```

### 5. Accéder à WordPress

Ouvrez votre navigateur : **http://localhost:8080**

Suivez l'installation WordPress classique.

---

## 🌐 Accès aux services

| Service | URL | Identifiants |
|---------|-----|--------------|
| **WordPress** | http://localhost:8080 | Créés lors de l'installation |
| **phpMyAdmin** | http://localhost:8081 | `wordpress` / `wordpress` |
| **MySQL** | localhost:3306 | `wordpress` / `wordpress` |
| **MailHog** (si activé) | http://localhost:8025 | N/A |
| **Redis Commander** (si activé) | http://localhost:8082 | N/A |

---

## 👥 Workflow développement en équipe

Ce repo est conçu pour séparer **l'infrastructure** (Docker) des **projets** (thèmes/plugins).

### Concept : Repos séparés

```
┌─────────────────────────────────────┐
│  Repo: environnement-docker         │  ← Ce repo (infrastructure)
│  ├── docker-compose.yml             │
│  ├── Dockerfile                     │
│  ├── start.sh, stop.sh, etc.       │
│  ├── themes/   (ignoré par Git)    │
│  │   └── mon-theme/  (.git)        │  ← Votre repo de thème
│  └── plugins/  (ignoré par Git)    │
│      └── mon-plugin/ (.git)        │  ← Votre repo de plugin
└─────────────────────────────────────┘
```

### Scripts disponibles

```bash
# Cloner un thème existant
./setup-dev.sh theme https://github.com/user/mon-theme.git

# Cloner un plugin existant
./setup-dev.sh plugin git@github.com:user/mon-plugin.git

# Créer un nouveau thème
./setup-dev.sh init theme mon-nouveau-theme

# Créer un nouveau plugin
./setup-dev.sh init plugin mon-nouveau-plugin

# Lister les projets installés
./setup-dev.sh list
```

### Avantages de cette approche

✅ **Séparation claire** : Infrastructure ≠ Code métier
✅ **Repos indépendants** : Chaque thème/plugin a son propre historique Git
✅ **Pas de conflits** : Modifications de .env locales n'affectent pas vos repos
✅ **Multi-projets** : Travaillez sur plusieurs thèmes/plugins en parallèle
✅ **Onboarding facile** : Les nouveaux devs clonent l'env + leur projet

📖 **Guide complet** : Consultez [DEV_GUIDE.md](DEV_GUIDE.md) pour tous les détails.

---

## 📁 Structure des dossiers

```
socialfeedwp/
├── 📂 themes/              ← VOS THÈMES (repos Git séparés, ignorés)
├── 📂 plugins/             ← VOS PLUGINS (repos Git séparés, ignorés)
├── 📂 uploads/             ← Uploads WordPress (ignoré)
├── 📂 wordpress/           ← Installation WordPress complète
├── 📂 backups/             ← Sauvegardes automatiques
├── 📂 logs/                ← Logs (WordPress, MySQL)
│   ├── wordpress/
│   └── mysql/
├── 📂 config/              ← Configurations
│   ├── php/                # Configuration PHP
│   │   ├── custom.ini
│   │   ├── xdebug.ini
│   │   ├── opcache.ini
│   │   └── uploads.ini
│   └── mysql/              # Configuration MySQL
│       └── custom.cnf
├── 📂 scripts/             ← Scripts utilitaires
│   ├── start.sh            # ⭐ Démarrer
│   ├── stop.sh             # Arrêter
│   ├── restart.sh          # Redémarrer
│   ├── backup.sh           # Sauvegarder
│   ├── restore.sh          # Restaurer
│   ├── logs.sh             # Voir les logs
│   ├── wp.sh               # Wrapper WP-CLI
│   └── setup-dev.sh        # ⭐ Setup développeur (cloner thème/plugin)
├── 📄 docker-compose.yml   # Configuration Docker
├── 📄 Dockerfile           # Image WordPress personnalisée
├── 📄 .env                 # Variables d'environnement (local, ignoré)
├── 📄 .env.example         # Exemple de configuration
├── 📄 .gitignore           # Ignore themes/, plugins/, .env, etc.
├── 📄 README.md            # Ce fichier
└── 📄 DEV_GUIDE.md         # 📖 Guide développeur (workflow repos)
```

---

## 🎮 Commandes essentielles

### Gestion des conteneurs

```bash
# Démarrer (profil par défaut)
./start.sh

# Démarrer avec tous les services (Redis + MailHog)
./start.sh full

# Démarrer avec Redis uniquement
./start.sh redis

# Démarrer avec MailHog uniquement
./start.sh mailhog

# Arrêter
./stop.sh

# Arrêter et supprimer les volumes (⚠️ SUPPRIME LA BASE DE DONNÉES)
./stop.sh --clean

# Redémarrer
./restart.sh

# Voir les logs
./logs.sh                    # Tous les services
./logs.sh wordpress          # WordPress uniquement
./logs.sh db                 # MySQL uniquement
```

### WordPress & WP-CLI

```bash
# Utiliser WP-CLI (wrapper pratique)
./wp.sh plugin list
./wp.sh theme list
./wp.sh user list
./wp.sh db export
./wp.sh cache flush

# Ou directement avec docker compose
docker compose exec wordpress wp plugin list --allow-root

# Accéder au shell du conteneur WordPress
docker compose exec wordpress bash

# Installer un plugin depuis WP-CLI
./wp.sh plugin install query-monitor --activate
```

### Sauvegardes & Restauration

```bash
# Créer une sauvegarde
./backup.sh

# Restaurer une sauvegarde
./restore.sh backups/wordpress_backup_20250102_120000.tar.gz

# Lister les sauvegardes disponibles
ls -lh backups/
```

### Base de données

```bash
# Exporter la base de données
docker compose exec db mysqldump -uwordpress -pwordpress wordpress > backup.sql

# Importer une base de données
docker compose exec -T db mysql -uwordpress -pwordpress wordpress < backup.sql

# Accéder au shell MySQL
docker compose exec db mysql -uwordpress -pwordpress wordpress
```

---

## 🔧 Configuration avancée

### Changer la version de PHP

**C'est très simple !**

1. Éditez le fichier `.env` :
   ```bash
   nano .env
   ```

2. Modifiez la ligne `PHP_VERSION` :
   ```bash
   # Choix disponibles: 8.1, 8.2, 8.3
   PHP_VERSION=8.2
   ```

3. Redémarrez :
   ```bash
   ./restart.sh
   ```

Voilà ! WordPress tourne maintenant avec PHP 8.2.

### Activer Xdebug (débogage pas à pas)

1. Éditez `.env` :
   ```bash
   XDEBUG_ENABLED=true
   XDEBUG_MODE=debug
   XDEBUG_PORT=9003
   ```

2. Reconstruisez l'image :
   ```bash
   docker compose down
   docker compose build --no-cache
   docker compose up -d
   ```

3. Configurez votre IDE (VSCode, PhpStorm, etc.) pour écouter sur le port 9003

### Activer Redis (cache)

```bash
# Démarrer avec Redis
./start.sh redis

# Ou avec le profil complet
./start.sh full

# Installer le plugin WordPress Redis Object Cache
./wp.sh plugin install redis-cache --activate
./wp.sh redis enable
```

### Activer MailHog (capture d'emails)

```bash
# Démarrer avec MailHog
./start.sh mailhog

# Accéder à l'interface : http://localhost:8025
```

Tous les emails envoyés par WordPress seront capturés et visibles dans MailHog.

### Modifier les ports

Éditez `.env` :
```bash
WORDPRESS_PORT=8080      # WordPress
PHPMYADMIN_PORT=8081     # phpMyAdmin
MYSQL_PORT=3306          # MySQL
MAILHOG_PORT=8025        # MailHog UI
REDIS_COMMANDER_PORT=8082 # Redis Commander
```

Redémarrez : `./restart.sh`

### Augmenter les limites PHP

Éditez `.env` :
```bash
PHP_MEMORY_LIMIT=512M           # Limite mémoire
PHP_UPLOAD_MAX_FILESIZE=128M    # Taille max upload
PHP_POST_MAX_SIZE=128M          # Taille max POST
PHP_MAX_EXECUTION_TIME=600      # Timeout exécution
```

Redémarrez : `./restart.sh`

---

## 🎨 Développement de thèmes

### Créer un nouveau thème

```bash
# Méthode 1 : Manuellement
mkdir -p themes/mon-theme
touch themes/mon-theme/{style.css,index.php,functions.php}

# Méthode 2 : Avec WP-CLI (génère un thème de base)
./wp.sh scaffold _s mon-theme --theme_name="Mon Thème" --author="Votre Nom"
```

### Fichier `style.css` minimal

```css
/*
Theme Name: Mon Thème Personnalisé
Theme URI: https://example.com
Author: Votre Nom
Author URI: https://example.com
Description: Description de mon thème
Version: 1.0.0
License: GNU General Public License v2 or later
License URI: http://www.gnu.org/licenses/gpl-2.0.html
Text Domain: mon-theme
*/
```

### Live Reload avec Node.js/npm

Le conteneur WordPress inclut Node.js et npm !

```bash
# Accéder au conteneur
docker compose exec wordpress bash

# Dans le dossier de votre thème
cd /var/www/html/wp-content/themes/mon-theme

# Initialiser npm
npm init -y

# Installer BrowserSync (ou autre outil)
npm install --save-dev browser-sync

# Configurer et lancer
# (selon votre setup: Webpack, Gulp, Vite, etc.)
```

---

## 🐛 Résolution des problèmes

### Problème : Les conteneurs redémarrent sans arrêt

**Solution** : C'est normal si vous avez des erreurs. Consultez les logs :
```bash
./logs.sh wordpress
./logs.sh db
```

### Problème : Permission denied sur les fichiers

**Solution Linux** : Vérifiez que votre UID/GID dans `.env` correspond bien au vôtre :
```bash
# Vérifier
id -u && id -g

# Mettre à jour .env si différent
nano .env  # Modifier USER_ID et GROUP_ID

# Reconstruire
docker compose down
docker compose build --no-cache
docker compose up -d
```

**Sur Mac/Windows** : Les permissions sont gérées automatiquement par Docker Desktop.

### Problème : Port déjà utilisé

**Erreur** : `Bind for 0.0.0.0:8080 failed: port is already allocated`

**Solution** :
```bash
# Option 1 : Changer le port dans .env
WORDPRESS_PORT=8090

# Option 2 : Trouver et tuer le processus
# Linux/Mac:
lsof -ti:8080 | xargs kill -9

# Windows:
netstat -ano | findstr :8080
taskkill /PID <PID> /F
```

### Problème : Base de données ne se connecte pas

**Solution** :
```bash
# Vérifier que MySQL est démarré
docker compose ps db

# Attendre que MySQL soit complètement démarré
docker compose logs -f db

# Redémarrer si nécessaire
docker compose restart db
```

### Problème : WordPress très lent

**Solution** :
1. Désactivez Xdebug si vous ne l'utilisez pas (ralentit beaucoup)
2. Activez Redis pour le cache
3. Augmentez les ressources Docker (Settings → Resources)

### Problème : Impossible de télécharger des fichiers

**Solution** :
```bash
# Vérifier les permissions du dossier uploads
docker compose exec wordpress bash -c "chown -R www-data:www-data /var/www/html/wp-content/uploads"
docker compose exec wordpress bash -c "chmod -R 755 /var/www/html/wp-content/uploads"
```

### Problème : Fichiers modifiés ne sont pas visibles

**Solution** :
```bash
# Vider le cache WordPress
./wp.sh cache flush

# Vider le cache OPcache
docker compose restart wordpress
```

### Réinitialisation complète

Si tout va mal, réinitialisation totale :

```bash
# ⚠️ ATTENTION : Supprime TOUT (base de données, fichiers, volumes)
./stop.sh --clean
rm -rf wordpress/* themes/* plugins/* uploads/*
./start.sh
```

---

## 🔒 Sécurité

### ⚠️ IMPORTANT : Environnement de développement uniquement !

Cette configuration est **optimisée pour le développement**, pas pour la production.

Pour la production, vous DEVEZ :
- ✅ Changer tous les mots de passe
- ✅ Désactiver le mode debug
- ✅ Configurer HTTPS
- ✅ Utiliser des secrets Docker
- ✅ Restreindre l'accès réseau
- ✅ Mettre à jour régulièrement
- ✅ Configurer des sauvegardes automatiques
- ✅ Utiliser `restart: unless-stopped` ou `restart: always`

---

## 🎓 Ressources & Documentation

### WordPress
- [Documentation WordPress](https://developer.wordpress.org/)
- [Theme Handbook](https://developer.wordpress.org/themes/)
- [Plugin Handbook](https://developer.wordpress.org/plugins/)
- [WP-CLI Commands](https://developer.wordpress.org/cli/commands/)

### Docker
- [Docker Documentation](https://docs.docker.com/)
- [Docker Compose](https://docs.docker.com/compose/)
- [Best Practices](https://docs.docker.com/develop/dev-best-practices/)

### Outils
- [Xdebug](https://xdebug.org/docs/)
- [Redis](https://redis.io/documentation)
- [MailHog](https://github.com/mailhog/MailHog)

---

## 📊 Profils Docker Compose

L'environnement utilise des profils pour activer/désactiver des services optionnels :

| Profil | Services inclus | Commande |
|--------|----------------|----------|
| **default** | WordPress + MySQL + phpMyAdmin | `./start.sh` |
| **redis** | + Redis + Redis Commander | `./start.sh redis` |
| **mailhog** | + MailHog | `./start.sh mailhog` |
| **full** | Tous les services | `./start.sh full` |

---

## 🤝 Contribution

N'hésitez pas à améliorer cette configuration !

1. Fork le projet
2. Créez une branche (`git checkout -b feature/amelioration`)
3. Commit vos changements (`git commit -am 'Ajout fonctionnalité'`)
4. Push (`git push origin feature/amelioration`)
5. Créez une Pull Request

---

## 📝 Changelog

### Version 2.0.0 (2025-12-02)
- ✨ Nouvelle configuration multi-plateformes (Linux/Mac/Windows)
- ✨ Résolution complète des problèmes de permissions
- ✨ Scripts améliorés avec gestion d'erreurs
- ✨ Support des profils Docker Compose
- ✨ Version PHP facilement configurable
- ✨ Redis, MailHog, Xdebug optionnels
- ✨ Composer et Node.js intégrés
- ✨ Scripts de backup/restore automatiques
- 🔧 Pas de `restart: always` (pas de démarrage automatique)
- 📚 Documentation complète

### Version 1.0.0
- 🎉 Configuration initiale

---

## 📄 Licence

Ce projet est sous licence MIT. Vous êtes libre de l'utiliser, le modifier et le distribuer.

---

## 🆘 Support

Besoin d'aide ?

1. Consultez la section [Résolution des problèmes](#-résolution-des-problèmes)
2. Vérifiez les logs : `./logs.sh`
3. Ouvrez une issue sur GitHub

---

**Bon développement ! 🚀**
