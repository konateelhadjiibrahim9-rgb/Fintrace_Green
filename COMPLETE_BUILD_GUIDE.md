# 🚀 Guide Complet de Compilation et Exécution - FinTrace Green

**Version:** 1.0.0-green  
**Date:** 17 Mars 2026  
**Statut:** 🟢 **PRODUCTION READY**

---

## 📋 Prérequis Système

### 💻 **Configuration Requise**

#### **Système d'Exploitation**
- **Windows 11+** (Recommandé)
- **macOS 12+** (Supporté)
- **Linux Ubuntu 20.04+** (Supporté)

#### **Logiciels Requis**
```bash
# Vérifier les versions
flutter --version    # >= 3.41.4
node --version       # >= 18.0.0
npm --version        # >= 9.0.0
git --version        # >= 2.30.0
```

#### **Outils Optionnels**
- **Visual Studio Code** : IDE recommandé
- **Android Studio** : Développement Android
- **Xcode** : Développement iOS (macOS uniquement)
- **Chrome** : Développement Web

---

## 🏗️ Architecture du Projet

### 📁 **Structure des Composants**

```
FINTRACE_GREEN/
├── 📱 Frontend Flutter/
│   ├── lib/                 # Code source Flutter
│   ├── android/             # Configuration Android
│   ├── ios/                 # Configuration iOS
│   ├── web/                 # Configuration Web
│   └── windows/             # Configuration Windows
├── 🛠️ Backend Node.js/
│   ├── src/                 # Code source backend
│   ├── package.json         # Dépendances Node.js
│   └── .env                 # Variables environnement
├── 🏢 Interface Admin/
│   ├── admin-web/           # Interface admin (Web)
│   └── admin-api/           # API admin (Backend)
└── 📚 Documentation/
    └── guides/              # Guides techniques
```

---

## 🚀 Commandes de Compilation et Exécution

### 📱 **1. Frontend Flutter**

#### **Installation Dépendances**
```bash
# Aller dans le répertoire racine
cd FINTRACE_GREEN

# Installer les dépendances Flutter
flutter pub get

# Mettre à jour les dépendances
flutter pub upgrade
```

#### **Compilation Multi-Plateformes**
```bash
# 🌐 Web (Recommandé pour le développement)
flutter build web --release
# Sortie : build/web/

# 📱 Android (APK pour test)
flutter build apk --release
# Sortie : build/app/outputs/flutter-apk/app-release.apk

# 📱 Android (App Bundle pour Play Store)
flutter build appbundle --release
# Sortie : build/app/outputs/bundle/release/app-release.aab

# 🍎 iOS (macOS uniquement)
flutter build ios --release
# Sortie : build/ios/Build/Products/Release-iphoneos/

# 🖥️ Windows (Windows uniquement)
flutter build windows --release
# Sortie : build/windows/runner/Release/

# 🐧 Linux (Linux uniquement)
flutter build linux --release
# Sortie : build/linux/x64/release/bundle/
```

#### **Exécution en Mode Développement**
```bash
# 🌐 Web (Développement local)
flutter run -d chrome --web-port=3000
# URL : http://localhost:3000

# 📱 Android (Appareil connecté)
flutter run -d android
# Vérifier les appareils : flutter devices

# 📱 iOS (macOS uniquement)
flutter run -d ios
# Vérifier les simulateurs : flutter devices

# 🖥️ Windows (Windows uniquement)
flutter run -d windows

# 🐧 Linux (Linux uniquement)
flutter run -d linux
```

#### **Tests Flutter**
```bash
# Tests unitaires
flutter test

# Tests widgets
flutter test test/widget_test.dart

# Tests d'intégration
flutter test integration_test/

# Couverture de code
flutter test --coverage
# Voir le rapport : genhtml coverage/lcov.info -o coverage/html
```

---

### 🛠️ **2. Backend Node.js**

#### **Installation Dépendances**
```bash
# Aller dans le répertoire backend
cd backend

# Installer les dépendances
npm install

# Ou avec yarn (si installé)
yarn install
```

