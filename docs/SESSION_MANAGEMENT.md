# Système de Gestion des Sessions Utilisateurs

## 📋 Vue d'ensemble

Ce système garantit que lorsqu'un compte utilisateur est supprimé, **toutes les sessions actives sont automatiquement invalidées** sur tous les appareils (application mobile, web, espace administrateur). Cela empêche tout accès non autorisé après la suppression du compte.

---

## 🎯 Objectifs

- **Sécurité** : Déconnexion automatique sur tous les appareils lors de la suppression de compte
- **Intégrité** : Empêcher l'accès aux données après suppression
- **Traçabilité** : Suivre toutes les sessions actives par utilisateur
- **Gestion** : Permettre la gestion des sessions (invalidation sélective, etc.)

---

## 🏗️ Architecture

### Backend (Node.js)

| Fichier | Description |
|---------|-------------|
| `session.service.js` | Service de gestion des sessions Firestore |
| `session.controller.js` | Contrôleur API REST |
| `session.routes.js` | Routes API (publiques et privées) |
| `auth.service.js` | Intégration création session lors du login |
| `user.service.js` | Intégration invalidation lors de la suppression |

### Frontend (Flutter)

| Fichier | Description |
|---------|-------------|
| `session_provider.dart` | Provider Riverpod pour gestion de session |
| `auth_with_session_provider.dart` | Provider combiné auth + session |

---

## 🔌 API Endpoints

| Endpoint | Méthode | Description | Auth |
|----------|---------|-------------|------|
| `/api/sessions/create` | POST | Crée une nouvelle session | ✅ Requise |
| `/api/sessions/user/:userId` | GET | Récupère toutes les sessions d'un utilisateur | ✅ Requise |
| `/api/sessions/:sessionId/activity` | PUT | Met à jour l'activité d'une session | ✅ Requise |
| `/api/sessions/:sessionId/invalidate` | POST | Invalide une session spécifique | ✅ Requise |
| `/api/sessions/user/:userId/invalidate-all` | POST | Invalide toutes les sessions d'un utilisateur | ✅ Requise |
| `/api/sessions/user/:userId/invalidate-others` | POST | Invalide toutes les sessions sauf l'actuelle | ✅ Requise |
| `/api/sessions/:sessionId/validate` | GET | Vérifie si une session est valide | ✅ Requise |
| `/api/sessions/cleanup` | POST | Nettoie les sessions expirées | 🔒 Admin |
| `/api/sessions/user/:userId/stats` | GET | Récupère les statistiques de sessions | ✅ Requise |
| `/api/sessions/user/:userId/mark-deleted` | POST | Marque un compte comme supprimé | 🔒 Admin |

---

## 📊 Structure des Données Firestore

### Collection : `userSessions`

Chaque document représente une session utilisateur active.

```json
{
  "sessionId": "userId_timestamp_randomId",
  "userId": "user_uid",
  "token": "hashed_token",
  "deviceInfo": {
    "platform": "android|ios|web",
    "deviceType": "mobile|desktop|tablet",
    "deviceName": "Samsung Galaxy S21",
    "os": "Android 13",
    "appVersion": "1.0.0"
  },
  "isActive": true,
  "isValid": true,
  "createdAt": "2024-01-01T00:00:00.000Z",
  "lastActivityAt": "2024-01-01T12:30:00.000Z",
  "expiresAt": "2024-01-31T00:00:00.000Z",
  "ipAddress": "192.168.1.1",
  "location": "Abidjan, Côte d'Ivoire",
  "invalidatedAt": null,
  "invalidationReason": null
}
```

---

## 🔄 Flux de Gestion des Sessions

### Création de session (Login)

```
┌─────────────────────────────────────────────────────────────────┐
│  1. Utilisateur se connecte                                      │
├─────────────────────────────────────────────────────────────────┤
│  2. Backend valide les identifiants                              │
├─────────────────────────────────────────────────────────────────┤
│  3. Backend crée une session dans Firestore                      │
│     - sessionId unique                                            │
│     - deviceInfo (plateforme, OS, version)                       │
│     - expiresAt (30 jours)                                       │
├─────────────────────────────────────────────────────────────────┤
│  4. Frontend reçoit le sessionId                                 │
├─────────────────────────────────────────────────────────────────┤
│  5. Frontend commence à écouter les changements de session       │
│     - Stream Firestore sur le document session                   │
│     - Timer d'activité (mise à jour toutes les 5 min)            │
└─────────────────────────────────────────────────────────────────┘
```

