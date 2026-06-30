# Plan d'Implémentation Cloud Messaging (FCM) - FinTrace Green

**Date**: 30 Juin 2026  
**Projet**: FinTrace Green  
**Projet Firebase**: fintrace-green-pro  
**Objectif**: Implémenter les notifications push pour les transactions

---

## Vue d'Ensemble

Architecture FCM pour FinTrace Green:
```
┌─────────────────┐
│  Flutter App    │ ← firebase_messaging (Client)
│  (Mobile/Web)   │
└────────┬────────┘
         │
         │ 1. Demande permissions
         │ 2. Capture FCM Token
         │ 3. Envoi Token au backend
         ↓
┌─────────────────────────────────────┐
│  Backend Node.js                    │
│  - Stocke FCM Token dans users      │
│  - Envoie notifications via FCM     │
│  - firebase-admin SDK               │
└────────┬────────────────────────────┘
         │
         │ 4. Notification push après validation transaction
         ↓
┌─────────────────────────────────────┐
│  Firebase Cloud Messaging (FCM)     │
│  - Serveur de notifications          │
│  - Gestion des tokens               │
└────────┬────────────────────────────┘
         │
         │ 5. Notification reçue
         ↓
┌─────────────────┐
│  Flutter App    │ ← Affichage foreground/background
│  (Mobile/Web)   │
└─────────────────┘
```

---

## Phase 1: Configuration FCM Console Firebase

### 1.1 Activer Cloud Messaging
**Action**: Activer Cloud Messaging dans la console Firebase
- URL: https://console.firebase.google.com/project/fintrace-green-pro/project/settings/cloudmessaging
- Statut: ⏳ À faire par l'utilisateur

### 1.2 Récupérer les Clés Nécessaires
**Clés requises**:
- Server Key (Legacy) - Optionnel, pour compatibilité
- Sender ID - Déjà configuré dans firebase_options.dart (342190240660)
- Project ID - Déjà configuré (fintrace-green-pro)

**Statut**: ⏳ À faire par l'utilisateur

---

## Phase 2: Configuration Backend Node.js

### 2.1 Vérifier Initialisation Firebase Admin
**Fichier**: `backend/src/config/firebase.js`

**Action**: Vérifier que Firebase Admin SDK est initialisé avec FCM
```javascript
const admin = require('firebase-admin');
const serviceAccount = require('./serviceAccountKey.json');

admin.initializeApp({
  credential: admin.credential.cert(serviceAccount),
  projectId: 'fintrace-green-pro'
});

// Instance FCM
const messaging = admin.messaging();
```

**Statut**: ✅ Déjà initialisé (firebase-admin inclut FCM)

### 2.2 Créer Service de Notification Push
**Fichier**: `backend/src/services/fcm.service.js` (Nouveau)

**Fonctionnalités**:
- `sendNotificationToUser(userId, title, body, data)` - Envoyer notification à un utilisateur
- `sendTransactionNotification(userId, transaction)` - Notification transaction personnalisée
- `sendBulkNotifications(userIds, title, body, data)` - Notifications groupées

**Structure**:
```javascript
const { getDb } = require('../config/firebase');
const admin = require('firebase-admin');

class FCMService {
  async sendNotificationToUser(userId, title, body, data = {}) {
    // 1. Récupérer le FCM token de l'utilisateur
    // 2. Envoyer la notification via admin.messaging()
    // 3. Gérer les erreurs (token invalide, etc.)
  }

  async sendTransactionNotification(userId, transaction) {
    // Notification personnalisée: 'Transaction réussie : [Montant] validé'
  }
}
```

**Statut**: ⏳ À implémenter

### 2.3 Mettre à Jour Collection Users
**Champ à ajouter**: `fcmToken` - Token FCM de l'appareil

**Structure**:
```javascript
{
  email: "user@example.com",
  profile: { ... },
  fcmToken: "string", // Nouveau champ
  // ... autres champs
}
```

**Statut**: ⏳ À documenter

---

## Phase 3: Logique Transactionnelle avec Notifications

### 3.1 Intégrer Notification après Validation Transaction
**Fichier**: `backend/src/services/transaction.service.js`

**Action**: Ajouter appel à FCMService après création de transaction
```javascript
async createTransaction(transactionData) {
  // 1. Créer la transaction
  const transaction = await db.collection('transactions').add(transactionData);
  
  // 2. Envoyer notification push
  await fcmService.sendTransactionNotification(
    transactionData.userId,
    transaction
  );
  
  return transaction;
}
```