#### **Configuration Environnement**
```bash
# Copier le fichier d'exemple
cp .env.example .env

# Éditer le fichier .env
notepad .env  # Windows
# ou nano .env  # Linux/macOS

# Variables requises :
NODE_ENV=development
PORT=3000
FIREBASE_PROJECT_ID=appfintrace-4dcdc
FIREBASE_CLIENT_EMAIL=votre-email@firebase.com
FIREBASE_PRIVATE_KEY=votre-clé-privée
JWT_SECRET=votre-secret-jet
ORANGE_MONEY_API_KEY=votre-api-key-orange
ORANGE_MONEY_API_SECRET=votre-secret-orange
MTN_MONEY_API_KEY=votre-api-key-mtn
MTN_MONEY_API_SECRET=votre-secret-mtn
MOOV_MONEY_API_KEY=votre-api-key-moov
MOOV_MONEY_API_SECRET=votre-secret-moov
```

#### **Compilation et Exécution**
```bash
# 🚀 Mode Développement (avec redémarrage automatique)
npm run dev
# ou
nodemon src/index.js

# 🚀 Mode Production
npm start
# ou
node src/index.js

# 🔧 Mode Debug
npm run debug
# ou
node --inspect src/index.js
```

#### **Tests Backend**
```bash
# Tests unitaires
npm test

# Tests avec couverture
npm run test:coverage

# Tests d'intégration
npm run test:integration

# Tests E2E
npm run test:e2e

# Tests spécifiques
npm test -- --grep "ESG"
```

#### **Scripts Backend Disponibles**
```bash
# Voir tous les scripts disponibles
npm run

# Scripts personnalisés
npm run lint          # Vérification du code
npm run format        # Formatage du code
npm run seed:admin    # Créer admin par défaut
npm run migrate       # Migration base de données
npm run backup        # Sauvegarde données
```

---

### 🏢 **3. Interface d'Administration**

#### **Installation Interface Admin Web**
```bash
# Aller dans le répertoire admin-web
cd admin-web

# Installer les dépendances
npm install

# Configuration environnement
cp .env.example .env
# Éditer .env avec les URLs de l'API
```

#### **Compilation et Exécution Admin**
```bash
# 🚀 Mode Développement
npm run dev
# URL : http://localhost:3001

# 🌐 Build Production
npm run build
# Sortie : dist/

# 🚀 Mode Production
npm run start

# 📦 Build et Deploy
npm run build && npm run start
```

#### **Tests Interface Admin**
```bash
# Tests unitaires
npm test

# Tests E2E
npm run test:e2e

# Tests de composants
npm run test:components
```

---

## 🔄 Exécution Complète (Tous les Composants)

### 🚀 **Mode Développement Complet**

#### **Terminal 1 : Backend**
```bash
cd FINTRACE_GREEN/backend
npm run dev
# Backend démarré sur http://localhost:3000
```

#### **Terminal 2 : Frontend Flutter**
```bash
cd FINTRACE_GREEN
flutter run -d chrome --web-port=3000
# Frontend démarré sur http://localhost:3000
```

#### **Terminal 3 : Interface Admin**
```bash
cd FINTRACE_GREEN/admin-web
npm run dev
# Admin démarré sur http://localhost:3001
```

#### **Terminal 4 : Firebase Emulator (Optionnel)**
```bash
firebase emulators:start
# Firebase émulateur sur http://localhost:4000
```

### 🌐 **Accès aux Services**

| Service | URL | Port | Description |
|---------|-----|------|-------------|
| **Frontend Flutter** | http://localhost:3000 | 3000 | Application principale |
| **Backend API** | http://localhost:3000 | 3000 | API REST |
| **Interface Admin** | http://localhost:3001 | 3001 | Panneau d'administration |
| **Health Check** | http://localhost:3000/api/health | 3000 | Status API |
| **Firebase Emulator** | http://localhost:4000 | 4000 | Émulateur Firebase |

---

## 📦 Scripts de Déploiement Automatisé

### 🚀 **Script de Build Complet**

#### **build-all.sh (Linux/macOS)**
```bash
#!/bin/bash

echo "🚀 Build complet FinTrace Green..."

# 1. Build Frontend Flutter
echo "📱 Build Flutter Web..."
cd FINTRACE_GREEN
flutter build web --release

# 2. Build Backend
echo "🛠️ Build Backend..."
cd backend
npm install
npm run build

# 3. Build Interface Admin
echo "🏢 Build Interface Admin..."
cd ../admin-web
npm install
npm run build

# 4. Tests complets
echo "🧪 Tests complets..."
cd ..
flutter test
cd backend && npm test
cd ../admin-web && npm test

echo "✅ Build complet terminé !"
```

