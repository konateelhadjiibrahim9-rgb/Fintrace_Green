# 📊 Module d'Analyse Comportementale - User Tracking

## Vue d'ensemble

Ce module permet de suivre en temps réel les interactions des utilisateurs, d'analyser les comportements, de vérifier la réussite ou l'échec des actions, et de produire des rapports détaillés pour optimiser l'expérience utilisateur.

## 🏗️ Architecture

### Collections Firestore

```
user_events/
  ├── {eventId}
  │   ├── userId
  │   ├── sessionId
  │   ├── eventType (click, navigation, action, error, scroll, input)
  │   ├── eventName
  │   ├── page
  │   ├── component
  │   ├── metadata {}
  │   └── timestamp

action_outcomes/
  ├── {actionId}
  │   ├── userId
  │   ├── sessionId
  │   ├── actionType (create_transaction, add_account, login, payment...)
  │   ├── actionName
  │   ├── status (started, success, failure, cancelled)
  │   ├── duration (ms)
  │   ├── errorCode
  │   ├── errorMessage
  │   ├── metadata {}
  │   └── timestamp

user_sessions/
  ├── {sessionId}
  │   ├── userId
  │   ├── deviceInfo {}
  │   ├── location {}
  │   ├── referrer
  │   ├── status (active, ended, timeout)
  │   ├── startTime
  │   ├── lastActivity
  │   ├── endTime
  │   ├── pageViews
  │   └── events

action_stats/{actionType}_{date}
analytics_realtime/{date}_{hour}
```

### Fichiers créés

```
backend/src/
├── services/
│   └── userTracking.service.js      # Logique métier
├── controllers/
│   └── userTracking.controller.js   # Endpoints API
└── routes/
    └── userTracking.routes.js       # Définition des routes
```

## 🚀 Endpoints API

### Routes publiques (Collecte d'événements)

| Méthode | Endpoint | Description |
|-----------|----------|-------------|
| `POST` | `/api/tracking/event` | Enregistrer un événement (clic, navigation...) |
| `POST` | `/api/tracking/action` | Enregistrer une action avec résultat |
| `POST` | `/api/tracking/session` | Créer/mettre à jour une session |

### Routes protégées (Admin uniquement)

| Méthode | Endpoint | Description |
|-----------|----------|-------------|
| `GET` | `/api/tracking/dashboard` | Tableau de bord comportemental |
| `GET` | `/api/tracking/realtime` | Métriques en temps réel |
| `GET` | `/api/tracking/report` | Rapport comportemental complet |
| `POST` | `/api/tracking/funnel` | Analyse de funnel de conversion |
| `GET` | `/api/tracking/heatmap` | Heatmap des zones cliquées |
| `GET` | `/api/tracking/pain-points` | Points de friction identifiés |
| `GET` | `/api/tracking/action-analysis` | Analyse succès/échecs |
| `GET` | `/api/tracking/user-flows` | Flux utilisateurs |

## 📋 Exemples d'utilisation

### 1. Enregistrer un événement (depuis le frontend Flutter)

```dart
// Exemple d'appel API
POST /api/tracking/event
{
  "userId": "uid123",
  "sessionId": "session456",
  "eventType": "click",
  "eventName": "add_transaction_button",
  "page": "dashboard",
  "component": "fab_button",
  "metadata": {
    "buttonColor": "green",
    "position": "bottom_right"
  }
}
```

### 2. Enregistrer une action avec résultat

```dart
// Action démarrée
POST /api/tracking/action
{
  "userId": "uid123",
  "actionType": "create_transaction",
  "actionName": "Ajout transaction",
  "status": "started",
  "page": "add_transaction"
}

// Action réussie
POST /api/tracking/action
{
  "userId": "uid123",
  "actionType": "create_transaction",
  "status": "success",
  "duration": 5000,  // 5 secondes
  "metadata": {
    "amount": 10000,
    "category": "alimentation"
  }
}

// Action échouée
POST /api/tracking/action
{
  "userId": "uid123",
  "actionType": "create_transaction",
  "status": "failure",
  "duration": 3000,
  "errorCode": "INSUFFICIENT_FUNDS",
  "errorMessage": "Solde insuffisant"
}
```

### 3. Créer une session

```dart
POST /api/tracking/session
{
  "userId": "uid123",
  "sessionId": "sess_abc123",
  "deviceInfo": {
    "platform": "android",
    "userAgent": "Flutter/3.16",
    "screenResolution": "1080x1920",
    "language": "fr_FR"
  },
  "status": "active"
}
```

### 4. Rapport comportemental (Admin)

```dart
GET /api/tracking/report?startDate=2026-04-14&endDate=2026-04-21

Response:
{
  "success": true,
  "data": {
    "period": { "startDate": "...", "endDate": "..." },
    "summary": {
      "totalEvents": 1250,
      "uniqueUsers": 45,
      "eventsPerUser": 27.8,
      "topPages": [...],
      "eventsByType": {...}
    },
    "userFlows": {
      "totalFlows": 45,
      "commonPaths": [
        { "path": "dashboard → transactions → add", "count": 12 }
      ],
      "bounceRate": "23.5"
    },
    "actionAnalysis": [
      {
        "actionType": "create_transaction",
        "total": 56,
        "success": { "count": 48, "rate": "85.7" },
        "failure": { "count": 8, "rate": "14.3" },
        "commonErrors": [...]
      }
    ],
    "painPoints": [
      {
        "type": "high_failure_rate",
        "severity": "high",
        "action": "create_transaction",
        "failureRate": "14.3",
        "recommendation": "Analyser les erreurs: INSUFFICIENT_FUNDS"
      }
    ],
    "recommendations": [
      {
        "priority": "high",
        "category": "UX",
        "action": "Simplifier le flux \"create_transaction\"",
        "expectedImpact": "Réduction des échecs de 30%"
      }
    ]
  }
}
```

