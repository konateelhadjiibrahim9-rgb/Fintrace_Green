# Configuration Firebase Actuelle - FinTrace Green

**Date** : 12 Juin 2026  
**Projet** : FinTrace Green  
**Tâche** : Migration Firebase vers nouveau compte konateelhadjiibrahim9@gmail.com

---

## 1. Configuration Firebase Actuelle

### Projet Firebase Actuel
- **Project ID** : `fintracegreen-e803a`
- **Email propriétaire** : konateelhadjiibrahim9@fintracegreen-e803a.iam.gserviceaccount.com
- **Messaging Sender ID** : `977433710599`

### Configuration Flutter (firebase_options.dart)

#### Web
```dart
apiKey: 'AIzaSyB-eL_A_Dkjy-km0th1kAne7YzZPffDLto'
appId: '1:977433710599:web:20792629a00d5eb943daa2'
messagingSenderId: '977433710599'
projectId: 'fintracegreen-e803a'
authDomain: 'fintracegreen-e803a.firebaseapp.com'
storageBucket: 'fintracegreen-e803a.firebasestorage.app'
```

#### Android
```dart
apiKey: 'AIzaSyCIqkFOwS0OJwBZosuJyoY77XN2of_Ozsk'
appId: '1:977433710599:android:689816066905745c43daa2'
messagingSenderId: '977433710599'
projectId: 'fintracegreen-e803a'
storageBucket: 'fintracegreen-e803a.firebasestorage.app'
```

#### iOS
```dart
apiKey: 'AIzaSyBzo983ZFgSrVvBu60p52G5oMpv3aBE1tc'
appId: '1:977433710599:ios:aca0cd6efc2c098a43daa2'
messagingSenderId: '977433710599'
projectId: 'fintracegreen-e803a'
storageBucket: 'fintracegreen-e803a.firebasestorage.app'
iosClientId: '977433710599-s1m6ekgn78k040062svm25lpms9a2s08.apps.googleusercontent.com'
iosBundleId: 'com.example.finTrace'
```

#### macOS
```dart
apiKey: 'AIzaSyBzo983ZFgSrVvBu60p52G5oMpv3aBE1tc'
appId: '1:977433710599:ios:aca0cd6efc2c098a43daa2'
messagingSenderId: '977433710599'
projectId: 'fintracegreen-e803a'
storageBucket: 'fintracegreen-e803a.firebasestorage.app'
iosClientId: '977433710599-s1m6ekgn78k040062svm25lpms9a2s08.apps.googleusercontent.com'
iosBundleId: 'com.example.finTrace'
```

#### Windows
```dart
apiKey: 'AIzaSyB-eL_A_Dkjy-km0th1kAne7YzZPffDLto'
appId: '1:977433710599:web:aa912270d25bcf5b43daa2'
messagingSenderId: '977433710599'
projectId: 'fintracegreen-e803a'
authDomain: 'fintracegreen-e803a.firebaseapp.com'
storageBucket: 'fintracegreen-e803a.firebasestorage.app'
```

### Configuration Backend (.env)

```env
FIREBASE_PROJECT_ID=fintracegreen-e803a
FIREBASE_CLIENT_EMAIL=konateelhadjiibrahim9@fintracegreen-e803a.iam.gserviceaccount.com
FIREBASE_PRIVATE_KEY="-----BEGIN PRIVATE KEY-----\nYOUR_PRIVATE_KEY\n-----END PRIVATE KEY-----"
```

### Configuration Firebase MCP (firebase-mcp.json)

```json
{
  "projects": {
    "fintracegreen": {
      "firebase": {
        "projectId": "fintracegreen-e803a",
        "serviceAccountPath": "/home/konate/development/Fintrace_Green/backend/firebase-service-account.json"
      }
    }
  }
}
```

---

## 2. Collections Firestore