#### **build-all.bat (Windows)**
```batch
@echo off
echo 🚀 Build complet FinTrace Green...

REM 1. Build Frontend Flutter
echo 📱 Build Flutter Web...
cd FINTRACE_GREEN
flutter build web --release

REM 2. Build Backend
echo 🛠️ Build Backend...
cd backend
npm install
npm run build

REM 3. Build Interface Admin
echo 🏢 Build Interface Admin...
cd ..\admin-web
npm install
npm run build

REM 4. Tests complets
echo 🧪 Tests complets...
cd ..
flutter test
cd backend && npm test
cd ..\admin-web && npm test

echo ✅ Build complet terminé !
pause
```

### 🔄 **Script de Démarrage Complet**

#### **start-all.sh (Linux/macOS)**
```bash
#!/bin/bash

echo "🚀 Démarrage complet FinTrace Green..."

# Démarrer Backend
echo "🛠️ Démarrage Backend..."
cd backend
npm run dev &
BACKEND_PID=$!

# Attendre 5 secondes
sleep 5

# Démarrer Frontend Flutter
echo "📱 Démarrage Frontend..."
cd ..
flutter run -d chrome --web-port=3000 &
FLUTTER_PID=$!

# Attendre 10 secondes
sleep 10

# Démarrer Interface Admin
echo "🏢 Démarrage Interface Admin..."
cd admin-web
npm run dev &
ADMIN_PID=$!

echo "✅ Tous les services démarrés !"
echo "📱 Frontend : http://localhost:3000"
echo "🛠️ Backend : http://localhost:3000"
echo "🏢 Admin : http://localhost:3001"

# Attendre Ctrl+C pour arrêter
trap "kill $BACKEND_PID $FLUTTER_PID $ADMIN_PID" EXIT
wait
```

---

## 🔧 Configuration Avancée

### 🌐 **Configuration Firebase**

#### **Installation Firebase CLI**
```bash
# Installer Firebase CLI
npm install -g firebase-tools

# Authentification
firebase login

# Initialiser Firebase
firebase init

# Démarrer émulateur
firebase emulators:start
```

#### **Configuration Firestore**
```bash
# Déployer règles Firestore
firebase deploy --only firestore:rules

# Déployer indexes
firebase deploy --only firestore:indexes

# Exporter données
firebase firestore:export --out=backup/
```

### 📱 **Configuration Mobile Money**

#### **Test des APIs Mobile Money**
```bash
# Test Orange Money
curl -X POST http://localhost:3000/api/mobile-money/orange/balance \
  -H "Content-Type: application/json" \
  -d '{"phoneNumber": "07XXXXXXXX"}'

# Test MTN Money
curl -X POST http://localhost:3000/api/mobile-money/mtn/balance \
  -H "Content-Type: application/json" \
  -d '{"phoneNumber": "04XXXXXXXX"}'

# Test Moov Money
curl -X POST http://localhost:3000/api/mobile-money/moov/balance \
  -H "Content-Type: application/json" \
  -d '{"phoneNumber": "01XXXXXXXX"}'
```

---

## 🧪 Tests et Validation

### 📋 **Checklist de Tests**

#### **Frontend Flutter**
```bash
# ✅ Tests unitaires
flutter test

# ✅ Tests widgets
flutter test test/widget_test.dart

# ✅ Tests d'intégration
flutter test integration_test/

# ✅ Performance
flutter test --performance

# ✅ Accessibilité
flutter test --accessibility
```

#### **Backend Node.js**
```bash
# ✅ Tests unitaires
npm test

# ✅ Tests d'intégration
npm run test:integration

# ✅ Tests E2E
npm run test:e2e

# ✅ Tests de charge
npm run test:load

# ✅ Tests de sécurité
npm run test:security
```

#### **Interface Admin**
```bash
# ✅ Tests unitaires
npm test

# ✅ Tests de composants
npm run test:components

# ✅ Tests E2E
npm run test:e2e

# ✅ Tests d'accessibilité
npm run test:a11y
```

---

## 🚀 Déploiement Production

### 📦 **Build Production Complet**

```bash
# 1. Nettoyer les builds précédents
flutter clean
cd backend && rm -rf node_modules dist
cd ../admin-web && rm -rf node_modules dist

# 2. Build Frontend Production
cd ..
flutter build web --release --no-tree-shake-icons

# 3. Build Backend Production
cd backend
npm ci --only=production
npm run build

# 4. Build Admin Production
cd ../admin-web
npm ci --only=production
npm run build

# 5. Tests finaux
cd ..
flutter test
cd backend && npm test
cd ../admin-web && npm test
```

