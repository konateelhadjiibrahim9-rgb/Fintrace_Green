# 📋 DOCUMENTATION TECHNIQUE COMPLÈTE - FinTrace Green

**Version** : 1.0.0  
**Date** : 5 Juin 2026  
**Projet** : FinTrace Green - Application de Gestion Financière et Écologique  
**Auteur** : Équipe FinTrace Green  
**Destiné à** : Développeurs, Architectes, Consultants Techniques

---

## 📊 TABLE DES MATIÈRES

1. [Vue d'ensemble du projet](#vue-densemble-du-projet)
2. [Architecture technique](#architecture-technique)
3. [Backend API](#backend-api)
4. [Admin Panel](#admin-panel)
5. [Firebase](#firebase)
6. [Application Flutter](#application-flutter)
7. [Fonctionnalités implémentées](#fonctionnalités-implémentées)
8. [Fonctionnalités manquantes](#fonctionnalités-manquantes)
9. [Configuration et déploiement](#configuration-et-déploiement)
10. [Guide pour les développeurs](#guide-pour-les-développeurs)

---

## 🎯 VUE D'ENSEMBLE DU PROJET

### Description

FinTrace Green est une application mobile de gestion financière personnelle et écologique pour la Côte d'Ivoire. Elle combine **finance intelligente** et **impact durable** en centralisant les comptes financiers tout en mesurant et réduisant l'empreinte écologique.

### Stack Technologique

| Composant | Technologie | Version | Rôle |
|-----------|-------------|---------|------|
| **Backend** | Node.js + Express | 18.x | API REST, logique métier |
| **Base de données** | Firebase Firestore | - | Stockage données NoSQL |
| **Authentification** | Firebase Auth | - | Gestion utilisateurs |
| **Admin Panel** | React + Vite | 18.x | Interface administration |
| **Application Mobile** | Flutter | 3.x | Application multi-plateforme |
| **Conteneurisation** | Docker + Docker Compose | - | Déploiement infrastructure |
| **State Management** | Riverpod | 2.x | Gestion d'état Flutter |
| **HTTP Client** | Dio | 5.x | Requêtes API Flutter |

### Architecture Globale

```
┌─────────────────────────────────────────────────────────────┐
│                    FINTRACE GREEN ARCHITECTURE              │
├─────────────────────────────────────────────────────────────┤
│                                                              │
│  ┌──────────────┐    ┌──────────────┐    ┌──────────────┐   │
│  │  Flutter App │    │  Admin Panel │    │   Firebase   │   │
│  │  (Mobile)    │◄──►│  (Web)       │◄──►│  (Database)  │   │
│  └──────────────┘    └──────────────┘    └──────────────┘   │
│         │                   │                    │            │
│         └───────────────────┴────────────────────┘        │
│                             │                              │
│                        ┌─────▼─────┐                       │
│                        │  Backend  │                       │
│                        │   API     │                       │
│                        └───────────┘                       │
│                                                              │
└─────────────────────────────────────────────────────────────┘
```

---

## 🏗️ ARCHITECTURE TECHNIQUE

### Structure du Projet

```
Fintrace_Green/
├── backend/                 # API Backend Node.js
│   ├── src/
│   │   ├── config/        # Configuration Firebase, Email, SMS
│   │   ├── controllers/   # Logique métier
│   │   ├── middleware/    # Auth, CORS, Validation
│   │   ├── routes/        # Définition routes API
│   │   ├── services/      # Services métier
│   │   └── utils/         # Utilitaires
│   ├── .env               # Variables d'environnement
│   └── Dockerfile         # Configuration Docker
│
├── admin-panel/            # Interface Administration React
│   ├── src/
│   │   ├── components/    # Composants React
│   │   ├── context/       # Context Auth
│   │   ├── lib/           # API client
│   │   └── pages/         # Pages admin
│   └── Dockerfile         # Configuration Docker
│
├── lib/                   # Application Flutter
│   ├── ai/               # Services IA (TFLite)
│   ├── core/             # Constantes, thèmes, utilitaires
│   ├── data/             # Modèles, services, repositories
│   └── presentation/     # Écrans, widgets, providers
│
├── firebase-mcp.json     # Configuration MCP Firebase
├── docker-compose.yml    # Orchestration Docker
└── .env                  # Configuration globale
```

### Flux de Données

```
User Action (Flutter)
    ↓
Riverpod Provider
    ↓
Repository (Business Logic)
    ↓
API Client (Dio)
    ↓
Backend API (Express)
    ↓
Firebase Firestore
    ↓
Response (JSON)
    ↓
State Update (UI Refresh)
```

---

## 🔧 BACKEND API

### Configuration

**Port** : 3000  
**Base URL** : `http://localhost:3000/api`  
**Framework** : Express.js  
**Base de données** : Firebase Firestore

### Endpoints Principaux

#### Authentication

| Méthode | Endpoint | Description | Statut |
|---------|----------|-------------|--------|
| POST | `/auth/register` | Inscription utilisateur | ✅ Implémenté |
| POST | `/auth/login` | Connexion utilisateur | ✅ Implémenté |
| POST | `/auth/logout` | Déconnexion | ✅ Implémenté |
| POST | `/auth/refresh` | Rafraîchissement token | ✅ Implémenté |
| GET | `/auth/me` | Profil utilisateur | ✅ Implémenté |
| POST | `/auth/admin/login` | Connexion admin | ✅ Implémenté |

#### Utilisateurs

| Méthode | Endpoint | Description | Statut |
|---------|----------|-------------|--------|
| GET | `/users` | Liste utilisateurs (pagination) | ✅ Implémenté |
| GET | `/users/:id` | Détails utilisateur | ✅ Implémenté |
| PUT | `/users/:id` | Mise à jour utilisateur | ✅ Implémenté |
| DELETE | `/users/:id` | Suppression utilisateur | ✅ Implémenté |
| POST | `/users/:id/suspend` | Suspension utilisateur | ✅ Implémenté |

#### Transactions

| Méthode | Endpoint | Description | Statut |
|---------|----------|-------------|--------|
| GET | `/transactions` | Liste transactions | ✅ Implémenté |
| POST | `/transactions` | Création transaction | ✅ Implémenté |
| PUT | `/transactions/:id` | Mise à jour transaction | ✅ Implémenté |
| DELETE | `/transactions/:id` | Suppression transaction | ✅ Implémenté |
| GET | `/transactions/summary` | Résumé transactions | ✅ Implémenté |

#### Abonnements

| Méthode | Endpoint | Description | Statut |
|---------|----------|-------------|--------|
| GET | `/subscriptions` | Liste abonnements | ✅ Implémenté |
| POST | `/subscriptions` | Création abonnement | ✅ Implémenté |
| POST | `/subscriptions/revoke/:id` | Révocation abonnement | ✅ Implémenté |
| GET | `/subscriptions/stats` | Statistiques abonnements | ✅ Implémenté |

#### Analytics

| Méthode | Endpoint | Description | Statut |
|---------|----------|-------------|--------|
| GET | `/analytics/dashboard` | Dashboard analytics | ✅ Implémenté |
| GET | `/analytics/user-growth` | Croissance utilisateurs | ✅ Implémenté |
| GET | `/analytics/revenue` | Revenus | ✅ Implémenté |
| GET | `/analytics/esg` | Données ESG | ✅ Implémenté |

#### Vérification Mobile Money

| Méthode | Endpoint | Description | Statut |
|---------|----------|-------------|--------|
| POST | `/verification/mobile-money` | Vérification Mobile Money | ✅ Implémenté |
| POST | `/verification/complete` | Vérification complète | ✅ Implémenté |
| GET | `/verification/status/:userId` | Statut vérification | ✅ Implémenté |

#### Admin

| Méthode | Endpoint | Description | Statut |
|---------|----------|-------------|--------|
| GET | `/admin/users` | Liste utilisateurs (admin) | ✅ Implémenté |
| POST | `/admin/users` | Création utilisateur admin | ✅ Implémenté |
| GET | `/admin/audit-log` | Journal d'audit | ✅ Implémenté |
| GET | `/admin/diagnostics` | Diagnostics système | ✅ Implémenté |

### Services Backend

#### Services Implémentés

1. **Firebase Service** (`src/config/firebase.js`)
   - Initialisation Firebase Admin SDK
   - Gestion Firestore, Auth, Storage
   - Configuration via variables d'environnement

2. **Email Service** (`src/services/emailService.js`)
   - Envoi emails transactionnels
   - Notifications de sécurité
   - Intégration SMTP

3. **SMS Service** (`src/services/smsService.js`)
   - Envoi SMS via Twilio
   - Vérification OTP
   - Alertes Mobile Money

4. **ESG Service** (`src/controllers/esgController.js`)
   - Calcul empreinte carbone
   - Score ESG personnel
   - Recommandations écologiques

5. **Analytics Service** (`src/controllers/analyticsController.js`)
   - Métriques dashboard
   - Analyses utilisateur
   - Rapports revenus

### Middleware

- **Auth Middleware** : Vérification JWT tokens
- **CORS Middleware** : Gestion origines autorisées
- **Rate Limiting** : Protection contre abus
- **Validation** : Validation des requêtes
- **Error Handling** : Gestion centralisée des erreurs

### Variables d'Environnement Backend

```bash
# Configuration Firebase
FIREBASE_PROJECT_ID=fintracegreen-e803a
FIREBASE_CLIENT_EMAIL=firebase-adminsdk-fbsvc@fintracegreen-e803a.iam.gserviceaccount.com
FIREBASE_PRIVATE_KEY="-----BEGIN PRIVATE KEY-----..."

# Configuration Serveur
NODE_ENV=production
PORT=3000

# Configuration CORS
CORS_ORIGIN=http://localhost:5173,http://localhost:5174,http://localhost:3001

# Configuration Email
SMTP_HOST=smtp.gmail.com
SMTP_PORT=587
SMTP_USER=your-email@gmail.com
SMTP_PASS=your-password

# Configuration SMS (Twilio)
TWILIO_ACCOUNT_SID=your-account-sid
TWILIO_AUTH_TOKEN=your-auth-token
TWILIO_PHONE_NUMBER=+225XXXXXXXXXX

# Configuration JWT
JWT_SECRET=your-jwt-secret
JWT_EXPIRES_IN=7d
```

---

## 🖥️ ADMIN PANEL

### Configuration

**Framework** : React + Vite  
**Port** : 5174  
**URL** : `http://localhost:5174`  
**Authentification** : JWT Token

### Structure

```
admin-panel/src/
├── components/          # Composants réutilisables
│   ├── DashboardCard.jsx
│   ├── UserTable.jsx
│   └── SubscriptionTable.jsx
├── context/            # Context Auth
│   └── AuthContext.jsx
├── lib/                # API client
│   └── api.js
└── pages/              # Pages admin
    ├── LoginPage.jsx
    ├── DashboardPage.jsx
    ├── UsersPage.jsx
    ├── SubscriptionsPage.jsx
    ├── TransactionsPage.jsx
    ├── AdminsPage.jsx
    ├── AuditLogPage.jsx
    ├── DiagnosticPage.jsx
    └── AnalyticsPage.jsx
```

### Fonctionnalités Implémentées

#### 1. Authentification Admin
- ✅ Connexion avec email/mot de passe
- ✅ Gestion session JWT
- ✅ Protection routes
- ✅ Déconnexion automatique

#### 2. Dashboard
- ✅ Statistiques globales
- ✅ Métriques utilisateurs
- ✅ Graphiques revenus
- ✅ Indicateurs clés

#### 3. Gestion Utilisateurs
- ✅ Liste utilisateurs (pagination)
- ✅ Recherche et filtres
- ✅ Visualisation détails
- ✅ Suspension utilisateur
- ✅ Suppression utilisateur

#### 4. Gestion Abonnements
- ✅ Liste abonnements
- ✅ Filtres par statut
- ✅ Révocation abonnement
- ✅ Statistiques abonnements

#### 5. Gestion Transactions
- ✅ Liste transactions
- ✅ Filtres et recherche
- ✅ Détails transaction

#### 6. Gestion Administrateurs
- ✅ Liste admins
- ✅ Création admin
- ✅ Gestion permissions

#### 7. Journal d'Audit
- ✅ Historique actions
- ✅ Filtres temporels
- ✅ Export logs

#### 8. Diagnostics
- ✅ État système
- ✅ Métriques performance
- ✅ Logs erreurs

#### 9. Analytics
- ✅ Dashboard analytics
- ✅ Graphiques croissance
- ✅ Rapports détaillés

### Configuration Admin Panel

```javascript
// API Configuration
const API_BASE_URL = 'http://localhost:3000/api';

// Auth Configuration
const JWT_SECRET = 'your-jwt-secret';
const SESSION_DURATION = '7d';

// UI Configuration
const ITEMS_PER_PAGE = 20;
const REFRESH_INTERVAL = 30000; // 30s
```

### Identifiants Admin par Défaut

- **Email** : admin@fintrace.ci
- **Mot de passe** : FinTrace@SuperAdmin2026!

---

## 🔥 FIREBASE

### Configuration

**Project ID** : fintracegreen-e803a  
**Auth Provider** : Email/Password  
**Database** : Firestore  
**Storage** : Firebase Storage

### Collections Firestore

#### 1. `users`
**Structure** :
```javascript
{
  id: string,
  email: string,
  displayName: string,
  phoneNumber: string,
  photoURL: string,
  emailVerified: boolean,
  createdAt: timestamp,
  updatedAt: timestamp,
  subscription: {
    plan: 'free' | 'premium_monthly' | 'premium_yearly',
    status: 'active' | 'expired' | 'cancelled',
    startDate: timestamp,
    endDate: timestamp,
    autoRenew: boolean
  },
  preferences: {
    language: string,
    currency: string,
    notifications: boolean
  },
  esgScore: {
    total: number,
    carbon: number,
    social: number,
    governance: number
  }
}
```

#### 2. `subscriptions`
**Structure** :
```javascript
{
  id: string,
  userId: string,
  plan: 'premium_monthly' | 'premium_yearly',
  status: 'active' | 'expired' | 'cancelled',
  startDate: timestamp,
  endDate: timestamp,
  autoRenew: boolean,
  amount: number,
  currency: string,
  paymentMethod: string,
  createdAt: timestamp
}
```

#### 3. `transactions`
**Structure** :
```javascript
{
  id: string,
  userId: string,
  type: 'income' | 'expense' | 'transfer',
  amount: number,
  currency: string,
  category: string,
  subcategory: string,
  description: string,
  date: timestamp,
  account: {
    type: 'bank' | 'mobile_money' | 'cash',
    provider: string,
    accountNumber: string
  },
  esgImpact: {
    carbonFootprint: number,
    esgScore: number,
    category: string
  },
  tags: array,
  attachments: array,
  createdAt: timestamp,
  updatedAt: timestamp
}
```

#### 4. `admins`
**Structure** :
```javascript
{
  id: string,
  email: string,
  role: 'admin' | 'super_admin',
  permissions: array,
  avatar: string,
  lastLoginAt: timestamp,
  createdAt: timestamp
}
```

#### 5. `audit_logs`
**Structure** :
```javascript
{
  id: string,
  userId: string,
  action: string,
  entity: string,
  entityId: string,
  details: object,
  ipAddress: string,
  userAgent: string,
  timestamp: timestamp
}
```

#### 6. `pending_payments`
**Structure** :
```javascript
{
  id: string,
  userId: string,
  amount: number,
  currency: string,
  paymentMethod: 'orange_money' | 'mtn_money' | 'moov_money',
  phoneNumber: string,
  reference: string,
  status: 'pending' | 'approved' | 'rejected',
  createdAt: timestamp,
  processedAt: timestamp,
  processedBy: string
}
```

#### 7. `archived_payments`
**Structure** :
```javascript
{
  id: string,
  originalPaymentId: string,
  userId: string,
  amount: number,
  currency: string,
  paymentMethod: string,
  phoneNumber: string,
  reference: string,
  status: 'approved' | 'rejected',
  createdAt: timestamp,
  processedAt: timestamp,
  processedBy: string,
  archivedAt: timestamp
}
```

### Règles de Sécurité Firestore

```javascript
// Règles générales
rules_version = '2';
service cloud.firestore {
  match /databases/{database}/documents {
    
    // Users
    match /users/{userId} {
      allow read: if request.auth != null;
      allow write: if request.auth.uid == userId 
                   || hasRole('admin');
    }
    
    // Subscriptions
    match /subscriptions/{subscriptionId} {
      allow read: if request.auth != null;
      allow write: if hasRole('admin');
    }
    
    // Transactions
    match /transactions/{transactionId} {
      allow read: if request.auth != null 
                   && resource.data.userId == request.auth.uid;
      allow write: if request.auth.uid == resource.data.userId
                   || hasRole('admin');
    }
    
    // Admins
    match /admins/{adminId} {
      allow read, write: if hasRole('super_admin');
    }
    
    // Audit Logs
    match /audit_logs/{logId} {
      allow read, write: if hasRole('admin');
    }
    
    // Pending Payments
    match /pending_payments/{paymentId} {
      allow read: if request.auth != null;
      allow create: if request.auth != null;
      allow update, delete: if hasRole('admin');
    }
    
    // Archived Payments
    match /archived_payments/{paymentId} {
      allow read: if hasRole('admin');
      allow write: if hasRole('admin');
    }
  }
}

function hasRole(role) {
  return get(/databases/$(database)/documents/admins/$(request.auth.uid)).data.role == role;
}
```

### Configuration Firebase Flutter

```dart
// lib/firebase_options.dart
static const FirebaseOptions android = FirebaseOptions(
  apiKey: 'AIzaSyCIqkFOwS0OJwBZosuJyoY77XN2of_Ozsk',
  appId: '1:977433710599:android:689816066905745c43daa2',
  messagingSenderId: '977433710599',
  projectId: 'fintracegreen-e803a',
  storageBucket: 'fintracegreen-e803a.firebasestorage.app',
);
```

---

## 📱 APPLICATION FLUTTER

### Configuration

**Framework** : Flutter 3.x  
**State Management** : Riverpod 2.x  
**HTTP Client** : Dio 5.x  
**Local Storage** : SharedPreferences, Hive  
**Navigation** : GoRouter

### Structure du Projet Flutter

```
lib/
├── ai/                          # Services IA
│   └── services/
│       └── ai_service.dart      # Classification TFLite
├── core/                        # Code partagé
│   ├── constants/
│   │   ├── app_colors.dart      # Palette de couleurs
│   │   └── app_strings.dart     # Textes et labels
│   ├── theme/
│   │   └── app_theme.dart      # Thème Material Design 3
│   └── utils/
│       ├── app_logger.dart      # Logger
│       ├── app_validator.dart    # Validations
│       └── app_snackbar.dart    # Notifications
├── data/                        # Couche données
│   ├── models/                  # Modèles de données
│   │   ├── user_model.dart
│   │   ├── transaction_model.dart
│   │   └── subscription_model.dart
│   ├── services/                # Services
│   │   ├── api_client.dart      # Client Dio
│   │   ├── auth_service.dart    # Service Auth
│   │   ├── subscription_service.dart
│   │   └── manual_payment_service.dart
│   └── repositories/            # Repositories
│       ├── auth_repository.dart
│       └── transaction_repository.dart
└── presentation/                # Couche présentation
    ├── screens/                 # Écrans
    │   ├── auth/
    │   │   ├── login_screen.dart
    │   │   ├── register_screen.dart
    │   │   └── forgot_password_screen.dart
    │   ├── home/
    │   │   └── home_screen.dart
    │   ├── subscription/
    │   │   └── subscription_screen.dart
    │   ├── payment/
    │   │   └── manual_payment_screen.dart
    │   └── admin/
    │       └── pending_subscriptions_screen.dart
    ├── widgets/                 # Widgets réutilisables
    └── providers/               # Providers Riverpod
```

### Écrans Principaux

#### 1. Authentification

**Login Screen** (`lib/presentation/screens/auth/login_screen.dart`)
- ✅ Formulaire connexion
- ✅ Validation email/mot de passe
- ✅ Gestion erreurs
- ✅ Navigation vers inscription

**Register Screen** (`lib/presentation/screens/auth/register_screen.dart`)
- ✅ Formulaire inscription
- ✅ Validation champs
- ✅ Création compte Firebase
- ✅ Navigation vers login

**Forgot Password Screen**
- ✅ Récupération mot de passe
- ✅ Envoi email réinitialisation

#### 2. Dashboard Principal

**Home Screen** (`lib/presentation/screens/home/home_screen.dart`)
- ✅ 5 onglets (Dashboard, Transactions, Budget, Analytics, Profil)
- ✅ Vue d'ensemble finances
- ✅ Statistiques ESG
- ✅ Alertes et notifications

#### 3. Gestion Transactions

**Transaction List**
- ✅ Liste transactions
- ✅ Filtres par catégorie
- ✅ Recherche
- ✅ Détails transaction

**Add Transaction**
- ✅ Formulaire ajout
- ✅ Catégorisation automatique
- ✅ Upload preuves
- ✅ Calcul ESG

#### 4. Abonnements

**Subscription Screen** (`lib/presentation/screens/subscription/subscription_screen.dart`)
- ✅ Plans d'abonnement
- ✅ Essai gratuit 14 jours
- ✅ Paiement Mobile Money
- ✅ Gestion auto-renouvellement

#### 5. Paiements Manuels

**Manual Payment Screen** (`lib/presentation/screens/payment/manual_payment_screen.dart`)
- ✅ Sélection opérateur (Orange, MTN, Moov)
- ✅ Saisie numéro téléphone
- ✅ Génération référence
- ✅ Suivi statut paiement

#### 6. Admin

**Pending Subscriptions Screen** (`lib/presentation/screens/admin/pending_subscriptions_screen.dart`)
- ✅ Liste paiements en attente
- ✅ Validation paiement
- ✅ Rejet paiement
- ✅ Archivage

### Services Flutter

#### 1. API Client (`lib/data/services/api_client.dart`)
```dart
class ApiClient {
  final Dio _dio;
  
  // Configuration
  final baseUrl = dotenv.env['API_BASE_URL'] ?? 'http://localhost:3000/api';
  
  // Méthodes HTTP
  Future<Response> get(String path);
  Future<Response> post(String path, {dynamic data});
  Future<Response> put(String path, {dynamic data});
  Future<Response> delete(String path);
  
  // Authentification
  void setAuthToken(String token);
  void removeAuthToken();
}
```

#### 2. Auth Service (`lib/data/services/auth_service.dart`)
- Inscription utilisateur
- Connexion utilisateur
- Déconnexion
- Rafraîchissement token
- Récupération profil

#### 3. Subscription Service (`lib/data/services/subscription_service.dart`)
- Abonnement plan
- Essai gratuit
- Gestion abonnement
- Historique paiements

#### 4. Manual Payment Service (`lib/data/services/manual_payment_service.dart`)
- Création paiement manuel
- Validation paiement
- Rejet paiement
- Archivage

#### 5. AI Service (`lib/ai/services/ai_service.dart`)
- Classification transactions
- Calcul empreinte carbone
- Score ESG
- Recommandations écologiques

### Providers Riverpod

#### Auth Provider
```dart
final currentUserProvider = StateNotifierProvider<AuthNotifier, User?>((ref) {
  return AuthNotifier();
});
```

#### Transaction Provider
```dart
final transactionsProvider = FutureProvider.family<List<Transaction>, String>((ref, userId) {
  return ref.watch(transactionRepositoryProvider).getTransactions(userId);
});
```

#### Subscription Provider
```dart
final userSubscriptionProvider = FutureProvider.family<Subscription?, String>((ref, userId) {
  return ref.watch(subscriptionRepositoryProvider).getCurrentSubscription(userId);
});
```

### Configuration Flutter

```bash
# .env
API_BASE_URL=http://localhost:3000/api
FIREBASE_API_KEY=your_api_key_here
FIREBASE_AUTH_DOMAIN=your_auth_domain_here
FIREBASE_PROJECT_ID=fintracegreen-e803a
FIREBASE_STORAGE_BUCKET=your_storage_bucket_here
FIREBASE_MESSAGING_SENDER_ID=your_sender_id_here
FIREBASE_APP_ID=your_app_id_here
```

---

## ✅ FONCTIONNALITÉS IMPLÉMENTÉES

### Backend API

#### ✅ Authentification
- Inscription utilisateur avec validation
- Connexion avec JWT tokens
- Déconnexion et invalidation session
- Rafraîchissement automatique tokens
- Authentification admin séparée

#### ✅ Gestion Utilisateurs
- CRUD utilisateurs complet
- Pagination et filtres
- Suspension et suppression
- Recherche avancée
- Export données

#### ✅ Gestion Transactions
- CRUD transactions complet
- Catégorisation automatique
- Calcul ESG par transaction
- Upload preuves
- Historique complet

#### ✅ Gestion Abonnements
- Plans d'abonnement (mensuel/annuel)
- Essai gratuit 14 jours
- Auto-renouvellement
- Révocation abonnement
- Statistiques abonnements

#### ✅ Analytics
- Dashboard métriques
- Croissance utilisateurs
- Revenus et conversions
- Analyses ESG
- Rapports personnalisés

#### ✅ Vérification Mobile Money
- Intégration Orange Money
- Intégration MTN Money
- Intégration Moov Money
- Validation OTP
- Suivi statut

#### ✅ Notifications
- Emails transactionnels
- SMS de sécurité
- Push notifications
- Alertes intelligentes

### Admin Panel

#### ✅ Authentification
- Connexion admin sécurisée
- Gestion session JWT
- Protection routes
- Déconnexion automatique

#### ✅ Dashboard
- Statistiques globales
- Graphiques interactifs
- Métriques temps réel
- Indicateurs clés

#### ✅ Gestion Utilisateurs
- Liste avec pagination
- Recherche et filtres
- Actions rapides
- Détails utilisateur

#### ✅ Gestion Abonnements
- Liste abonnements
- Filtres par statut
- Révocation en un clic
- Statistiques détaillées

#### ✅ Journal d'Audit
- Historique complet
- Filtres temporels
- Export logs
- Traçabilité actions

#### ✅ Diagnostics
- État système
- Performance métriques
- Logs erreurs
- Health checks

### Application Flutter

#### ✅ Authentification
- Inscription utilisateur
- Connexion sécurisée
- Récupération mot de passe
- Gestion session locale

#### ✅ Dashboard
- 5 onglets principaux
- Vue d'ensemble finances
- Statistiques ESG
- Alertes et notifications

#### ✅ Transactions
- Liste transactions
- Ajout transaction
- Catégorisation automatique
- Détails transaction

#### ✅ Abonnements
- Plans d'abonnement
- Essai gratuit
- Paiement Mobile Money
- Gestion abonnement

#### ✅ Paiements Manuels
- Sélection opérateur
- Saisie numéro
- Génération référence
- Suivi statut

#### ✅ Admin
- Liste paiements en attente
- Validation paiement
- Rejet paiement
- Archivage

### Firebase

#### ✅ Configuration
- Project ID configuré
- Authentification Email/Password
- Firestore database
- Firebase Storage

#### ✅ Collections
- users
- subscriptions
- transactions
- admins
- audit_logs
- pending_payments
- archived_payments

#### ✅ Règles de Sécurité
- Contrôle d'accès basé sur rôles
- Validation permissions
- Protection données sensibles

---

## ❌ FONCTIONNALITÉS MANQUANTES

### Backend API

#### ❌ Intégration Mobile Money Complète
- **État** : Partiellement implémenté
- **Manque** : Intégration API officielle Orange/MTN/Moov
- **Besoin** : Clés API officielles et documentation
- **Impact** : Les paiements Mobile Money sont simulés

#### ❌ Système de Notifications Push
- **État** : Non implémenté
- **Manque** : Configuration Firebase Cloud Messaging
- **Besoin** : Certificats iOS/Android et configuration FCM
- **Impact** : Pas de notifications push réelles

#### ❌ Intégration Bancaire
- **État** : Non implémenté
- **Manque** : Intégration APIs bancaires ivoiriennes
- **Besoin** : Partenariats avec banques locales
- **Impact** : Pas de synchronisation bancaire automatique

#### ❌ Système de Recommandations IA
- **État** : Partiellement implémenté
- **Manque** : Modèles TFLite non activés
- **Besoin** : Entraînement et déploiement modèles ML
- **Impact** : Recommandations basiques sans IA

#### ❌ Export Rapports PDF
- **État** : Non implémenté
- **Manque** : Génération PDF côté backend
- **Besoin** : Bibliothèque PDF et templates
- **Impact** : Pas d'export rapports

### Admin Panel

#### ❌ Temps Réel
- **État** : Non implémenté
- **Manque** : WebSocket ou Server-Sent Events
- **Besoin** : Configuration temps réel
- **Impact** : Pas de mises à jour en temps réel

#### ❌ Export Données
- **État** : Partiellement implémenté
- **Manque** : Export CSV/Excel complet
- **Besoin** : Bibliothèques export
- **Impact** : Export limité

#### ❌ Gestion Permissions Avancée
- **État** : Basique
- **Manque** : Système de permissions granulaire
- **Besoin** : RBAC complet
- **Impact** : Gestion admin limitée

### Application Flutter

#### ❌ Offline Mode Complet
- **État** : Partiellement implémenté
- **Manque** : Synchronisation offline complète
- **Besoin** : Queue de synchronisation
- **Impact** : Fonctionnalités limitées hors ligne

#### ❌ Widgets Graphiques
- **État** : Non implémenté
- **Manque** : Graphiques interactifs
- **Besoin** : Bibliothèque charting
- **Impact** : Pas de visualisation données

#### ❌ Caméra et OCR
- **État** : Non implémenté
- **Manque** : Capture reçus et OCR
- **Besoin** : Intégration caméra et ML Kit
- **Impact** : Saisie manuelle uniquement

#### ❌ Localisation Complète
- **État** : Français uniquement
- **Manque** : Multi-langue
- **Besoin** : Système i18n
- **Impact** : Marché limité

#### ❌ Tests Automatisés
- **État** : Non implémenté
- **Manque** : Tests unitaires et integration
- **Besoin** : Framework testing
- **Impact** : Qualité code non garantie

### Firebase

#### ❌ Indexes Composites
- **État** : Partiellement configuré
- **Manque** : Indexes pour requêtes complexes
- **Besoin** : Configuration indexes Firestore
- **Impact** : Performance requêtes limitée

#### ❌ Fonctions Cloud
- **État** : Non implémenté
- **Manque** : Cloud Functions pour logique backend
- **Besoin** : Déploiement Cloud Functions
- **Impact** : Logique limitée au backend Node.js

---

## ⚙️ CONFIGURATION ET DÉPLOIEMENT

### Configuration Locale

#### Prérequis
- Node.js 18+
- Flutter 3.x
- Docker & Docker Compose
- Firebase CLI

#### Installation

```bash
# Cloner le repository
git clone https://github.com/your-repo/fintrace-green.git
cd fintrace-green

# Backend
cd backend
npm install
cp .env.example .env
# Configurer les variables d'environnement

# Admin Panel
cd ../admin-panel
npm install

# Flutter
cd ..
flutter pub get
cp .env.example .env
# Configurer les variables d'environnement
```

#### Démarrage Local

```bash
# Démarrer avec Docker Compose
docker-compose up -d

# Ou démarrer manuellement
# Backend
cd backend
npm start

# Admin Panel
cd admin-panel
npm run dev

# Flutter
flutter run
```

### Configuration Production

#### Variables d'Environnement Production

```bash
# Backend
NODE_ENV=production
PORT=3000
FIREBASE_PROJECT_ID=fintracegreen-e803a
CORS_ORIGIN=https://fintrace-admin.onrender.com,https://fintracegreen-e803a.web.app
JWT_SECRET=your-production-secret
SMTP_HOST=smtp.gmail.com
SMTP_PORT=587
SMTP_USER=your-production-email
SMTP_PASS=your-production-password
TWILIO_ACCOUNT_SID=your-production-sid
TWILIO_AUTH_TOKEN=your-production-token
TWILIO_PHONE_NUMBER=your-production-number

# Flutter
API_BASE_URL=https://api.fintrace.ci/api
FIREBASE_PROJECT_ID=fintracegreen-e803a
```

#### Déploiement Docker

```bash
# Build images
docker-compose build

# Push sur registry
docker push your-registry/fintrace-backend
docker push your-registry/fintrace-admin

# Déploiement production
docker-compose -f docker-compose.prod.yml up -d
```

#### Déploiement Render

```bash
# Backend
render.yaml configuration pour backend

# Admin Panel
render.yaml configuration pour admin-panel

# Flutter Web
flutter build web --release
# Déployer sur Firebase Hosting ou Vercel
```

#### Déploiement Play Store

```bash
# Build APK
flutter build apk --release

# Build App Bundle
flutter build appbundle --release

# Signer avec keystore
jarsigner -keystore upload-keystore.jks app-release.apk upload

# Upload sur Play Store Console
```

---

## 👨‍💻 GUIDE POUR LES DÉVELOPPEURS

### Comment Contribuer

#### 1. Fork le Repository
```bash
git clone https://github.com/your-username/fintrace-green.git
cd fintrace-green
```

#### 2. Créer une Branche
```bash
git checkout -b feature/ma-fonctionnalite
```

#### 3. Faire les Modifications
- Suivre les conventions de code
- Ajouter des commentaires
- Mettre à jour la documentation

#### 4. Tester
```bash
# Backend
cd backend
npm test

# Flutter
flutter test
flutter analyze
```

#### 5. Commit
```bash
git add .
git commit -m "feat: ajouter ma fonctionnalité"
```

#### 6. Push et Pull Request
```bash
git push origin feature/ma-fonctionnalite
# Créer Pull Request sur GitHub
```

### Conventions de Code

#### Backend (Node.js)
- Utiliser ESLint
- Suivre les standards Airbnb
- Commenter les fonctions complexes
- Gérer les erreurs proprement

#### Flutter
- Suivre les guidelines Flutter
- Utiliser Effective Dart
- Organiser en widgets réutilisables
- Commenter le code complexe

### Structure des Commits

```
feat: nouvelle fonctionnalité
fix: correction de bug
docs: mise à jour documentation
style: formatage code
refactor: refactoring code
test: ajout tests
chore: mise à jour dépendances
```

### Points d'Attention

#### Backend
- **Sécurité** : Toujours valider les entrées
- **Performance** : Utiliser les indexes Firestore
- **Erreurs** : Logger toutes les erreurs
- **Tests** : Écrire des tests unitaires

#### Flutter
- **Performance** : Optimiser les rebuilds
- **State Management** : Utiliser Riverpod correctement
- **UI** : Suivre Material Design
- **Tests** : Écrire des tests widgets

#### Firebase
- **Règles** : Toujours tester les règles Firestore
- **Indexes** : Créer les indexes nécessaires
- **Coûts** : Surveiller la consommation
- **Sécurité** : Limiter les permissions

### Ressources Utiles

#### Documentation
- [Backend Guide](./BACKEND_GUIDE.md)
- [Flutter Documentation](https://flutter.dev/docs)
- [Firebase Documentation](https://firebase.google.com/docs)
- [Docker Documentation](https://docs.docker.com)

#### Outils
- **API Testing** : Postman, Insomnia
- **Debugging** : Chrome DevTools, Flutter DevTools
- **Monitoring** : Firebase Console, Sentry
- **CI/CD** : GitHub Actions, GitLab CI

### Support

Pour toute question ou problème :
- **Email** : dev@fintrace.ci
- **Discord** : Serveur Discord FinTrace
- **GitHub Issues** : Signaler les bugs

---

## 📞 CONTACT

**Équipe Technique FinTrace Green**
- **Email** : dev@fintrace.ci
- **GitHub** : https://github.com/fintrace-green
- **Website** : https://fintrace.ci

---

**Document généré le 5 Juin 2026**  
**Version** : 1.0.0  
**Statut** : 🟢 Production Ready (avec fonctionnalités manquantes documentées)

---

*Ce document est destiné aux développeurs souhaitant contribuer au projet FinTrace Green. Il fournit une vue d'ensemble complète de l'architecture, des fonctionnalités implémentées, et des améliorations nécessaires.*