Collections actuelles configurées dans Firestore :
- **users** : Collection utilisateurs
- **transactions** : Collection transactions
- **accounts** : Collection comptes bancaires
- **subscriptions** : Collection abonnements
- **mobileMoneyAccounts** : Collection comptes Mobile Money
- **mobileMoneyTransactions** : Collection transactions Mobile Money
- **budgets** : Collection budgets
- **invoices** : Collection factures
- **savings_goals** : Collection objectifs d'épargne
- **recurring_transactions** : Collection transactions récurrentes
- **bills** : Collection factures
- **utilities** : Collection utilitaires
- **aiInsights** : Collection insights IA (Premium)
- **financialPredictions** : Collection prédictions financières (Premium)
- **partners** : Collection partenaires
- **partnerRedemptions** : Collection remboursements partenaires
- **paymentMethods** : Collection méthodes de paiement
- **paymentTransactions** : Collection transactions de paiement
- **cinetpay_transactions** : Collection transactions CinetPay
- **referral_codes** : Collection codes de parrainage
- **referrals** : Collection relations de parrainage
- **pending_payments** : Collection paiements en attente
- **archived_payments** : Collection paiements archivés
- **admins** : Collection administrateurs
- **admin_audit_logs** : Collection logs d'audit admin
- **activity_logs** : Collection logs d'activité

---

## 3. Règles Firestore Actuelles

**Fichier** : `firestore.rules`

**Helper Function** :
```javascript
function isPremiumUser(userId) {
  return get(/databases/$(database)/documents/users/$(userId)).data.isPremium == true;
}
```

**Collections Premium Sécurisées** :
- `aiInsights` : Accès restreint aux utilisateurs Premium
- `financialPredictions` : Accès restreint aux utilisateurs Premium

**Règles Générales** :
- Utilisateurs authentifiés peuvent lire/écrire leurs propres données
- Collections globales avec validation UID
- Collections admin accessibles uniquement via Admin SDK

---

## 4. Méthodes d'Authentification

**Méthodes activées** :
- Email/Password
- Google Sign-In
- Phone Authentication (OTP)

---

## 5. Instructions pour Configuration Nouveau Projet Firebase

### Étape 1 : Créer le nouveau projet Firebase

1. Aller sur https://console.firebase.google.com/
2. Se connecter avec konateelhadjiibrahim9@gmail.com
3. Créer un nouveau projet Firebase
4. Noter le nouveau Project ID

### Étape 2 : Activer les services

**Services à activer** :
- ✅ Authentication (Email/Password, Google, Phone)
- ✅ Firestore Database
- ✅ Storage
- ✅ Cloud Functions (si nécessaire)

### Étape 3 : Générer les clés API

**Pour Flutter** :
1. Aller dans Project Settings > General
2. Ajouter l'application Web
3. Copier les nouvelles configurations Firebase
4. Ajouter l'application Android (package: com.example.finTrace)
5. Ajouter l'application iOS (bundle: com.example.finTrace)
6. Copier les nouvelles configurations pour chaque plateforme

**Pour Backend** :
1. Aller dans Project Settings > Service Accounts
2. Générer une nouvelle clé privée
3. Télécharger le fichier JSON
4. Placer le fichier dans `backend/firebase-service-account.json`

### Étape 4 : Configurer les règles Firestore

1. Copier les règles actuelles de `firestore.rules`
2. Les appliquer sur le nouveau projet Firebase
3. Vérifier que les collections sont correctement sécurisées

### Étape 5 : Configurer l'authentification

1. Activer Email/Password
2. Activer Google Sign-In
3. Activer Phone Authentication
4. Configurer les templates d'emails OTP

---

## 6. Fichiers à Mettre à Jour

Une fois le nouveau projet Firebase configuré, les fichiers suivants devront être mis à jour :

1. **lib/firebase_options.dart** - Remplacer toutes les configurations Firebase
2. **.env** - Mettre à jour les variables d'environnement Firebase
3. **backend/.env** - Mettre à jour les variables Firebase backend
4. **firebase-mcp.json** - Mettre à jour le Project ID
5. **backend/firebase-service-account.json** - Remplacer le fichier de service account
6. **firestore.rules** - Appliquer les règles sur le nouveau projet

---

## 7. Validation

Après la migration, effectuer les tests suivants :

1. **Test Connexion** : Essayer de se connecter avec un compte existant
2. **Test Inscription** : Créer un nouveau compte utilisateur
3. **Test Firestore** : Vérifier que les données sont accessibles
4. **Test Auth** : Vérifier que l'authentification fonctionne
5. **Test Premium** : Vérifier que les fonctionnalités Premium fonctionnent

---

**En attente des nouvelles configurations Firebase du nouveau projet**
