# 🛠️ FinTrace - Commandes Build Correctes

**Date:** 23 Janvier 2026  
**Status:** ✅ APK SUCCÈS | ⚠️ iOS À Corriger

---

## ✅ Android APK - SUCCÈS

```
✅ COMPLET!
Commande: flutter build apk --release
Résultat: build/app/outputs/flutter-apk/app-release.apk (55.4MB)
Status:   PRÊT À DISTRIBUER
```

---

## ⚠️ iOS - Commandes Correctes

### ❌ Mauvaise Commande
```bash
flutter build ios --release  # ERREUR: option inexistante
```

### ✅ Bonne Commande

**Option 1: Construire pour Distribution (TestFlight)**
```bash
flutter build ios
```

**Résultat attendu:**
```
✅ build/ios/Release-iphoneos/
   └─ Runner.app (répertoire)
```

---

## 📲 iOS: Trois Options de Distribution

### Option 1: TestFlight (Recommandé pour Beta)

**Avantages:**
- ✅ Facile à partager
- ✅ Gestion testeurs automatique
- ✅ Notifications auto
- ✅ Pas de jailbreak nécessaire
- ✅ Gratuit pour testeurs

**Étapes:**

```bash
# 1. Construire
flutter build ios

# 2. Ouvrir Xcode
open ios/Runner.xcworkspace

# 3. Dans Xcode:
# - Select "Runner" project
# - General tab
# - Build & sign avec Apple ID
# - Product → Archive
# - Distribute App → TestFlight

# 4. Attendre validation Apple (2-4h)
# 5. Inviter testeurs via TestFlight
```

**Temps:** 30-45 minutes (première fois)

---

### Option 2: Ad Hoc Distribution (Fichier IPA)

**Avantages:**
- ✅ Distribution directe
- ✅ Pas de TestFlight
- ✅ Plus rapide

**Étapes:**

```bash
# 1. Construire
flutter build ios

# 2. Créer IPA via Xcode
open ios/Runner.xcworkspace

# 3. Dans Xcode:
# Product → Archive
# Select archive
# Distribute App → Ad Hoc
# Sélectionner device provisioning profile
# Export IPA file

# 4. Partager IPA + .mobileprovision à testeurs
# 5. Testeurs installent via Finder (Mac) ou iTunes (Windows)
```

**Temps:** 20 minutes

---

### Option 3: Développement Direct (Rapide)

```bash
# Construire et installer sur device connecté
flutter run -d ios --release
```

**Temps:** 10 minutes (device only)

---

## 🔧 Script Complet Build Multi-Plateforme

### Créer: `scripts/build-release.sh`

```bash
#!/bin/bash

VERSION="1.0.0"
BUILD_DATE=$(date +"%Y-%m-%d %H:%M:%S")

echo "🚀 FinTrace Multi-Platform Release Build"
echo "=========================================="
echo "Version: $VERSION"
echo "Date: $BUILD_DATE"
echo ""

# Nettoyage
echo "🧹 Cleaning..."
flutter clean
flutter pub get

echo ""
echo "📱 Building APK (Android)..."
flutter build apk --release

if [ -f "build/app/outputs/flutter-apk/app-release.apk" ]; then
    APK_SIZE=$(du -h build/app/outputs/flutter-apk/app-release.apk | cut -f1)
    echo "✅ APK built successfully"
    echo "   📁 Path: build/app/outputs/flutter-apk/app-release.apk"
    echo "   📊 Size: $APK_SIZE"
    
    # Copier dans releases/
    mkdir -p releases
    cp build/app/outputs/flutter-apk/app-release.apk releases/FinTrace-v${VERSION}-Android-${BUILD_DATE// /-}.apk
    echo "   ✅ Copied to releases/"
else
    echo "❌ APK build failed!"
    exit 1
fi

echo ""
echo "🍎 Building iOS..."
flutter build ios

if [ -d "build/ios/Release-iphoneos/Runner.app" ]; then
    echo "✅ iOS app built successfully"
    echo "   📁 Path: build/ios/Release-iphoneos/Runner.app"
    echo ""
    echo "⚠️  Next step: Open Xcode to create IPA"
    echo "   Command: open ios/Runner.xcworkspace"
    echo ""
    echo "   In Xcode:"
    echo "   1. Select 'Runner' project"
    echo "   2. Product → Archive"
    echo "   3. Distribute → TestFlight or Ad Hoc"
else
    echo "⚠️  iOS build may need additional setup"
fi

echo ""
echo "=================================="
echo "✅ Build process complete!"
echo "=================================="
echo ""
echo "Summary:"
echo "  📦 Android APK: build/app/outputs/flutter-apk/app-release.apk"
echo "  🍎 iOS app:     build/ios/Release-iphoneos/Runner.app"
echo ""
echo "Next steps:"
echo "  1. APK: Share directly to testeurs"
echo "  2. iOS: Continue in Xcode for IPA/TestFlight"
```

### Utiliser:

```bash
chmod +x scripts/build-release.sh
./scripts/build-release.sh
```

---

## 📋 SUMMARY: Commandes Correctes

| Platform | Commande | Résultat | Temps |
|----------|----------|----------|-------|
| **Android** | `flutter build apk --release` | APK 55.4MB | 15 min |
| **iOS** | `flutter build ios` | Runner.app | 20 min |
| **iOS IPA** | Via Xcode (voir ci-dessus) | .ipa file | 30 min |
| **iOS TestFlight** | Via Xcode Archive | Upload Apple | 45 min |

---

## ✅ CHECKLIST PRÓXIMO

```
[✅] Android APK construit (55.4MB)
[ ] iOS construit: flutter build ios
[ ] Xcode ouvert: open ios/Runner.xcworkspace
[ ] Décider: TestFlight OU Ad Hoc
[ ] iOS préparé pour distribution

If TestFlight:
  [ ] Archive créée
  [ ] Distributed à TestFlight
  [ ] Validé par Apple
  [ ] Testeurs invités

If Ad Hoc:
  [ ] IPA exportée
  [ ] Partagée aux testeurs
  [ ] Testeurs ont instructions install
```

---

## 🎯 RECOMMANDATION

**Pour testeurs rapides:**
```
✅ Android: Utiliser APK (facile)
✅ iOS: Utiliser TestFlight (officiel Apple)
```

**Démarrer avec Android d'abord** (déjà prêt!), puis iOS après.

---

**Besoin d'aide avec TestFlight ou Xcode?** Demandez!