### Invalidation de session (Suppression de compte)

```
┌─────────────────────────────────────────────────────────────────┐
│  1. Admin supprime un compte utilisateur                         │
├─────────────────────────────────────────────────────────────────┤
│  2. Backend appelle deleteUser(userId)                           │
├─────────────────────────────────────────────────────────────────┤
│  3. Backend invalide TOUTES les sessions de l'utilisateur         │
│     - Marque isValid = false                                     │
│     - Marque isActive = false                                    │
│     - Définit invalidationReason = 'account_deleted'             │
├─────────────────────────────────────────────────────────────────┤
│  4. Backend nettoie les enregistrements d'unicité                 │
│     - Supprime email de uniqueEmails                             │
│     - Supprime téléphone de uniquePhones                         │
├─────────────────────────────────────────────────────────────────┤
│  5. Backend marque le compte comme supprimé                      │
│     - status = 'deleted'                                         │
│     - deletedAt = timestamp                                      │
│     - isActive = false                                           │
├─────────────────────────────────────────────────────────────────┤
│  6. Backend désactive le compte Firebase Auth                    │
├─────────────────────────────────────────────────────────────────┤
│  7. Frontend détecte l'invalidation via Stream Firestore         │
│     - Session marque isValid = false                             │
├─────────────────────────────────────────────────────────────────┤
│  8. Frontend force la déconnexion automatique                     │
│     - Appelle logout()                                           │
│     - Redirige vers l'écran de login                             │
└─────────────────────────────────────────────────────────────────┘
```

### Écoute des invalidations (Frontend)

```
┌─────────────────────────────────────────────────────────────────┐
│  1. Frontend écoute le document session via Stream Firestore     │
├─────────────────────────────────────────────────────────────────┤
│  2. À chaque changement de document:                              │
│     - Vérifie isValid                                             │
│     - Vérifie isActive                                           │
├─────────────────────────────────────────────────────────────────┤
│  3. Si isValid = false ou isActive = false:                      │
│     - Arrête l'écoute                                            │
│     - Arrête le timer d'activité                                 │
│     - Force la déconnexion                                       │
│     - Redirige vers login                                        │
└─────────────────────────────────────────────────────────────────┘
```

---

## ⚙️ Configuration

### Durée de session

- **Expiration par défaut** : 30 jours
- **Mise à jour activité** : Toutes les 5 minutes
- **Nettoyage automatique** : Via cron job ou manuel

### Informations de l'appareil

**Plateformes supportées** :
- Android (via device_info_plus)
- iOS (via device_info_plus)
- Web (via user agent)

