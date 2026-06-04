# Guide Configuration Firebase Cloud Messaging (Notifications Push)

Ce guide explique comment configurer les notifications push pour FinTrace Green.

---

## ✅ Étape 1 : Configuration AndroidManifest.xml (DÉJÀ FAITE)

Le fichier `android/app/src/main/AndroidManifest.xml` a été mis à jour avec :

```xml
<!-- Permissions ajoutées -->
<uses-permission android:name="android.permission.RECEIVE_BOOT_COMPLETED"/>
<uses-permission android:name="android.permission.POST_NOTIFICATIONS"/>
<uses-permission android:name="android.permission.VIBRATE" />
<uses-permission android:name="android.permission.WAKE_LOCK" />

<!-- Service FCM ajouté -->
<service
    android:name="com.google.firebase.messaging.FirebaseMessagingService"
    android:exported="false">
    <intent-filter>
        <action android:name="com.google.firebase.MESSAGING_EVENT"/>
    </intent-filter>
</service>

<!-- Configuration notification par défaut -->
<meta-data
    android:name="com.google.firebase.messaging.default_notification_icon"
    android:resource="@mipmap/ic_launcher" />

<meta-data
    android:name="com.google.firebase.messaging.default_notification_color"
    android:resource="@android:color/holo_green_dark" />
```

---

## ✅ Étape 2 : Vérifier Firebase Console

### 2.1 Accéder au projet Firebase
1. Allez sur : https://console.firebase.google.com
2. Sélectionnez le projet : `fintracegreen-e803a`

### 2.2 Vérifier que l'app Android est enregistrée
1. Cliquez sur ⚙️ (Paramètres du projet)
2. Allez dans "Vos applications"
3. Vérifiez que l'application Android existe avec :
   - Package name : `ci.fintrace.green`
   - SHA-1 fingerprints configurés

### 2.3 Activer Cloud Messaging
1. Dans le menu de gauche : **Engage > Cloud Messaging**
2. Vérifiez que le service est actif
3. Notez le **Server Key** (pour le backend)
4. Notez le **Sender ID**

---

## ✅ Étape 3 : Configurer le Backend pour les Notifications

### 3.1 Ajouter la clé serveur au backend

Créez/modifiez le fichier `backend/.env` :

```env
# Firebase Cloud Messaging
FCM_SERVER_KEY=AAAAxxxx:xxxxxxxxxxxx
FCM_SENDER_ID=123456789
```

### 3.2 Créer le service de notifications backend

Créez le fichier `backend/src/services/notificationService.js` :

```javascript
const admin = require('firebase-admin');
const logger = require('../config/logger');

class NotificationService {
  /**
   * Envoyer une notification push à un utilisateur
   * @param {string} fcmToken - Token FCM de l'appareil
   * @param {object} notification - { title, body }
   * @param {object} data - Données supplémentaires
   */
  async sendPushNotification(fcmToken, notification, data = {}) {
    try {
      const message = {
        token: fcmToken,
        notification: {
          title: notification.title,
          body: notification.body,
        },
        data: {
          ...data,
          click_action: 'FLUTTER_NOTIFICATION_CLICK',
        },
        android: {
          notification: {
            channelId: 'fintrace_channel',
            priority: 'high',
            defaultSound: true,
            defaultVibrateTimings: true,
          },
        },
      };

      const response = await admin.messaging().send(message);
      logger.info(`Notification envoyée : ${response}`);
      return { success: true, messageId: response };
    } catch (error) {
      logger.error('Erreur envoi notification :', error);
      return { success: false, error: error.message };
    }
  }

  /**
   * Envoyer notification à plusieurs utilisateurs
   * @param {string[]} fcmTokens - Liste de tokens
   * @param {object} notification
   * @param {object} data
   */
  async sendMulticastNotification(fcmTokens, notification, data = {}) {
    try {
      const message = {
        tokens: fcmTokens,
        notification: {
          title: notification.title,
          body: notification.body,
        },
        data: {
          ...data,
          click_action: 'FLUTTER_NOTIFICATION_CLICK',
        },
      };

      const response = await admin.messaging().sendEachForMulticast(message);
      logger.info(`Notifications envoyées : ${response.successCount} succès, ${response.failureCount} échecs`);
      return response;
    } catch (error) {
      logger.error('Erreur envoi multicast :', error);
      throw error;
    }
  }

  /**
   * Souscrire un token à un topic
   * @param {string} fcmToken
   * @param {string} topic - Ex: 'budget_alerts', 'all_users'
   */
  async subscribeToTopic(fcmToken, topic) {
    try {
      await admin.messaging().subscribeToTopic([fcmToken], topic);
      logger.info(`Token inscrit au topic ${topic}`);
      return { success: true };
    } catch (error) {
      logger.error('Erreur inscription topic :', error);
      return { success: false, error: error.message };
    }
  }

  /**
   * Envoyer notification à un topic
   * @param {string} topic
   * @param {object} notification
   * @param {object} data
   */
  async sendToTopic(topic, notification, data = {}) {
    try {
      const message = {
        topic: topic,
        notification: {
          title: notification.title,
          body: notification.body,
        },
        data: data,
      };

      const response = await admin.messaging().send(message);
      logger.info(`Notification topic ${topic} envoyée : ${response}`);
      return { success: true, messageId: response };
    } catch (error) {
      logger.error('Erreur envoi topic :', error);
      return { success: false, error: error.message };
    }
  }
}

module.exports = new NotificationService();
```

