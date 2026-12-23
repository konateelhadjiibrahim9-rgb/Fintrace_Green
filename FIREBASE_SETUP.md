# 🔥 Configuration Firebase pour FinTrace

## 📋 Table des matières
1. [Créer un projet Firebase](#créer-un-projet-firebase)
2. [Configurer Android](#configurer-android)
3. [Configurer iOS](#configurer-ios)
4. [Ajouter les clés](#ajouter-les-clés-firebase)
5. [Initialiser Firebase dans l'app](#initialiser-firebase)
6. [Tester la connexion](#tester-la-connexion)

---

## 1️⃣ Créer un Projet Firebase

### Étape 1: Accéder à Firebase Console
1. Va sur https://console.firebase.google.com
2. Clique sur **"Ajouter un projet"**
3. Nomme ton projet: **`fintrace`** (ou ce que tu veux)
4. Clique sur **"Continuer"**

### Étape 2: Activer Google Analytics (optionnel)
- Tu peux cocher "Activer Google Analytics"
- Clique **"Continuer"**
- Attends quelques secondes...

### Étape 3: Lancer le projet
Ton projet Firebase est créé! 🎉

---

## 2️⃣ Configurer Android

### Étape 1: Ajouter une app Android

1. Sur la page d'accueil Firebase, clique **"</>"** (Ajouter une app)
2. Sélectionne **"Android"**
3. Remplis les champs:
   - **Nom du package Android**: `com.example.fin_trace`
   - **Surnom de l'app** (optionnel): `FinTrace Android`
   - **Certificat de signature SHA-1**: (voir ci-dessous)

### Étape 2: Obtenir le certificat SHA-1

**Sur Windows (PowerShell):**
```powershell
cd c:\Users\%USERNAME%\.android
dir

# Si le fichier n'existe pas, crée-le d'abord:
keytool -genkey -v -keystore debug.keystore -keyalg RSA -keysize 2048 -validity 10000 -alias android

# Pour obtenir le SHA-1:
keytool -list -v -keystore debug.keystore -alias android -keypass android -storepass android
```

Copie la ligne **`SHA1:`** (sans "SHA1:")

### Étape 3: Télécharger google-services.json

1. Après avoir soumis le SHA-1, clique **"Suivant"**
2. Clique **"Télécharger google-services.json"**
3. Sauvegarde le fichier dans: 
   ```
   c:\Users\KONATE\Documents\cool\fin_trace\android\app\google-services.json
   ```
4. Clique **"Suivant"** → **"Suivant"** → **"Terminer"**

### Étape 4: Vérifier android/build.gradle

Assure-toi que `android/build.gradle` contient:

```gradle
buildscript {
  dependencies {
    // Ajoute cette ligne
    classpath 'com.google.gms:google-services:4.3.15'
  }
}
```

### Étape 5: Vérifier android/app/build.gradle

Assure-toi que `android/app/build.gradle` contient:

```gradle
// En bas du fichier, ajoute:
apply plugin: 'com.google.gms.google-services'
```

---

## 3️⃣ Configurer iOS (optionnel pour maintenant)

1. Clique **"</>"** → **"iOS"**
2. Remplis avec `com.example.finTrace`
3. Télécharge `GoogleService-Info.plist`
4. Ajoute-le à Xcode dans le projet Runner

---

## 4️⃣ Ajouter les Clés Firebase

### Étape 1: Aller dans Paramètres du Projet

1. Clique l'icône **⚙️** (Paramètres) en haut à gauche
2. Clique **"Paramètres du projet"**
3. Va dans l'onglet **"Applications"**

### Étape 2: Copier les Clés Android

Tu vas voir quelque chose comme:
```
API Key: AIzaSyD...
App ID: 1:12345...:android:abc123
Messaging Sender ID: 12345
Project ID: fintrace-project
Storage Bucket: fintrace-project.appspot.com
```

---

## 5️⃣ Initialiser Firebase dans l'App

### Étape 1: Modifier main.dart

```dart
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'data/services/firebase_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  // Initialiser Firebase
  try {
    await FirebaseService().initialize();
  } catch (e) {
    print('Erreur Firebase: $e');
  }
  
  await dotenv.load();
  runApp(const ProviderScope(child: MyApp()));
}
```

### Étape 2: Mettre à Jour firebase_options.dart

Remplace les valeurs placeholder par tes vraies clés:

```dart
static const FirebaseOptions android = FirebaseOptions(
  apiKey: 'AIzaSyD_ta_vraie_cle_ici', // Copie ta vraie clé
  appId: '1:123456789:android:abc123', // Copie ton vrai App ID
  messagingSenderId: '123456789', // Copie ton vrai Sender ID
  projectId: 'fintrace-project', // Copie ton Project ID
  storageBucket: 'fintrace-project.appspot.com',
);
```

---

## 6️⃣ Tester la Connexion

### Étape 1: Activer Authentication

1. Dans Firebase Console, va à **"Authentication"**
2. Clique **"Commencer"**
3. Active **"Email/Mot de passe"**:
   - Clique sur le fournisseur **"Email/Mot de passe"**
   - Active **"Email/Mot de passe"**
   - Clique **"Enregistrer"**

### Étape 2: Activer Firestore

1. Va à **"Firestore Database"**
2. Clique **"Créer une base de données"**
3. Sélectionne **"Démarrer en mode production"**
4. Sélectionne une région proche (ex: Europe)
5. Clique **"Créer"**

### Étape 3: Déployer les règles et index versionnés

Depuis la racine du dépôt, sélectionne le bon projet Firebase et déploie les
règles Firestore, les index composites et les règles Storage versionnés:

```bash
firebase deploy --project <PROJECT_ID> --only firestore:rules,firestore:indexes,storage
```

Le fichier `firebase.json` pointe vers `firestore.rules`,
`firestore.indexes.json` et `storage.rules`. N'utilise pas des règles ouvertes
en mode test en production.

### Étape 4: Lancer l'App

```bash
cd c:\Users\KONATE\Documents\cool\fin_trace
flutter clean
flutter pub get
flutter run
```

Si tout est bon, tu devrais voir **"✅ Firebase initialized successfully"** dans les logs!

---

## 📝 Checklist Firebase

- [ ] Projet Firebase créé
- [ ] App Android ajoutée
- [ ] `google-services.json` téléchargé et placé dans `android/app/`
- [ ] `android/build.gradle` contient `google-services`
- [ ] `android/app/build.gradle` applique `com.google.gms.google-services`
- [ ] Clés copiées dans `firebase_options.dart`
- [ ] Authentication activée (Email/Mot de passe)
- [ ] Firestore Database créée
- [ ] Règles Firestore/Storage et index déployés depuis le dépôt
- [ ] `main.dart` initialise Firebase
- [ ] App se lance sans erreur

---

## 🔍 Dépannage

### Erreur: "google-services.json not found"
→ Place le fichier dans: `android/app/google-services.json`

### Erreur: "Project ID not found"
→ Copie la vraie clé depuis Firebase Console (Paramètres)

### Erreur: "Cannot connect to Firebase"
→ Vérifie que Firestore Database est créée (pas juste Authentication)

### Erreur: "Plugin not found"
```bash
flutter clean
flutter pub get
flutter run
```

---

## 📚 Prochaines Étapes

Après la configuration de base:
1. **Firestore Rules** - Sécuriser les données
2. **User Profiles** - Créer collection `users`
3. **Push Notifications** - Configurer FCM
4. **Analytics** - Tracker les events

---

**Questions?** N'hésite pas à demander! 💪
