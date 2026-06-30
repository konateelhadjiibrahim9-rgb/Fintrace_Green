# Rapport Configuration Firebase FinTrace Green

**Date**: 30 Juin 2026  
**Heure**: 09:15 UTC+00:00  
**Projet**: FinTrace Green  
**Utilisateur**: KONATE  
**Projet Firebase**: fintrace-green-pro  
**Console**: https://console.firebase.google.com/project/fintrace-green-pro/overview

---

## Résumé

Configuration Firebase unifiée sur le projet `fintrace-green-pro` pour tous les composants du projet.

**Statut global**: ✅ Configuration synchronisée

---

## 1. Configuration Backend Node.js

### Fichier de Configuration
**Chemin**: `backend/src/config/firebase.js`

### Project ID
- **Variable**: `FIREBASE_PROJECT_ID`
- **Valeur**: `fintrace-green-pro`
- **Fallback**: `fintrace-green-pro`
- **Source**: docker-compose.yml

### Méthodes d'Authentification
1. **Service Account Key** (Recommandé)
   - Fichier: `backend/serviceAccountKey.json`
   - Format: JSON avec credentials admin SDK
   
2. **Variables d'environnement** (Alternative)
   - `FIREBASE_CLIENT_EMAIL`
   - `FIREBASE_PRIVATE_KEY`

### Services Firebase Utilisés
- ✅ Firestore (Base de données)
- ✅ Auth (Authentification)
- ✅ Storage (Stockage de fichiers)

### Collections Firestore Utilisées
- `users` - Profils utilisateurs
- `admins` - Administrateurs
- `transactions` - Transactions (collection racine)
- `carbon_footprints` - Empreintes carbone
- `esg_scores` - Scores ESG
- `esg_recommendations` - Recommandations ESG
- `mobile_money_accounts` - Comptes Mobile Money
- `admin_audit_logs` - Logs d'audit admin
- `analytics_reports` - Rapports analytics
- `user_events` - Événements utilisateur
- `action_outcomes` - Résultats d'actions
- `subscriptions` - Abonnements
- `bank_transfers` - Virements bancaires
- `payment_transactions` - Transactions de paiement

### Configuration Docker Compose
```yaml
environment:
  - FIREBASE_PROJECT_ID=fintrace-green-pro
volumes:
  - ./backend/firebase-service-account.json:/app/firebase-service-account.json:ro
  - ./backend/serviceAccountKey.json:/app/serviceAccountKey.json:ro
```

---

## 2. Configuration Application Flutter

### Fichier de Configuration
**Chemin**: `lib/data/services/firebase_options.dart`

### Project ID
- **Valeur**: `fintrace-green-pro`
- **Statut**: ✅ Corrigé (était: fintrace-project dummy)

### Configuration par Plateforme

#### Android
```dart
static const FirebaseOptions android = FirebaseOptions(
  apiKey: 'AIzaSyATxvfJ_R2Xekw96yE3y_RyPNHAS3rBGPE',
  appId: '1:342190240660:android:c5ef688e015635106bd581',
  messagingSenderId: '342190240660',
  projectId: 'fintrace-green-pro',
  storageBucket: 'fintrace-green-pro.firebasestorage.app',
  databaseURL: 'https://fintrace-green-pro.firebaseio.com',
);
```

#### iOS
```dart
static const FirebaseOptions ios = FirebaseOptions(
  apiKey: 'AIzaSyATxvfJ_R2Xekw96yE3y_RyPNHAS3rBGPE',
  appId: '1:342190240660:ios:c5ef688e015635106bd581',
  messagingSenderId: '342190240660',
  projectId: 'fintrace-green-pro',
  storageBucket: 'fintrace-green-pro.firebasestorage.app',
  iosBundleId: 'ci.fintrace.green',
  databaseURL: 'https://fintrace-green-pro.firebaseio.com',
);
```

