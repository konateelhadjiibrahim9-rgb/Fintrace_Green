# Checklist Rapide - Publication Play Store

## ✅ Avant de Commencer

- [ ] Compte Google Play Console créé (25$)
- [ ] Accès au projet Firebase `fintracegreen-e803a`
- [ ] Application testée et stable
- [ ] Version Android SDK compatible (minSdk, targetSdk)

## 🔐 Étape 1: Créer le Keystore (Une seule fois)

```powershell
# Exécuter le script
.\scripts\create_keystore.ps1

# OU manuellement
cd android/app
keytool -genkey -v -keystore fintrace-release-key.jks -keyalg RSA -keysize 2048 -validity 10000 -alias fintrace
```

**Fichiers créés:**
- `android/app/fintrace-release-key.jks` ⚠️ **NE PAS PERDRE!**
- `android/key.properties` ⚠️ **NE PAS COMMIT!**

## 🔧 Étape 2: Configurer build.gradle.kts

Vérifier dans `android/app/build.gradle.kts`:
```kotlin
applicationId = "ci.fintrace.green"  // Unique!
versionCode = 1
versionName = "1.0.0"
targetSdk = 35
```

Et la configuration de signature:
```kotlin
signingConfigs {
    create("release") { ... }
}
buildTypes {
    release {
        signingConfig = signingConfigs.getByName("release")
    }
}
```

## 📦 Étape 3: Build AAB

```bash
flutter clean
flutter pub get
flutter build appbundle --release
```

**Résultat:** `build/app/outputs/bundle/release/app-release.aab`

## 🖼️ Étape 4: Préparer les Ressources

### Icône 512x512
- [ ] Fichier: `play_store_assets/icons/ic_launcher_512x512.png`
- [ ] Format PNG, fond transparent

### Feature Graphic 1024x500
- [ ] Fichier: `play_store_assets/feature_graphic/feature_graphic_1024x500.png`
- [ ] Design: Logo + Titre + Tagline

### Screenshots (2-8 images)
- [ ] Dimensions: 1080x1920 ou 1080x2160
- [ ] Format: PNG ou JPEG
- [ ] Contenu:
  - [ ] 1. Welcome/Onboarding
  - [ ] 2. Dashboard principal
  - [ ] 3. Liste transactions
  - [ ] 4. Ajout transaction
  - [ ] 5. Analyses/Budget
  - [ ] 6. Profil/Paramètres

### Fiche Produit
- [ ] **Titre** (50 caractères max): `FinTrace Green - Gestion Financière`
- [ ] **Résumé** (80 caractères max): Voir `play_store_assets/store_listing/short_description.txt`
- [ ] **Description** (4000 caractères max): Voir `play_store_assets/store_listing/full_description.txt`

## 🌐 Étape 5: Politique de Confidentialité

- [ ] Page créée: `web/privacy.html`
- [ ] Déployée sur Firebase Hosting
- [ ] URL accessible: `https://fintracegreen-e803a.web.app/privacy`

## 📤 Étape 6: Upload sur Play Console

### Créer l'Application
1. https://play.google.com/console
2. "Créer une application"
3. Nom: `FinTrace Green`
4. Langue: `Français`
5. Type: `Application`
6. Prix: `Gratuit`

### Configurer la Fiche
- [ ] Titre, résumé, description complets
- [ ] Icône 512x512 uploadée
- [ ] Feature graphic uploadée
- [ ] Screenshots (2-8) uploadés
- [ ] Catégorie: `Finance`
- [ ] Tags: Budget, Mobile Money, Finance
- [ ] Email support: `support@fintrace.ci`
- [ ] Site web: `https://fintracegreen-e803a.web.app`
- [ ] Politique de confidentialité: URL déployée

### Version de l'Application
- [ ] Upload AAB: `app-release.aab`
- [ ] Nom de version: `1.0.0`
- [ ] Notes: Version initiale de FinTrace Green

### Classification
- [ ] Questionnaire complété
- [ ] Cible: 18+
- [ ] Classification: Tout public

## 🚀 Étape 7: Soumettre pour Relecture

- [ ] Tous les champs obligatoires remplis
- [ ] APK/AAB signé avec le bon keystore
- [ ] Testé sur plusieurs appareils
- [ ] Soumis pour relecture

**Temps d'attente:** 1-3 jours ouvrés

## 📊 Post-Publication

- [ ] Surveiller les avis et répondre
- [ ] Analyser les statistiques de téléchargement
- [ ] Préparer les mises à jour

## 🆘 En Cas de Problème

| Problème | Solution |
|----------|----------|
| Package name existe déjà | Changer `applicationId` dans build.gradle.kts |
| Erreur signature | Vérifier key.properties et keystore |
| Rejet politique | Vérifier URL accessible et contenu complet |
| Taille trop grande | Optimiser les assets dans `pubspec.yaml` |

## 📚 Documentation

- Guide complet: `PLAY_STORE_PUBLISHING_GUIDE.md`
- Fiche produit: `play_store_assets/store_listing/`
- Ressources graphiques: `play_store_assets/`

---

**Bon courage pour la publication! 🎉**
