# 📱 ARCHITECTURE - Système de Notifications Push (FCM)

**Version** : 1.0.0  
**Date** : 5 Juin 2026  
**Projet** : FinTrace Green  
**Service** : Firebase Cloud Messaging (FCM)

---

## 📊 VUE D'ENSEMBLE

```
┌─────────────────────────────────────────────────────────────────┐
│              ARCHITECTURE NOTIFICATIONS PUSH                   │
├─────────────────────────────────────────────────────────────────┤
│                                                                 │
│  ┌──────────────┐    ┌──────────────┐    ┌──────────────┐     │
│  │   Backend    │    │   Firebase   │    │   Flutter    │     │
│  │   Node.js    │───►│     FCM      │───►│   Client     │     │
│  │              │    │              │    │              │     │
│  │  PushService │    │  Cloud Msg   │    │  Notification│     │
│  └──────────────┘    └──────────────┘    └──────────────┘     │
│         │                  │                  │                │
│         │                  │                  │                │
│         ▼                  ▼                  ▼                │
│  ┌──────────────┐    ┌──────────────┐    ┌──────────────┐     │
│  │   Firestore  │    │   Token      │    │   UI         │     │
│  │   users      │◄───│   FCM        │◄───│   Display    │     │
│  │   fcmToken   │    │   Register   │    │   Actions    │     │
│  └──────────────┘    └──────────────┘    └──────────────┘     │
│                                                                 │
└─────────────────────────────────────────────────────────────────┘
```

---

## 🏗️ STRUCTURE DU SYSTÈME

### 1. Backend Node.js

**Fichier** : `backend/src/services/pushNotificationService.js`

**Responsabilités** :
- Envoi de notifications ciblées par userId
- Gestion des tokens FCM
- Personnalisation des messages
- Gestion des erreurs

**Méthodes** :
```javascript
class PushNotificationService {
  // Envoyer notification à un utilisateur spécifique
  async sendToUser(userId, notification);
  
  // Envoyer notification à plusieurs utilisateurs
  async sendToMultipleUsers(userIds, notification);
  
  // Envoyer notification à tous les utilisateurs
  async sendToAll(notification);
  
  // Envoyer notification par topic
  async sendToTopic(topic, notification);
  
  // Gérer les tokens FCM
  async registerToken(userId, token);
  async unregisterToken(userId, token);
  async refreshTokens(userId);
}
```

### 2. Flutter Client

**Fichiers** :
- `lib/data/services/push_notification_service.dart` - Service de gestion
- `lib/presentation/widgets/notification_widget.dart` - Widget d'affichage
- `lib/core/utils/notification_handler.dart` - Handler global

**Responsabilités** :
- Enregistrement du token FCM
- Réception des notifications
- Affichage des notifications
- Gestion des actions utilisateur

**Méthodes** :
```dart
class PushNotificationService {
  // Initialiser FCM
  Future<void> initialize();
  
  // Enregistrer le token
  Future<void> registerToken();
  
  // Écouter les notifications
  void onMessageReceived();
  void onNotificationOpened();
  
  // Gérer les permissions
  Future<void> requestPermission();
}
```

### 3. Firebase Firestore

**Collection** : `users`

**Champ** : `fcmToken` (string)

**Structure** :
```javascript
{
  id: string,
  email: string,
  fcmToken: string,  // Token FCM de l'utilisateur
  // ... autres champs utilisateur
}
```

---

## 📋 TYPES DE NOTIFICATIONS

### 1. Alertes Budget

**Déclencheur** : Dépassement seuil budget

**Payload** :
```json
{
  "type": "budget_alert",
  "category": "alimentation",
  "spent": 45000,
  "limit": 40000,
  "percentage": 112.5
}
```

**Message** : "⚠️ Alert Budget : Vous avez dépassé votre budget Alimentation de 12.5%"

### 2. Confirmations Paiement

**Déclencheur** : Paiement validé

**Payload** :
```json
{
  "type": "payment_confirmed",
  "subscriptionId": "xxx",
  "tier": "premium_monthly",
  "endDate": "2026-07-05"
}
```

**Message** : "✅ Paiement confirmé : Votre abonnement Premium est actif jusqu'au 5 juillet 2026"

### 3. Conseils ESG

**Déclencheur** : Score ESG calculé

**Payload** :
```json
{
  "type": "esg_advice",
  "score": 75,
  "category": "transport",
  "advice": "Privilégiez les transports en commun pour réduire votre empreinte carbone"
}
```

**Message** : "🌱 Conseil ESG : Privilégiez les transports en commun pour réduire votre empreinte carbone"

### 4. Rappels Paiement

**Déclencheur** : Échéance abonnement

**Payload** :
```json
{
  "type": "payment_reminder",
  "subscriptionId": "xxx",
  "daysLeft": 3,
  "amount": 3000
}
```

**Message** : "⏰ Rappel : Votre abonnement expire dans 3 jours. Renouvelez-le pour 3000 FCFA"

---

## 🔧 CONFIGURATION

### Backend Node.js

**Dépendances** :
```json
{
  "firebase-admin": "^11.0.0",
  "firebase-messaging": "^0.12.0"
}
```

**Configuration** :
```javascript
const admin = require('firebase-admin');

admin.initializeApp({
  credential: admin.credential.cert(serviceAccount),
  projectId: 'fintracegreen-e803a'
});

const messaging = admin.messaging();
```

### Flutter

**Dépendances** :
```yaml
dependencies:
  firebase_messaging: ^14.9.4
  firebase_core: ^2.32.0
  flutter_local_notifications: ^17.0.0
```

**Configuration** :
```dart
await Firebase.initializeApp();
await FirebaseMessaging.instance.requestPermission();
```

---

## 🔄 FLUX DE DONNÉES

### Enregistrement Token

```
1. Flutter App démarre
2. Firebase génère token FCM
3. App envoie token au backend
4. Backend stocke token dans Firestore (users/{userId}/fcmToken)
5. Backend confirme enregistrement
```

### Envoi Notification

```
1. Backend déclenche événement (budget, paiement, ESG)
2. Backend récupère token FCM depuis Firestore
3. Backend construit payload notification
4. Backend envoie via Firebase Admin SDK
5. Firebase FCM délivre à l'app Flutter
6. Flutter affiche notification
7. Utilisateur clique → ouverture écran approprié
```

---

## 📊 MÉTRIQUES

**À surveiller** :
- Taux de livraison des notifications
- Taux d'ouverture des notifications
- Taux de clic sur les notifications
- Latence de livraison
- Erreurs d'envoi

---

## 🛡️ SÉCURITÉ

**Mesures** :
- Validation des tokens FCM
- Rate limiting par utilisateur
- Sanitization des payloads
- Logs des envois pour audit
- Gestion des tokens expirés

---

## 📝 NEXT STEPS

1. ✅ Architecture définie
2. ⏳ Configuration FCM Flutter
3. ⏳ Configuration FCM Backend
4. ⏳ Implémentation services
5. ⏳ Tests et validation
6. ⏳ Documentation utilisateur

---

**Statut** : 🟢 Architecture en place, prête pour implémentation
