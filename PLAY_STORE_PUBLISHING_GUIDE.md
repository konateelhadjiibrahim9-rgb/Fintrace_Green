# Guide de Publication sur Google Play Store - FinTrace Green

Ce guide explique étape par étape comment publier FinTrace Green sur le Google Play Store.

## 📋 Prérequis

### Comptes et Accès
1. **Compte Google** (Gmail)
2. **Compte Play Console** : https://play.google.com/console
   - Frais d'inscription : 25 USD (paiement unique)
3. **Accès Firebase Console** : https://console.firebase.google.com
   - Projet : `fintracegreen-e803a`

### Outils Installés
- Android Studio (dernière version)
- Flutter SDK (v3.10+)
- Java JDK 17+
- Git

---

## 🚀 Étape 1 : Préparer la Signature de l'Application

Le Google Play Store exige que toutes les applications soient signées numériquement.

### 1.1 Créer un Keystore

```bash
# Générer un nouveau keystore (dans le dossier android/app/)
cd android/app

# Windows (PowerShell)
keytool -genkey -v -keystore fintrace-release-key.jks -keyalg RSA -keysize 2048 -validity 10000 -alias fintrace

# Informations demandées :
# - Mot de passe keystore : [CRÉEZ UN MOT DE PASSE FORT]
# - Nom : FinTrace
# - Unité organisationnelle : Mobile Finance
# - Organisation : FinTrace CI
# - Ville : Abidjan
# - Région : Abidjan
# - Pays : CI
```

### 1.2 Configurer la Signature dans Gradle

Créez/modifiez le fichier `android/key.properties` :

```properties
storePassword=VOTRE_MOT_DE_PASSE_KEYSTORE
keyPassword=VOTRE_MOT_DE_PASSE_KEY
keyAlias=fintrace
storeFile=app/fintrace-release-key.jks
```

⚠️ **IMPORTANT** : Ajoutez `android/key.properties` et `android/app/*.jks` dans `.gitignore` !

### 1.3 Modifier build.gradle.kts pour la Signature

Modifiez `android/app/build.gradle.kts` :

```kotlin
import java.util.Properties
import java.io.FileInputStream

// ...

val keystoreProperties = Properties()
val keystorePropertiesFile = rootProject.file("key.properties")
if (keystorePropertiesFile.exists()) {
    keystoreProperties.load(FileInputStream(keystorePropertiesFile))
}

android {
    // ... existing configuration ...
    
    signingConfigs {
        create("release") {
            keyAlias = keystoreProperties["keyAlias"] as String
            keyPassword = keystoreProperties["keyPassword"] as String
            storeFile = file(keystoreProperties["storeFile"] as String)
            storePassword = keystoreProperties["storePassword"] as String
        }
    }
    
    buildTypes {
        release {
            isMinifyEnabled = true
            isShrinkResources = true
            proguardFiles(
                getDefaultProguardFile("proguard-android-optimize.txt"),
                "proguard-rules.pro"
            )
            signingConfig = signingConfigs.getByName("release")
        }
    }
}
```

---

## 📦 Étape 2 : Générer l'Android App Bundle (AAB)

Le Play Store utilise maintenant le format AAB (Android App Bundle) au lieu de l'APK.

### 2.1 Build du Bundle de Release

```bash
# Depuis le dossier racine du projet
flutter clean
flutter pub get

# Build AAB
flutter build appbundle --release

# Ou avec des options spécifiques
flutter build appbundle --release --build-name=1.0.0 --build-number=1
```

### 2.2 Localiser le Fichier Généré

Le fichier AAB se trouve à :
```
build/app/outputs/bundle/release/app-release.aab
```

Vérifiez sa taille (doit être < 150 Mo pour le Play Store) :
```bash
dir build/app/outputs/bundle/release/app-release.aab
```

---

## 🖼️ Étape 3 : Préparer les Ressources Graphiques

### 3.1 Icône de l'Application (512x512)

Déjà générée avec `flutter_launcher_icons`. Vérifiez dans :
- `android/app/src/main/res/mipmap-xxxhdpi/ic_launcher.png`
- `play_store_assets/icons/ic_launcher_512x512.png` (à créer en 512x512)

### 3.2 Feature Graphic (1024x500)