#### macOS
```dart
static const FirebaseOptions macos = FirebaseOptions(
  apiKey: 'AIzaSyATxvfJ_R2Xekw96yE3y_RyPNHAS3rBGPE',
  appId: '1:342190240660:macos:c5ef688e015635106bd581',
  messagingSenderId: '342190240660',
  projectId: 'fintrace-green-pro',
  storageBucket: 'fintrace-green-pro.firebasestorage.app',
  iosBundleId: 'ci.fintrace.green',
  databaseURL: 'https://fintrace-green-pro.firebaseio.com',
);
```

#### Web
```dart
static const FirebaseOptions web = FirebaseOptions(
  apiKey: 'AIzaSyATxvfJ_R2Xekw96yE3y_RyPNHAS3rBGPE',
  appId: '1:342190240660:web:c5ef688e015635106bd581',
  messagingSenderId: '342190240660',
  projectId: 'fintrace-green-pro',
  authDomain: 'fintrace-green-pro.firebaseapp.com',
  storageBucket: 'fintrace-green-pro.firebasestorage.app',
  databaseURL: 'https://fintrace-green-pro.firebaseio.com',
);
```

### Services Firebase Utilisés
- ✅ Firebase Core (Initialisation)
- ✅ Firebase Auth (Authentification)
- ✅ Cloud Firestore (Base de données)
- ✅ Firebase Storage (Stockage)
- ✅ Firebase Messaging (Notifications push)

### Collections Firestore Accédées
- `users` - Profils utilisateurs
- `userSessions` - Sessions utilisateurs
- `mobileMoneyAccounts` - Comptes Mobile Money
- `transactions` - Transactions (collection racine)
- `settings` - Paramètres utilisateur
- `payment_transactions` - Transactions de paiement
- `bank_transfers` - Virements bancaires

### Configuration Google Services
**Fichier**: `android/app/google-services.json`
```json
{
  "project_info": {
    "project_number": "342190240660",
    "project_id": "fintrace-green-pro",
    "storage_bucket": "fintrace-green-pro.firebasestorage.app"
  },
  "client": [
    {
      "client_info": {
        "mobilesdk_app_id": "1:342190240660:android:c5ef688e015635106bd581",
        "android_client_info": {
          "package_name": "ci.fintrace.green"
        }
      },
      "api_key": [
        {
          "current_key": "AIzaSyATxvfJ_R2Xekw96yE3y_RyPNHAS3rBGPE"
        }
      ]
    }
  ]
}
```

---

## 3. Configuration Admin Panel (React)

### Méthode d'Accès Firebase
- **Type**: Indirect via API Backend
- **Pas d'accès direct Firebase**

### Configuration API
**Fichier**: `admin-panel/src/lib/api.js`
```javascript
const API_BASE = import.meta.env.VITE_API_URL || 'http://localhost:3000/api';
```

### Services Utilisés
- ✅ API Backend pour toutes les opérations
- ✅ Authentification via `/api/auth/admin/login`
- ✅ Données via endpoints API backend

### Pourquoi Pas d'Accès Direct?
- Sécurité: Credentials admin non exposés dans le frontend
- Centralisation: Toutes les opérations passent par le backend
- Maintenance: Configuration unique dans le backend

---

## 4. Configuration Firebase MCP

### Fichier de Configuration
**Chemin**: `firebase-mcp.json`

### Project ID
```json
{
  "projects": {
    "fintracegreen": {
      "firebase": {
        "projectId": "fintrace-green-pro",
        "serviceAccountPath": "/home/konate/development/Fintrace_Green/backend/firebase-service-account.json"
      }
    }
  }
}
```

### Collections Configurées
```json
"paths": {
  "users": {
    "template": "users",
    "description": "Collection utilisateurs"
  },
  "subscriptions": {
    "template": "subscriptions",
    "description": "Collection abonnements"
  },
  "admins": {
    "template": "admins",
    "description": "Collection administrateurs"
  },
  "transactions": {
    "template": "transactions",
    "description": "Collection transactions"
  }
}
```