---

## ✅ Étape 4 : Scénarios de Notifications Implémentés

### 4.1 Notification : Budget dépassé

**Quand :** Dépenses dans une catégorie > 80% du budget

**Code backend à ajouter** dans `transactionController.js` :

```javascript
const notificationService = require('../services/notificationService');

// Après création d'une transaction
if (categorySpent > categoryBudget * 0.8) {
  await notificationService.sendPushNotification(
    user.fcmToken,
    {
      title: '⚠️ Budget presque atteint',
      body: `Vous avez dépensé ${percentage}% de votre budget ${categoryName}`
    },
    {
      type: 'budget_warning',
      categoryId: categoryId,
      percentage: percentage.toString()
    }
  );
}
```

### 4.2 Notification : Transaction importante

**Quand :** Transaction > 50 000 FCFA

```javascript
if (transaction.amount > 50000) {
  await notificationService.sendPushNotification(
    user.fcmToken,
    {
      title: '💰 Transaction importante',
      body: `${transaction.amount.toLocaleString()} FCFA ${transaction.type === 'income' ? 'reçus' : 'dépensés'}`
    },
    {
      type: 'transaction_alert',
      transactionId: transaction.id
    }
  );
}
```

### 4.3 Notification : Objectif d'épargne atteint

**Quand :** Progression objectif = 100%

```javascript
if (savingsProgress >= 100) {
  await notificationService.sendPushNotification(
    user.fcmToken,
    {
      title: '🎉 Félicitations !',
      body: `Vous avez atteint votre objectif "${goal.name}"`
    },
    {
      type: 'goal_achieved',
      goalId: goal.id
    }
  );
}
```

---

## ✅ Étape 5 : Tester les Notifications

### 5.1 Test via Firebase Console

1. Allez dans : Firebase Console > Engage > Cloud Messaging
2. Cliquez sur "Nouvelle notification"
3. Remplissez :
   - **Titre** : Test FinTrace
   - **Texte** : Ceci est une notification test
   - **Image** : (optionnel)
4. Cliquez sur "Envoyer au test"
5. Entrez le FCM Token de l'appareil de test
6. Cliquez "Envoyer"

### 5.2 Récupérer le FCM Token dans l'app

Ajoutez temporairement ce code dans `main.dart` ou un écran debug :

```dart
import 'package:firebase_messaging/firebase_messaging.dart';

// Pour obtenir le token
void getFCMToken() async {
  String? token = await FirebaseMessaging.instance.getToken();
  print('FCM Token: $token');
  // Afficher dans un dialogue ou logger
}
```

### 5.3 Test via API Backend

```bash
curl -X POST http://localhost:3000/api/notifications/test \
  -H "Content-Type: application/json" \
  -H "Authorization: Bearer VOTRE_TOKEN" \
  -d '{
    "fcmToken": "VOTRE_FCM_TOKEN",
    "title": "Test API",
    "body": "Notification envoyée depuis le backend"
  }'
```

---

## ✅ Étape 6 : Channel de Notifications Android

Créez un channel pour les notifications (à faire côté Flutter) :

```dart
// Dans main.dart ou un service d'initialisation
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

final FlutterLocalNotificationsPlugin flutterLocalNotificationsPlugin = 
    FlutterLocalNotificationsPlugin();

Future<void> initializeNotifications() async {
  const AndroidNotificationChannel channel = AndroidNotificationChannel(
    'fintrace_channel', // ID
    'Notifications FinTrace', // Nom
    description: 'Alertes budget, transactions et objectifs',
    importance: Importance.high,
  );

  await flutterLocalNotificationsPlugin
      .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()
      ?.createNotificationChannel(channel);
}
```

---

## 🆘 Dépannage

### Problème : Notifications ne s'affichent pas

**Vérifications :**
1. ✅ `AndroidManifest.xml` configuré avec permissions
2. ✅ Firebase Console > Cloud Messaging activé
3. ✅ Appareil test a internet
4. ✅ Notifications autorisées dans les paramètres Android
5. ✅ App en foreground ou background (pas tuée)

### Problème : Erreur "Invalid registration token"

**Solution :**
- Le token FCM a expiré ou l'app a été réinstallée
- Récupérer un nouveau token avec `FirebaseMessaging.instance.getToken()`
- Mettre à jour le token dans la base de données utilisateur

### Problème : Notification reçue mais pas affichée

**Vérifier :**
```dart
// Dans le callback de réception
FirebaseMessaging.onMessage.listen((RemoteMessage message) {
  print('Notification reçue : ${message.notification?.title}');
  // Afficher notification locale si app en foreground
  showLocalNotification(message);
});
```

---

## 📋 Checklist Finale

- [ ] AndroidManifest.xml configuré avec permissions FCM
- [ ] Service FirebaseMessagingService déclaré
- [ ] Projet Firebase Cloud Messaging activé
- [ ] Clé serveur FCM dans `backend/.env`
- [ ] Service notification backend créé
- [ ] Scénarios de notification implémentés
- [ ] Test notification via Firebase Console OK
- [ ] Test notification via API backend OK
- [ ] Notification channel créé côté Flutter

---

**Notifications push prêtes pour la production ! 🚀**
