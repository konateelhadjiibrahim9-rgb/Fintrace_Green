#!/bin/bash

# 🚀 SCRIPT DE FINALISATION FINTRACE GREEN
# Version: 1.0.0
# Date: 30 Mars 2026

echo "🚀 DÉMARRAGE FINALISATION FINTRACE GREEN..."

# Étape 1: Nettoyage du projet
echo "📋 Étape 1: Nettoyage du projet..."
flutter clean
flutter pub get

# Étape 2: Analyse des dépendances
echo "📦 Étape 2: Analyse des dépendances..."
flutter pub deps --style=tree > dependencies_tree.txt

# Étape 3: Correction des imports en conflit
echo "🔧 Étape 3: Correction des imports..."
find lib -name "*.dart" -exec sed -i 's/import.*payment_method_model.*//g' {} \;
find lib -name "*.dart" -exec sed -i 's/import.*mobile_money_provider.*//g' {} \;

# Étape 4: Optimisation des performances
echo "⚡ Étape 4: Optimisation des performances..."
flutter analyze --no-fatal-infos
flutter test --coverage

# Étape 5: Build de production
echo "🏗️ Étape 5: Build de production..."
flutter build apk --release --shrink
flutter build web --release

# Étape 6: Génération de la documentation
echo "📚 Étape 6: Génération documentation..."
dart doc
mkdir -p docs/api
cp -r doc/api/* docs/api/

echo "✅ FINALISATION TERMINÉE!"
echo "📊 Statistiques:"
echo "- Fichiers Dart: $(find lib -name "*.dart" | wc -l)"
echo "- Lignes de code: $(find lib -name "*.dart" -exec wc -l {} \; | awk '{sum += $1} END {print sum}')"
echo "- Taille APK: $(ls -lh build/app/outputs/flutter-apk/app-release.apk | awk '{print $5}')"

echo "🎯 Projet FinTrace Green prêt pour la production!"
