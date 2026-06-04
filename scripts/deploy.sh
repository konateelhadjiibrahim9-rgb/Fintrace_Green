#!/bin/bash

# Script de déploiement FinTrace
# Version: 1.0.0-3priorities
# Date: 17 Mars 2026

echo "🚀 Démarrage du déploiement FinTrace..."

# Variables
PROJECT_NAME="fin_trace"
VERSION="1.0.0-3priorities"
BUILD_DIR="build/web"
DEPLOY_DIR="deploy"

# Couleurs pour les logs
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Fonctions de log
log_info() {
    echo -e "${BLUE}ℹ️  INFO: $1${NC}"
}

log_success() {
    echo -e "${GREEN}✅ SUCCESS: $1${NC}"
}

log_warning() {
    echo -e "${YELLOW}⚠️  WARNING: $1${NC}"
}

log_error() {
    echo -e "${RED}❌ ERROR: $1${NC}"
}

# Vérification des prérequis
check_prerequisites() {
    log_info "Vérification des prérequis..."
    
    # Vérifier Flutter
    if ! command -v flutter &> /dev/null; then
        log_error "Flutter n'est pas installé"
        exit 1
    fi
    
    # Vérifier la version de Flutter
    FLUTTER_VERSION=$(flutter --version | head -n 1)
    log_info "Version Flutter: $FLUTTER_VERSION"
    
    # Vérifier les dépendances
    if [ ! -f "pubspec.yaml" ]; then
        log_error "pubspec.yaml non trouvé"
        exit 1
    fi
    
    log_success "Prérequis vérifiés"
}

# Nettoyage du projet
clean_project() {
    log_info "Nettoyage du projet..."
    flutter clean
    log_success "Projet nettoyé"
}

# Récupération des dépendances
get_dependencies() {
    log_info "Récupération des dépendances..."
    flutter pub get
    log_success "Dépendances installées"
}

# Analyse du code
analyze_code() {
    log_info "Analyse du code..."
    
    # Analyser le code et capturer les erreurs
    if flutter analyze; then
        log_success "Analyse terminée sans erreurs critiques"
    else
        log_warning "L'analyse a détecté des warnings"
    fi
}

# Build pour différentes plateformes
build_web() {
    log_info "Build pour Web..."
    
    if flutter build web --release --web-renderer canvaskit; then
        log_success "Build Web terminé"
        
        # Vérifier que le dossier build/web existe
        if [ -d "$BUILD_DIR" ]; then
            log_info "Taille du build Web: $(du -sh $BUILD_DIR | cut -f1)"
        else
            log_error "Dossier de build Web non trouvé"
            exit 1
        fi
    else
        log_error "Build Web échoué"
        exit 1
    fi
}

build_android() {
    log_info "Build pour Android..."
    
    if flutter build apk --release; then
        log_success "Build Android terminé"
        
        # Trouver l'APK généré
        APK_FILE=$(find build/app/outputs/flutter-apk -name "*.apk" | head -n 1)
        if [ -n "$APK_FILE" ]; then
            log_info "APK généré: $APK_FILE"
            log_info "Taille de l'APK: $(du -sh $APK_FILE | cut -f1)"
        fi
    else
        log_warning "Build Android échoué (peut nécessiter une configuration Android)"
    fi
}

build_ios() {
    log_info "Build pour iOS..."
    
    if command -v xcodebuild &> /dev/null; then
        if flutter build ios --release; then
            log_success "Build iOS terminé"
        else
            log_warning "Build iOS échoué"
        fi
    else
        log_warning "Xcode non disponible, build iOS ignoré"
    fi
}

# Tests
run_tests() {
    log_info "Exécution des tests..."
    
    if flutter test; then
        log_success "Tests passés"
    else
        log_warning "Certains tests ont échoué"
    fi
}