**Statut**: ⏳ À implémenter

### 3.2 Message Personnalisé
**Format**: `Transaction réussie : [Montant] FCFA validé`

**Exemples**:
- `Transaction réussie : 5 000 FCFA validé`
- `Transaction réussie : 10 500 FCFA validé`

**Statut**: ⏳ À implémenter

---

## Phase 4: Configuration Flutter firebase_messaging

### 4.1 Ajouter Dépendance
**Fichier**: `pubspec.yaml`

**Dépendance**:
```yaml
dependencies:
  firebase_messaging: ^15.0.0
  flutter_local_notifications: ^17.0.0 # Pour affichage foreground
```

**Statut**: ⏳ À ajouter

### 4.2 Créer Service FCM Flutter
**Fichier**: `lib/data/services/fcm_service.dart` (Nouveau)

**Fonctionnalités**:
- `initializeFCM()` - Initialiser FCM
- `requestPermissions()` - Demander permissions
- `getToken()` - Capturer le FCM token
- `sendTokenToBackend()` - Envoyer token au backend
- `setupMessageHandlers()` - Configurer handlers foreground/background

**Statut**: ⏳ À implémenter

### 4.3 Demande Permissions au Démarrage
**Fichier**: `lib/main.dart` ou `lib/app.dart`

**Action**: Appeler `requestPermissions()` au démarrage de l'app
```dart
void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp();
  await fcmService.requestPermissions();
  await fcmService.initializeFCM();
  runApp(MyApp());
}
```

**Statut**: ⏳ À implémenter

### 4.4 Capture et Envoi FCM Token
**Action**:
1. Capturer le token via `FirebaseMessaging.instance.getToken()`
2. Envoyer au backend via API `/api/users/fcm-token`
3. Stocker dans `users/{uid}/fcmToken`

**Endpoint Backend à créer**: `POST /api/users/fcm-token`

**Statut**: ⏳ À implémenter

### 4.5 Affichage Notifications

#### Foreground (App Ouverte)
**Action**: Utiliser `flutter_local_notifications` pour afficher
```dart
FirebaseMessaging.onMessage.listen((RemoteMessage message) {
  // Afficher notification locale
  flutterLocalNotificationsPlugin.show(
    notificationId,
    message.notification?.title,
    message.notification?.body,
    platformChannelSpecifics,
  );
});
```

**Statut**: ⏳ À implémenter

#### Background (App Fermée)
**Action**: Configurer `onBackgroundMessage` handler
```dart
FirebaseMessaging.onBackgroundMessage(_firebaseMessagingBackgroundHandler);
```

**Statut**: ⏳ À implémenter

---

## Phase 5: Sécurité

### 5.1 Validation des Messages
**Règles**:
- ✅ Seul le backend peut envoyer des notifications (via Admin SDK)
- ✅ Les notifications sont envoyées uniquement après validation transaction
- ✅ Le FCM token est stocké côté serveur et non exposé au client
- ✅ Les notifications sont ciblées par userId (pas de broadcast)

### 5.2 Gestion des Tokens Invalides
**Action**: Gérer les erreurs FCM (token invalide, utilisateur désinstallé)
```javascript
try {
  await messaging.send(message);
} catch (error) {
  if (error.code === 'messaging/registration-token-not-registered') {
    // Supprimer le token invalide de la base de données
    await db.collection('users').doc(userId).update({ fcmToken: null });
  }
}
```

**Statut**: ⏳ À implémenter

### 5.3 Rate Limiting
**Action**: Limiter le nombre de notifications par utilisateur
- Maximum: 10 notifications/heure par utilisateur
- Implémentation via middleware ou service

**Statut**: ⏳ À implémenter

---

## Phase 6: Tests et Validation

### 6.1 Tests Backend
**Fichier**: `backend/tests/fcm.test.js` (Nouveau)

**Tests**:
- Envoi notification avec token valide
- Envoi notification avec token invalide
- Notification transaction personnalisée
- Gestion des erreurs

**Statut**: ⏳ À créer

### 6.2 Tests Flutter
**Tests**:
- Demande permissions
- Capture token
- Envoi token au backend
- Réception notification foreground
- Réception notification background

**Statut**: ⏳ À créer