### 🌐 **Déploiement Web**

#### **Déploiement sur Firebase Hosting**
```bash
# Configurer Firebase Hosting
firebase init hosting

# Déployer
firebase deploy --only hosting

# Déploiement avec prévisualisation
firebase hosting:channel:deploy preview
```

#### **Déploiement sur Vercel**
```bash
# Installer Vercel CLI
npm i -g vercel

# Déployer
vercel --prod

# Déployer avec alias
vercel --prod --alias fintrace-green.vercel.app
```

---

## 🐛 Dépannage Commun

### 📱 **Problèmes Flutter**

#### **Erreur : "flutter command not found"**
```bash
# Ajouter Flutter au PATH
export PATH="$PATH:/path/to/flutter/bin"
# Sur Windows : Ajouter au PATH système
```

#### **Erreur : "Unable to locate Android SDK"**
```bash
# Configurer Android SDK
flutter doctor --android-licenses
flutter config --android-studio-dir /path/to/android-studio
```

#### **Erreur : "Web build failed"**
```bash
# Nettoyer et réessayer
flutter clean
flutter pub get
flutter build web --release
```

### 🛠️ **Problèmes Backend**

#### **Erreur : "NODE_ENV not set"**
```bash
# Créer fichier .env
echo "NODE_ENV=development" > .env
echo "PORT=3000" >> .env
```

#### **Erreur : "Firebase credentials missing"**
```bash
# Copier serviceAccountKey.json
cp serviceAccountKey.json.example serviceAccountKey.json
# Configurer les variables Firebase dans .env
```

#### **Erreur : "Port already in use"**
```bash
# Tuer le processus sur le port
netstat -ano | findstr :3000  # Windows
lsof -ti:3000 | xargs kill -9  # Linux/macOS
```

---

## 📊 Monitoring et Logs

### 📈 **Monitoring en Temps Réel**

#### **Backend Logs**
```bash
# Voir les logs en temps réel
tail -f backend/logs/app.log

# Logs avec niveau debug
DEBUG=* npm run dev
```

#### **Flutter Logs**
```bash
# Logs de l'application
flutter logs

# Logs spécifiques au device
flutter logs -d chrome
```

#### **Performance Monitoring**
```bash
# Monitoring CPU et mémoire
htop  # Linux/macOS
tasklist  # Windows

# Monitoring réseau
netstat -an | grep :3000
```

---

## 🎯 Résumé des Commandes

### 🚀 **Commandes Essentielles**

| Action | Commande |
|--------|----------|
| **Installer dépendances Flutter** | `flutter pub get` |
| **Build Flutter Web** | `flutter build web --release` |
| **Exécuter Flutter Web** | `flutter run -d chrome --web-port=3000` |
| **Installer dépendances Backend** | `cd backend && npm install` |
| **Exécuter Backend** | `cd backend && npm run dev` |
| **Installer dépendances Admin** | `cd admin-web && npm install` |
| **Exécuter Admin** | `cd admin-web && npm run dev` |
| **Tests Flutter** | `flutter test` |
| **Tests Backend** | `cd backend && npm test` |
| **Build complet** | `./build-all.sh` (Linux/macOS) ou `build-all.bat` (Windows) |
| **Démarrage complet** | `./start-all.sh` (Linux/macOS) |

---

## 🌱 Conclusion

### ✅ **Build Complet Disponible**

Le projet **FinTrace Green** est maintenant compilable et exécutable avec :

1. **📱 Frontend Flutter** : Multi-plateformes (Web, Android, iOS)
2. **🛠️ Backend Node.js** : API REST complète
3. **🏢 Interface Admin** : Dashboard d'administration
4. **🧪 Tests complets** : Unitaires, intégration, E2E
5. **🚀 Scripts automatisés** : Build et déploiement
6. **📊 Monitoring** : Logs et performance

### 🎯 **Prêt pour Production**

- ✅ **Configuration environnementale** complète
- ✅ **Scripts de build** automatisés
- ✅ **Tests de validation** robustes
- ✅ **Monitoring** temps réel
- ✅ **Déploiement** production ready

---

**FinTrace Green est prêt à être compilé et exécuté sur toutes les plateformes !** 🌱💚🚀

---

*Guide de Build Complet - Version 1.0.0-green*  
*17 Mars 2026*  
*Status : 🟢 PRODUCTION READY*