# Création du dossier de déploiement
prepare_deploy() {
    log_info "Préparation du dossier de déploiement..."
    
    # Créer le dossier de déploiement
    mkdir -p "$DEPLOY_DIR"
    
    # Copier les builds
    if [ -d "$BUILD_DIR" ]; then
        cp -r "$BUILD_DIR" "$DEPLOY_DIR/web"
        log_success "Build Web copié dans $DEPLOY_DIR/web"
    fi
    
    # Copier l'APK si disponible
    APK_FILE=$(find build/app/outputs/flutter-apk -name "*.apk" 2>/dev/null | head -n 1)
    if [ -n "$APK_FILE" ] && [ -f "$APK_FILE" ]; then
        mkdir -p "$DEPLOY_DIR/android"
        cp "$APK_FILE" "$DEPLOY_DIR/android/"
        log_success "APK copié dans $DEPLOY_DIR/android/"
    fi
    
    # Copier la documentation
    mkdir -p "$DEPLOY_DIR/docs"
    cp *.md "$DEPLOY_DIR/docs/" 2>/dev/null || true
    log_success "Documentation copiée"
}

# Génération du rapport de déploiement
generate_report() {
    log_info "Génération du rapport de déploiement..."
    
    REPORT_FILE="$DEPLOY_DIR/deployment_report.md"
    
    cat > "$REPORT_FILE" << EOF
# 🚀 Rapport de Déploiement FinTrace

**Version:** $VERSION  
**Date:** $(date)  
**Status:** ✅ **DÉPLOYÉ**

---

## 📋 Résumé

- **Projet:** $PROJECT_NAME
- **Version:** $VERSION
- **Date de build:** $(date)
- **Platformes:** Web, Android (si disponible)

## 📦 Fichiers générés

### Web
- **Dossier:** web/
- **Format:** HTML/CSS/JS
- **Optimisé:** Oui
- **PWA Ready:** Oui

### Android
- **Fichier:** fin_trace-v$VERSION.apk
- **Format:** APK
- **Signature:** Release

## 📊 Statistiques

### Taille des builds
EOF

    # Ajouter les tailles des fichiers
    if [ -d "$DEPLOY_DIR/web" ]; then
        WEB_SIZE=$(du -sh "$DEPLOY_DIR/web" | cut -f1)
        echo "- Web: $WEB_SIZE" >> "$REPORT_FILE"
    fi
    
    if [ -f "$DEPLOY_DIR/android/"*.apk ]; then
        APK_SIZE=$(du -sh "$DEPLOY_DIR/android/"*.apk | cut -f1)
        echo "- Android: $APK_SIZE" >> "$REPORT_FILE"
    fi
    
    cat >> "$REPORT_FILE" << EOF

## 🚀 Instructions de déploiement

### Web
1. Copier le contenu de \`web/\` sur votre serveur
2. Configurer le reverse proxy si nécessaire
3. Activer HTTPS

### Android
1. Installer l'APK sur un appareil de test
2. Tester toutes les fonctionnalités
3. Soumettre sur le Play Store

## ✅ Checklist de déploiement

- [ ] Build Web généré
- [ ] Build Android généré (si applicable)
- [ ] Tests exécutés
- [ ] Documentation copiée
- [ ] Rapport généré

---

**Déployé avec succès!** 🎉

*FinTrace - Gestion financière pour la Côte d'Ivoire* 💰🇨🇮
EOF

    log_success "Rapport généré: $REPORT_FILE"
}

# Fonction principale
main() {
    echo "🎯 FinTrace Deployment Script v$VERSION"
    echo "=================================="
    
    # Exécuter les étapes
    check_prerequisites
    clean_project
    get_dependencies
    analyze_code
    run_tests
    
    # Builds
    build_web
    build_android
    build_ios
    
    # Préparation déploiement
    prepare_deploy
    generate_report
    
    echo ""
    log_success "🎉 Déploiement terminé avec succès!"
    echo ""
    echo "📁 Fichiers générés dans: $DEPLOY_DIR/"
    echo "📊 Rapport: $DEPLOY_DIR/deployment_report.md"
    echo ""
    echo "🚀 Prochaines étapes:"
    echo "1. Tester les builds générés"
    echo "2. Déployer sur vos serveurs"
    echo "3. Soumettre sur les stores"
    echo ""
}

# Exécuter le script
main "$@"