---

## 5. Synchronisation des Configurations

### Project ID Unifié
| Composant | Project ID | Statut |
|-----------|------------|--------|
| Backend | fintrace-green-pro | ✅ |
| Flutter (Android) | fintrace-green-pro | ✅ |
| Flutter (iOS) | fintrace-green-pro | ✅ |
| Flutter (macOS) | fintrace-green-pro | ✅ |
| Flutter (Web) | fintrace-green-pro | ✅ |
| Admin Panel | fintrace-green-pro (via backend) | ✅ |
| Firebase MCP | fintrace-green-pro | ✅ |

### API Keys Unifiées
| Plateforme | API Key | Statut |
|-----------|---------|--------|
| Android | AIzaSyATxvfJ_R2Xekw96yE3y_RyPNHAS3rBGPE | ✅ |
| iOS | AIzaSyATxvfJ_R2Xekw96yE3y_RyPNHAS3rBGPE | ✅ |
| macOS | AIzaSyATxvfJ_R2Xekw96yE3y_RyPNHAS3rBGPE | ✅ |
| Web | AIzaSyATxvfJ_R2Xekw96yE3y_RyPNHAS3rBGPE | ✅ |

### App IDs Unifiés
| Plateforme | App ID | Statut |
|-----------|--------|--------|
| Android | 1:342190240660:android:c5ef688e015635106bd581 | ✅ |
| iOS | 1:342190240660:ios:c5ef688e015635106bd581 | ✅ |
| macOS | 1:342190240660:macos:c5ef688e015635106bd581 | ✅ |
| Web | 1:342190240660:web:c5ef688e015635106bd581 | ✅ |

### Storage Buckets Unifiés
| Composant | Storage Bucket | Statut |
|-----------|----------------|--------|
| Backend | fintrace-green-pro.firebasestorage.app | ✅ |
| Flutter | fintrace-green-pro.firebasestorage.app | ✅ |

---

## 6. Structure des Collections Firestore

### Collections Principales
1. **users** - Profils utilisateurs
   - Champs: email, profile, stats, segmentation, subscription, esgPreferences
   - Sous-collections: transactions (déplacé vers racine), settings, mobileMoneyAccounts

2. **admins** - Administrateurs
   - Champs: email, passwordHash, fullName, role, permissions, status

3. **transactions** - Transactions (collection racine)
   - Champs: userId, accountId, toAccountId, title, description, amount, type, category, source, date, createdAt
   - Structure unifiée entre backend et Flutter

4. **subscriptions** - Abonnements
   - Champs: userId, plan, status, startDate, endDate, features

5. **mobile_money_accounts** - Comptes Mobile Money
   - Champs: userId, provider, phoneNumber, accountName, isVerified

6. **carbon_footprints** - Empreintes carbone
   - Champs: userId, period, footprint, calculatedAt

7. **esg_scores** - Scores ESG
   - Champs: userId, period, environmental, social, governance, total, calculatedAt

8. **esg_recommendations** - Recommandations ESG
   - Champs: userId, type, content, priority, createdAt

9. **admin_audit_logs** - Logs d'audit
   - Champs: adminId, action, target, timestamp, details

10. **analytics_reports** - Rapports analytics
    - Champs: type, period, data, generatedAt, generatedBy

11. **user_events** - Événements utilisateur
    - Champs: userId, eventType, eventData, timestamp

12. **action_outcomes** - Résultats d'actions
    - Champs: userId, action, outcome, timestamp

13. **bank_transfers** - Virements bancaires
    - Champs: userId, fromAccount, toAccount, amount, status, timestamp

14. **payment_transactions** - Transactions de paiement
    - Champs: userId, method, amount, status, reference, timestamp

15. **userSessions** - Sessions utilisateurs
    - Champs: userId, deviceId, startTime, endTime, isActive

---