Créez une bannière promotionnelle avec :
- **Dimensions** : 1024 x 500 pixels
- **Format** : PNG ou JPEG
- **Contenu** : Logo FinTrace + Titre + Tagline
- **Couleurs** : Vert FinTrace (#4CAF50), Blanc, Gris foncé
- **Zone sécurisée** : Texte central dans 800x400 pixels

```
┌─────────────────────────────────────────────────────┐
│                                                     │
│     [Logo]  FinTrace Green                          │
│                                                     │
│     Votre finance, simplifiée                       │
│                                                     │
│              [Mockup téléphone]                     │
│                                                     │
└─────────────────────────────────────────────────────┘
       ↑ Zone sécurisée pour le texte ↑
```

### 3.3 Captures d'Écran (Minimum 2, Maximum 8)

Dimensions recommandées : 1080x1920 ou 1080x2160 (9:16)

Scénarios à capturer :
1. **Welcome Screen** - Onboarding utilisateur
2. **Dashboard** - Vue d'ensemble avec graphiques
3. **Transactions** - Liste des transactions avec filtres
4. **Add Transaction** - Formulaire d'ajout
5. **Analytics** - Graphiques et analyses
6. **Budget** - Suivi de budget
7. **Mobile Money** - Intégration opérateurs
8. **Profile** - Paramètres utilisateur

### 3.4 Vidéo Promotionnelle (Optionnel)

- **Longueur** : 30 secondes - 2 minutes
- **Format** : YouTube ou MP4
- **Contenu** : Démonstration des fonctionnalités principales

---

## 📝 Étape 4 : Fiche Produit (Store Listing)

### 4.1 Informations de Base

| Champ | Valeur | Limites |
|-------|--------|---------|
| **Titre** | FinTrace Green - Gestion Financière | 50 caractères |
| **Résumé** | Gérez vos finances personnelles et mobiles money simplement. Suivi, budget, analyses IA inclus. | 80 caractères |
| **Description** | (Voir `play_store_assets/store_listing/full_description.txt`) | 4000 caractères |

### 4.2 Catégorie et Détails

- **Type d'application** : Application
- **Catégorie** : Finance
- **Sous-catégorie** : Gestion financière personnelle
- **Tags** : Budget, Mobile Money, Finance, Épargne

### 4.3 Informations de Contact

- **Email** : support@fintrace.ci
- **Site web** : https://fintracegreen-e803a.web.app
- **Politique de confidentialité** : https://fintracegreen-e803a.web.app/privacy
- **Conditions d'utilisation** : https://fintracegreen-e803a.web.app/terms

---

## 🔐 Étape 5 : Politique de Confidentialité

Créez une page web pour la politique de confidentialité. Exemple basique :

```html
<!-- web/privacy.html -->
<!DOCTYPE html>
<html lang="fr">
<head>
    <title>Politique de Confidentialité - FinTrace Green</title>
</head>
<body>
    <h1>Politique de Confidentialité</h1>
    <p>Dernière mise à jour : [DATE]</p>
    
    <h2>1. Données collectées</h2>
    <p>FinTrace Green collecte :
    - Informations de compte (email, nom)
    - Données financières (transactions, budgets)
    - Données Mobile Money (optionnel)</p>
    
    <h2>2. Utilisation des données</h2>
    <p>Les données sont utilisées pour :
    - Fournir les services de gestion financière
    - Générer des analyses et rapports
    - Sauvegarder vos informations</p>
    
    <h2>3. Stockage et sécurité</h2>
    <p>Les données sont stockées sur Firebase (Google) avec chiffrement.
    L'accès est limité à l'utilisateur authentifié.</p>
    
    <h2>4. Contact</h2>
    <p>Email : support@fintrace.ci</p>
</body>
</html>
```

Déployez sur Firebase Hosting :
```bash
firebase deploy --only hosting
```

---

## 📤 Étape 6 : Upload sur Play Console

### 6.1 Créer une Nouvelle Application

1. Connectez-vous à https://play.google.com/console
2. Cliquez sur **"Créer une application"**
3. Sélectionnez **"Application par défaut"**
4. Remplissez :
   - Nom : `FinTrace Green`
   - Langue par défaut : `Français`
   - Type : `Application`
   - Prix : `Gratuit`
5. Acceptez les déclarations

### 6.2 Configuration du Tableau de Bord

Dans le menu de gauche, complétez :

#### 📊 Vue d'ensemble de la version
1. Cliquez sur **"Tester > Versions internes"** (ou Production)
2. Cliquez **"Créer une version"**
3. Upload le fichier AAB : `app-release.aab`
4. Nom de la version : `1.0.0`
5. Notes de version : Version initiale de FinTrace Green

#### 🖼️ Fiches produit
1. **Langue** : Ajoutez le Français (fr-FR)
2. **Titre** : FinTrace Green - Gestion Financière
3. **Description courte** : (voir section 4.1)
4. **Description complète** : (voir section 4.1)
5. **Icône** : Upload 512x512 PNG
6. **Captures d'écran** : Upload 2-8 screenshots
7. **Feature graphic** : Upload 1024x500 PNG
8. **Video promo** : (optionnel) Lien YouTube

#### ⚙️ Configuration de l'application
1. **Catégorie** : Finance
2. **Tags** : Budget, Mobile Money, Finance personnelle
3. **Coordonnées** : Email support + Site web
4. **Politique de confidentialité** : URL

#### 📋 Classification de l'application
1. Répondez au questionnaire de classification de contenu
2. Cochez : Gestion financière, aucun contenu sensible
3. Indiquez : Cible 18+, pas d'achats intégrés (ou indiquez-les si présents)

#### 📦 Fichiers de l'application
1. Vérifiez les signatures
2. Confirmez le package name : `ci.fintrace.green`
3. Vérifiez la compatibilité des appareils

---

## ✅ Étape 7 : Vérifications Finales

### Checklist avant publication :

- [ ] Application testée sur plusieurs appareils Android
- [ ] Pas de crashs ni de bugs critiques
- [ ] Permissions justifiées (INTERNET, CAMERA pour reçus)
- [ ] Performance optimale (démarrage < 3s)
- [ ] Contenu localisé en français
- [ ] Politique de confidentialité en ligne
- [ ] Support email fonctionnel
- [ ] Icônes et captures d'écran de haute qualité

---

## 🚀 Étape 8 : Lancer la Publication

### 8.1 Choix du Type de Publication

| Type | Description | Quand l'utiliser |
|------|-------------|------------------|
| **Interne** | Test avec < 100 utilisateurs internes | Premiers tests |
| **Close** | Test avec groupes spécifiques via liens | Beta testing |
| **Open** | Test ouvert à tous (avant production) | Pré-lancement |
| **Production** | Disponible pour tout le monde | Lancement officiel |

### 8.2 Processus de Relecture

1. Soumettez pour relecture
2. Temps d'attente typique : 1-3 jours ouvrés
3. Google vérifie :
   - Conformité aux politiques
   - Fonctionnalité de l'application
   - Exactitude de la fiche produit
   - Sécurité et confidentialité

### 8.3 Suivi après Publication

- Surveillez les **avis et notes**
- Répondez aux **commentaires**
- Analysez les **statistiques de téléchargement**
- Préparez des **mises à jour** régulières

---

## 📊 Étape 9 : Post-Publication (Maintenance)

### 9.1 Mises à Jour

Pour publier une mise à jour :

```bash
# Incrémenter versionCode dans build.gradle.kts
versionCode = 2
versionName = "1.0.1"

# Build nouvelle version
flutter build appbundle --release

# Upload nouvelle version dans Play Console
```

### 9.2 Répondre aux Avis

- Répondez rapidement aux critiques constructives
- Merci pour les avis positifs
- Corrigez les bugs signalés

### 9.3 Promouvoir l'Application

- Partagez sur les réseaux sociaux
- Créez un site web de présentation
- Utilisez Google Ads (optionnel)
- Partenariats avec influenceurs financiers

---

## 🆘 Dépannage

### Erreur "Package name exists"
Le package name `ci.fintrace.green` est déjà utilisé. Changez-le dans `android/app/build.gradle.kts` :
```kotlin
applicationId = "ci.fintrace.green.[unique-suffix]"
```

### Erreur de Signature
Assurez-vous d'utiliser le même keystore pour toutes les versions :
```bash
# Vérifier la signature
jarsigner -verify -verbose -certs build/app/outputs/bundle/release/app-release.aab
```

### Rejet pour Politique de Confidentialité
- Assurez-vous que l'URL est accessible publiquement
- La politique doit mentionner Firebase/Google
- Ajoutez une section "Données financières"

### Taille de l'AAB trop grande
- Vérifiez les assets inutiles dans `pubspec.yaml`
- Utilisez `flutter build appbundle --analyze-size`
- Compresser les images dans `assets/`

---

## 📞 Ressources

- [Documentation Play Console](https://support.google.com/googleplay/android-developer)
- [Guide Flutter Release](https://docs.flutter.dev/deployment/android)
- [Android App Bundle](https://developer.android.com/guide/app-bundle)
- [Politiques Play Store](https://play.google.com/about/developer-content-policy/)

---

**Bonne publication ! 🎉**