### 6.3 Tests Intégration
**Scénario**:
1. User ouvre l'app Flutter
2. Permissions accordées
3. Token capturé et envoyé au backend
4. User crée une transaction
5. Notification reçue sur l'appareil

**Statut**: ⏳ À tester

---

## Phase 7: Documentation

### 7.1 Rapport Configuration FCM
**Fichier**: `FCM_CONFIGURATION_REPORT.md` (Nouveau)

**Contenu**:
- Configuration FCM console Firebase
- Configuration backend Node.js
- Configuration Flutter
- Tests de validation
- Sécurité

**Statut**: ⏳ À générer

---

## Ordre d'Implémentation

### Étape 1: Backend (Priorité)
1. ✅ Vérifier initialisation Firebase Admin
2. ⏳ Créer service FCM (`backend/src/services/fcm.service.js`)
3. ⏳ Créer endpoint pour stocker FCM token (`POST /api/users/fcm-token`)
4. ⏳ Intégrer notification dans transaction service
5. ⏳ Créer tests backend

### Étape 2: Flutter
6. ⏳ Ajouter dépendances firebase_messaging et flutter_local_notifications
7. ⏳ Créer service FCM Flutter (`lib/data/services/fcm_service.dart`)
8. ⏳ Implémenter demande permissions
9. ⏳ Implémenter capture et envoi token
10. ⏳ Implémenter affichage notifications foreground/background
11. ⏳ Créer tests Flutter

### Étape 3: Sécurité et Documentation
12. ⏳ Implémenter gestion tokens invalides
13. ⏳ Implémenter rate limiting
14. ⏳ Générer rapport configuration FCM

---

## Fichiers à Créer/Modifier

### Backend
- ✅ `backend/src/config/firebase.js` - Vérifier initialisation
- ⏳ `backend/src/services/fcm.service.js` - Nouveau
- ⏳ `backend/src/routes/users.routes.js` - Ajouter endpoint FCM token
- ⏳ `backend/src/controllers/users.controller.js` - Ajouter handler FCM token
- ⏳ `backend/src/services/transaction.service.js` - Intégrer notification
- ⏳ `backend/tests/fcm.test.js` - Nouveau

### Flutter
- ⏳ `pubspec.yaml` - Ajouter dépendances
- ⏳ `lib/data/services/fcm_service.dart` - Nouveau
- ⏳ `lib/main.dart` - Initialiser FCM
- ⏳ `android/app/src/main/AndroidManifest.xml` - Configurer permissions
- ⏳ `ios/Runner/Info.plist` - Configurer permissions (iOS)

### Documentation
- ⏳ `FCM_CONFIGURATION_REPORT.md` - Nouveau
- ⏳ `FCM_IMPLEMENTATION_PLAN.md` - Ce fichier

---

## Prérequis Utilisateur

### Console Firebase
- [ ] Activer Cloud Messaging
- [ ] Récupérer Server Key (optionnel)
- [ ] Vérifier Sender ID (342190240660)

### Backend
- [ ] Service account key valide (`serviceAccountKey.json`)
- [ ] Firebase Admin SDK installé (`firebase-admin`)

### Flutter
- [ ] Firebase configuré (`firebase_options.dart`)
- [ ] Permissions Android configurées
- [ ] Permissions iOS configurées

---

## Risques et Mitigations

### Risque 1: Token FCM Expiré
**Mitigation**: Gérer les erreurs FCM et supprimer les tokens invalides

### Risque 2: Notifications Non Reçues
**Mitigation**: Implémenter retry mechanism et logs détaillés

### Risque 3: Permissions Refusées
**Mitigation**: Afficher message explicite demandant d'activer les notifications

### Risque 4: Spam Notifications
**Mitigation**: Rate limiting et opt-in utilisateur

---

## Critères de Succès

- ✅ Backend peut envoyer des notifications via FCM
- ✅ Flutter capture et envoie le FCM token au backend
- ✅ Notifications reçues en mode foreground
- ✅ Notifications reçues en mode background
- ✅ Message personnalisé: 'Transaction réussie : [Montant] validé'
- ✅ Sécurité: Seul le backend envoie des notifications
- ✅ Tests backend passés
- ✅ Tests Flutter passés

---

**Plan d'implémentation généré par Devin**  
**FinTrace Green - Projet FinTech Ivoirien**  
**Projet Firebase**: fintrace-green-pro