**Données collectées** :
- Platform (android/ios/web)
- Device type (mobile/desktop/tablet)
- Device name (modèle de l'appareil)
- OS version
- App version

---

## 🔒 Sécurité

### Protection implémentée

1. **Hash des tokens** : Tokens stockés hashés (base64 pour l'instant)
2. **Expiration automatique** : Sessions expirées après 30 jours
3. **Invalidation en temps réel** : Stream Firestore détecte immédiatement
4. **Double invalidation** : Firestore + Firebase Auth
5. **Nettoyage des données** : Unicité nettoyée lors de la suppression
6. **Traceabilité** : Raison d'invalidation stockée

### Gestion des conflits

Si une session est invalidée :
- **Frontend** : Déconnexion automatique immédiate
- **Backend** : Marque isValid = false
- **Message** : Redirection vers login avec message approprié

---

## 🧱 Intégration

### Backend - Auth Service

```javascript
// Lors du login
async loginUser({ email, password, deviceInfo }) {
  // ... validation ...
  
  const token = this._generateToken(userDoc.id, email, userData.role);
  
  // Créer une nouvelle session
  await sessionService.createSession(userDoc.id, deviceInfo, token);
  
  return { user: { ...userData, uid: userDoc.id }, token };
}
```

### Backend - User Service

```javascript
// Lors de la suppression
async deleteUser(uid) {
  // Invalider toutes les sessions actives
  await sessionService.invalidateAllUserSessions(uid, 'account_deleted');
  
  // Nettoyer les enregistrements d'unicité
  await uniquenessService.cleanupUserRegistrations(uid);
  
  // Soft delete
  await db.collection('users').doc(uid).update({
    status: 'deleted',
    deletedAt: new Date().toISOString(),
    isActive: false,
  });
  
  // Désabler Firebase Auth
  await auth.updateUser(uid, { disabled: true });
}
```

### Frontend - Session Provider

```dart
// Création de session
await ref.read(sessionProvider.notifier).createSession(user);

// Écoute automatique des invalidations
// Le provider détecte isValid = false et déconnecte
```

### Frontend - Auth with Session Provider

```dart
// Provider combiné qui gère tout automatiquement
final authState = ref.watch(authWithSessionProvider);

// Login avec création de session automatique
await ref.read(authWithSessionProvider.notifier).login(
  email: email,
  password: password,
);

// Logout avec invalidation de session automatique
await ref.read(authWithSessionProvider.notifier).logout();
```

---

## 🧪 Tests

### Scénario 1 : Suppression de compte

1. **Utilisateur connecté** sur 3 appareils (mobile, tablette, web)
2. **Admin supprime le compte** via panel admin
3. **Résultat attendu** :
   - ✅ Toutes les 3 sessions invalidées
   - ✅ Les 3 appareils déconnectés automatiquement
   - ✅ Redirection vers login sur chaque appareil
   - ✅ Impossible de se reconnecter (compte désactivé)

### Scénario 2 : Invalidation sélective

1. **Utilisateur connecté** sur 2 appareils
2. **Utilisateur invalide la session de l'appareil 2**
3. **Résultat attendu** :
   - ✅ Session appareil 2 invalidée
   - ✅ Appareil 2 déconnecté
   - ✅ Session appareil 1 reste active

### Scénario 3 : Expiration de session

1. **Session créée** il y a 31 jours
2. **Utilisateur tente d'accéder** à l'application
3. **Résultat attendu** :
   - ✅ Session marquée comme expirée
   - ✅ Utilisateur déconnecté
   - ✅ Redirection vers login

---

## 📱 Flutter Provider

### SessionProvider

**Fonctionnalités :**
- `createSession(User user)` : Crée une nouvelle session
- `updateActivity()` : Met à jour l'activité (timer auto)
- `invalidateSession()` : Invalide la session actuelle
- Écoute automatique des invalidations via Stream Firestore

**État :**
```dart
class SessionState {
  String? sessionId;
  bool isValid;
  bool isListening;
  String? errorMessage;
}
```

### AuthWithSessionProvider

**Fonctionnalités :**
- `login({email, password})` : Login avec création de session
- `logout()` : Logout avec invalidation de session
- `signUp({email, password, fullName})` : Inscription
- Écoute automatique des invalidations et déconnexion

**Utilisation :**
```dart
final authState = ref.watch(authWithSessionProvider);

// Login
await ref.read(authWithSessionProvider.notifier).login(
  email: email,
  password: password,
);

// Logout
await ref.read(authWithSessionProvider.notifier).logout();
```

---

## 🔧 Maintenance

### Nettoyage des sessions expirées

```bash
# Via API (admin uniquement)
POST /api/sessions/cleanup
```

### Statistiques de sessions

```bash
# Récupérer les statistiques d'un utilisateur
GET /api/sessions/user/:userId/stats
```

### Récupérer toutes les sessions d'un utilisateur

```bash
GET /api/sessions/user/:userId
```

---

## 📝 Notes importantes

1. **Performance** : Stream Firestore pour détection temps réel
2. **Scalabilité** : Collection optimisée pour les requêtes
3. **Compatibilité** : Fonctionne avec Firebase Auth et Firestore
4. **Réversibilité** : Soft delete permet récupération si nécessaire
5. **Sécurité** : Tokens hashés et sessions expirées automatiquement

---

## 🎯 Résultat

Après l'implémentation :
- ✅ **Déconnexion automatique** sur tous les appareils lors de la suppression
- ✅ **Aucun accès non autorisé** après suppression de compte
- ✅ **Traçabilité complète** des sessions actives
- ✅ **Gestion flexible** des sessions (invalidation sélective)
- ✅ **Sécurité maximale** avec invalidation en temps réel