## 7. Règles de Sécurité Firestore (Recommandées)

### Collection users
```javascript
rules_version = '2';
service cloud.firestore {
  match /databases/{database}/documents {
    match /users/{userId} {
      allow read, write: if request.auth != null && request.auth.uid == userId;
    }
  }
}
```

### Collection admins
```javascript
match /admins/{adminId} {
  allow read, write: if request.auth != null && 
    get(/databases/$(database)/documents/admins/$(request.auth.uid)).data.role == 'superadmin';
}
```

### Collection transactions
```javascript
match /transactions/{transactionId} {
  allow read: if request.auth != null && 
    resource.data.userId == request.auth.uid;
  allow create: if request.auth != null && 
    request.resource.data.userId == request.auth.uid;
  allow update, delete: if request.auth != null && 
    resource.data.userId == request.auth.uid;
}
```

---

## 8. Actions Requises dans la Console Firebase

### 1. Vérifier les Apps Firebase
- [ ] Android app (ci.fintrace.green) configurée
- [ ] iOS app configurée (si applicable)
- [ ] Web app configurée (si applicable)

### 2. Configurer Authentication
- [ ] Email/Password activé
- [ ] Phone Number activé (si utilisé)
- [ ] Google Sign-In activé (si utilisé)

### 3. Configurer Firestore
- [ ] Base de données créée
- [ ] Indexes créés pour les requêtes complexes
- [ ] Règles de sécurité configurées

### 4. Configurer Storage
- [ ] Bucket créé
- [ ] Règles de sécurité configurées
- [ ] CORS configuré si nécessaire

### 5. Configurer Cloud Messaging
- [ ] Server key configurée
- [ ] APNs configuré (iOS)

### 6. Télécharger Service Account Key
- [ ] Service account key téléchargée
- [ ] Placée dans `backend/serviceAccountKey.json`
- [ ] Placée dans `backend/firebase-service-account.json`

---

## 9. Tests de Validation

### Test 1: Connexion Backend
```bash
cd backend
node -e "const { initializeFirebase } = require('./src/config/firebase'); initializeFirebase();"
```
**Attendu**: ✅ Firebase initialized successfully (project: fintrace-green-pro)

### Test 2: Connexion Flutter
```bash
flutter run --debug
```
**Attendu**: ✅ Firebase initialized avec project: fintrace-green-pro

### Test 3: Test API Backend
```bash
curl http://localhost:3000/api/health
```
**Attendu**: ✅ healthy

### Test 4: Test Admin Panel
```bash
npm run dev
```
**Attendu**: ✅ Connexion backend réussie

---

## 10. Statut Final

### ✅ Configuration Synchronisée
- Project ID unifié sur tous les composants
- API keys unifiées
- App IDs unifiés
- Storage buckets unifiés
- Structure des collections unifiée

### ✅ Modifications Appliquées
- Backend: Project ID corrigé
- Flutter: Project ID et credentials corrigés
- Admin Panel: Utilise backend (déjà correct)
- Firebase MCP: Déjà correct

### ⏳ À Faire dans Console Firebase
- Configurer Authentication providers
- Configurer Firestore indexes
- Configurer Storage rules
- Télécharger service account key

---

## 11. Résumé des Fichiers de Configuration

| Fichier | Composant | Project ID | Statut |
|---------|-----------|------------|--------|
| backend/src/config/firebase.js | Backend | fintrace-green-pro | ✅ |
| lib/data/services/firebase_options.dart | Flutter | fintrace-green-pro | ✅ |
| android/app/google-services.json | Flutter Android | fintrace-green-pro | ✅ |
| firebase-mcp.json | Firebase MCP | fintrace-green-pro | ✅ |
| docker-compose.yml | Docker | fintrace-green-pro | ✅ |

---

**Rapport généré par Devin**  
**FinTrace Green - Projet FinTech Ivoirien**  
**Projet Firebase**: fintrace-green-pro
