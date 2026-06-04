# 🧪 Guide de Test Firebase Auth

## ✅ État Actuel

### Fichiers Mis à Jour
- ✅ `lib/main.dart` - Initialise Firebase + démarrage avec LoginScreen
- ✅ `lib/presentation/screens/auth/login_screen.dart` - Utilise Firebase Auth via Riverpod
- ✅ `lib/presentation/screens/auth/signup_screen.dart` - Nouvel écran d'inscription créé
- ✅ `lib/core/constants/app_strings.dart` - Ajout de "haveAccount"

### Code Analyze
- ✅ **0 erreurs** - Tout compile correctement

---

## 🧪 Test 1: Vérifier que Firebase initialise correctement

### Étape 1: Lancer l'app sur un appareil
```bash
cd c:\Users\KONATE\Documents\cool\fin_trace
flutter run -v
```

### Étape 2: Regarder les logs
Tu dois voir dans la console:
```
✅ Firebase initialized successfully
```

Si tu vois cette ligne, Firebase fonctionne! ✅

---

## 🧪 Test 2: Créer un nouvel utilisateur

### Étape 1: Sur l'app, clique "S'inscrire"
1. Clique le bouton **"S'inscrire"** sur le LoginScreen
2. Tu vas être redirigé vers le SignupScreen

### Étape 2: Remplis le formulaire
- **Nom complet**: Jean Dupont
- **Email**: jean.dupont@example.com
- **Mot de passe**: Test1234!
- **Confirmer mot de passe**: Test1234!

### Étape 3: Clique "S'inscrire"
1. Tu devrais voir un écran de chargement
2. Si succès → "Inscription réussie! 🎉"
3. Si erreur → Message d'erreur en rouge

### Étape 4: Vérifier sur Firebase Console
1. Va sur https://console.firebase.google.com
2. Sélectionne le projet **appfintrace-4dcdc**
3. Va dans **Authentication** → **Users**
4. Tu devrais voir l'utilisateur `jean.dupont@example.com`

✅ **Succès!**

---

## 🧪 Test 3: Se Connecter

### Étape 1: Retour au LoginScreen
1. Sur le SignupScreen, clique le lien **"Se connecter"**
2. Ou redémarre l'app

### Étape 2: Remplis le formulaire
- **Email**: jean.dupont@example.com
- **Mot de passe**: Test1234!

### Étape 3: Clique "Se connecter"
1. Tu devrais voir un écran de chargement
2. Si succès → Devrait rediriger vers HomeScreen
3. Si erreur → Message d'erreur

✅ **Succès!**

---

## 🧪 Test 4: Erreurs Testables

### Tester un email invalide
**Formulaire:**
- Email: `invalid-email`
- Mot de passe: Test1234!

**Résultat attendu:** "Email invalide"

---

### Tester un mot de passe trop faible
**Signup:**
- Nom: Test User
- Email: test@example.com
- Mot de passe: 123 (trop court)

**Résultat attendu:** "Le mot de passe doit avoir au moins 8 caractères"

---

### Tester un email déjà utilisé
**Signup (2e fois avec même email):**
- Email: jean.dupont@example.com (utilisé plus haut)

**Résultat attendu:** "Cet email est déjà utilisé"

---

### Tester une mauvaise connexion
**Login:**
- Email: jean.dupont@example.com
- Mot de passe: MauvaisMdp123

**Résultat attendu:** "Mot de passe incorrect"

---

## 📊 Vérification Firebase Console

### User Management
```
Firebase Console → appfintrace-4dcdc → Authentication → Users
```
- Tu devrais voir tous les utilisateurs créés
- Chaque utilisateur a un UID unique
- Date de création visible

### Event Tracking (Analytics)
```
Firebase Console → appfintrace-4dcdc → Analytics → Events
```
- Événements de connexion
- Événements d'inscription

---

## 🚀 Prochaines Étapes

### Quand tout fonctionne:

1. **Ajouter Auth Guard** (Redirection automatique)
   - Si utilisateur connecté → Aller à HomeScreen
   - Si non connecté → Rester sur LoginScreen

2. **Ajouter Logout** dans HomeScreen
   - Bouton "Se déconnecter" dans le profil
   - Revenir à LoginScreen

3. **Sauvegarder les Transactions** dans Firestore
   - Au lieu de SharedPreferences
   - Synchroniser entre appareils

4. **Upload Profile Image** vers Firebase Storage
   - Photo de profil
   - Stockage sécurisé

---

## 🐛 Dépannage Rapide

### L'app se crash au démarrage
- Vérify que `firebase_options.dart` a les bonnes clés
- Essaye `flutter clean && flutter pub get`

### Firebase dit "project not found"
- Vérify que le Project ID dans `firebase_options.dart` est correct
- Va sur https://console.firebase.google.com pour confirmer

### L'inscription ne fonctionne pas
- Regarde la console pour le message d'erreur exact
- Vérify que Authentication est activée dans Firebase

### "Cannot connect to Firebase"
- Vérify la connexion internet
- Essaye de relancer l'app
- Vérify que le projet Firebase existe

---

## 📱 Tester sur Différents Appareils

### Sur Android Emulator
```bash
flutter emulators
# Puis sélectionne un emulator
flutter run -d <emulator-id>
```

### Sur Android Device
```bash
flutter devices
# Puis
flutter run -d <device-id>
```

### Sur iOS (si disponible)
```bash
flutter run -d <ios-device>
```

---

## ✅ Checklist Final

- [ ] Firebase initialise correctement ✅
- [ ] Inscription fonctionne ✅
- [ ] Connexion fonctionne ✅
- [ ] Utilisateur visible sur Firebase Console ✅
- [ ] Messages d'erreur affichés ✅
- [ ] Pas de crash ✅
- [ ] Code compile sans erreur ✅

---

**Bravo!** 🎉 Firebase Auth est prêt! À toi de tester! 💪