### 5. Analyse de funnel

```dart
POST /api/tracking/funnel
{
  "steps": [
    { "name": "Page d'accueil", "eventType": "page_view", "eventName": "home" },
    { "name": "Dashboard", "eventType": "page_view", "eventName": "dashboard" },
    { "name": "Ajout transaction", "eventType": "click", "eventName": "add_transaction" },
    { "name": "Transaction créée", "eventType": "action", "eventName": "create_transaction_success" }
  ]
}

Response:
{
  "success": true,
  "data": [
    { "step": 1, "name": "Page d'accueil", "count": 100, "conversionRate": 100, "dropOffRate": 0 },
    { "step": 2, "name": "Dashboard", "count": 85, "conversionRate": 85.0, "dropOffRate": 15.0 },
    { "step": 3, "name": "Ajout transaction", "count": 60, "conversionRate": 70.6, "dropOffRate": 29.4 },
    { "step": 4, "name": "Transaction créée", "count": 45, "conversionRate": 75.0, "dropOffRate": 25.0 }
  ]
}
```

### 6. Heatmap des clics

```dart
GET /api/tracking/heatmap?page=dashboard&startDate=2026-04-14

Response:
{
  "success": true,
  "data": {
    "page": "dashboard",
    "heatmap": [
      { "component": "fab_add_transaction", "clicks": 45, "uniqueUsers": 23, "intensity": 35.2 },
      { "component": "menu_settings", "clicks": 32, "uniqueUsers": 18, "intensity": 25.0 },
      { "component": "card_balance", "clicks": 28, "uniqueUsers": 15, "intensity": 21.9 }
    ]
  }
}
```

### 7. Métriques en temps réel

```dart
GET /api/tracking/realtime

Response:
{
  "success": true,
  "data": {
    "timestamp": "2026-04-21T12:30:00Z",
    "activeUsers": 12,
    "activeSessions": [...],
    "recentEvents": {
      "total": 156,
      "byType": { "click": 45, "navigation": 32, "action": 28, "scroll": 51 }
    },
    "recentActions": {
      "total": 28,
      "byStatus": { "success": 22, "failure": 4, "started": 2 }
    }
  }
}
```

## 📊 Types d'événements

### Event Types
- `click` - Clic sur un élément
- `navigation` - Changement de page
- `action` - Action utilisateur
- `error` - Erreur/exception
- `scroll` - Défilement
- `input` - Saisie dans un champ

### Action Status
- `started` - Action démarrée
- `success` - Action réussie
- `failure` - Action échouée
- `cancelled` - Action annulée

### Action Types (exemples)
- `create_transaction` - Créer une transaction
- `add_account` - Ajouter un compte
- `login` - Connexion
- `logout` - Déconnexion
- `payment` - Effectuer un paiement
- `update_profile` - Modifier profil
- `set_savings_goal` - Définir objectif d'épargne

## 🎯 Cas d'usage

### 1. Identifier les points de friction
```dart
GET /api/tracking/pain-points
```
Retourne les actions avec taux d'échec élevé et les pages avec beaucoup d'erreurs.

### 2. Optimiser les funnels de conversion
```dart
POST /api/tracking/funnel
```
Analyse les étapes où les utilisateurs abandonnent.

### 3. Améliorer l'UX
```dart
GET /api/tracking/heatmap?page=transactions
```
Identifie les zones les plus/faiblement cliquées.

### 4. Surveillance temps réel
```dart
GET /api/tracking/realtime
```
Monitoring des utilisateurs actifs et des événements.

### 5. Rapports périodiques
```dart
GET /api/tracking/report?startDate=2026-04-01&endDate=2026-04-30
```
Rapport complet avec recommandations d'optimisation.

## 🔒 Sécurité

- Routes publiques (`/event`, `/action`, `/session`) : Authentification optionnelle
- Routes admin : Requièrent authentification + rôle admin
- Validation des données entrantes
- Sanitization des métadonnées
- Limitation de requêtes (rate limiting)

## 📈 Bonnes pratiques

1. **Event Naming** : Utiliser des noms descriptifs (snake_case)
2. **Session Management** : Créer une session au démarrage de l'app
3. **Action Tracking** : Toujours tracker le début ET la fin des actions
4. **Error Tracking** : Inclure errorCode et errorMessage pour les échecs
5. **Metadata** : Ajouter des données contextuelles pertinentes
6. **Batching** : Envoyer les events par lots pour optimiser les performances

## 🚀 Démarrage

1. Le module est automatiquement intégré au backend
2. Collections Firestore créées automatiquement au premier usage
3. Aucune configuration supplémentaire requise

## 📞 Support

Pour toute question ou problème, consulter les logs :
```bash
tail -f backend/logs/backend.log | grep "tracking"
```

---

**Version**: 1.0.0  
**Date**: Avril 2026  
**Statut**: ✅ Opérationnel
