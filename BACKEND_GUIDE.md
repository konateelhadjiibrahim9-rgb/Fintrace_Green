# Guide du Backend & Panneau d'Administration FinTrace

## Architecture Complète

```
fin_trace/
├── lib/                    # App Flutter (mobile)
├── backend/                # API REST Node.js/Express
│   ├── src/
│   │   ├── index.js           # Point d'entrée serveur
│   │   ├── config/
│   │   │   └── firebase.js    # Firebase Admin SDK
│   │   ├── middleware/
│   │   │   ├── auth.js        # Auth JWT + Firebase
│   │   │   ├── errorHandler.js
│   │   │   └── rateLimiter.js
│   │   ├── routes/
│   │   │   ├── auth.routes.js
│   │   │   ├── admin.routes.js
│   │   │   ├── users.routes.js
│   │   │   ├── transactions.routes.js
│   │   │   ├── subscriptions.routes.js
│   │   │   └── analytics.routes.js
│   │   ├── controllers/       # Logique de requête
│   │   ├── services/          # Logique métier
│   │   └── scripts/
│   │       └── seedAdmin.js   # Création admin initial
│   ├── package.json
│   └── .env.example
├── admin-panel/            # Panneau d'admin React
│   ├── src/
│   │   ├── App.jsx
│   │   ├── context/AuthContext.jsx
│   │   ├── lib/api.js
│   │   ├── components/
│   │   │   ├── Layout.jsx
│   │   │   └── StatCard.jsx
│   │   └── pages/
│   │       ├── LoginPage.jsx
│   │       ├── DashboardPage.jsx
│   │       ├── UsersPage.jsx
│   │       ├── UserDetailPage.jsx
│   │       ├── SubscriptionsPage.jsx
│   │       ├── TransactionsPage.jsx
│   │       ├── AdminsPage.jsx
│   │       ├── AuditLogPage.jsx
│   │       └── SettingsPage.jsx
│   ├── package.json
│   └── vite.config.js
└── firestore.rules         # Règles de sécurité Firestore
```

---

## 1. Configuration du Backend

### Prérequis

- **Node.js** >= 18.0.0
- **Firebase Admin SDK** (clé de service)
- Projet Firebase `appfintrace-4dcdc`

### Installation

```bash
cd backend
npm install
```

### Configuration de l'environnement

Copiez `.env.example` vers `.env` et remplissez les variables :

```bash
cp .env.example .env
```

**Variables requises :**

| Variable | Description |
|----------|-------------|
| `PORT` | Port du serveur (défaut: 3000) |
| `JWT_SECRET` | Clé secrète JWT (générer avec `openssl rand -base64 64`) |
| `FIREBASE_PROJECT_ID` | `appfintrace-4dcdc` |
| `FIREBASE_CLIENT_EMAIL` | Email du compte de service Firebase |
| `FIREBASE_PRIVATE_KEY` | Clé privée du compte de service Firebase |
| `ADMIN_DEFAULT_EMAIL` | Email du super admin par défaut |
| `ADMIN_DEFAULT_PASSWORD` | Mot de passe du super admin par défaut |

### Obtenir les clés Firebase Admin SDK

1. Allez sur **Firebase Console** → Paramètres du projet → **Comptes de service**
2. Cliquez sur **"Générer une nouvelle clé privée"**
3. Copiez `client_email` et `private_key` dans votre `.env`

### Créer le compte super administrateur

```bash
npm run seed:admin
```

Affichera :
```
✅ Super Admin créé avec succès!
   📧 Email: admin@fintrace.ci
   🔑 Mot de passe: <ADMIN_DEFAULT_PASSWORD>
   🆔 ID: xxxxxxxxxx
⚠️  IMPORTANT: Changez le mot de passe après la première connexion!
```

### Démarrer le serveur

```bash
# Développement (avec hot reload)
npm run dev

# Production
npm start
```

Le serveur démarre sur `http://localhost:3000`.

---

## 2. API REST - Endpoints

### Authentification

| Méthode | Route | Description | Auth |
|---------|-------|-------------|------|
| `POST` | `/api/auth/register` | Inscription utilisateur | Non |
| `POST` | `/api/auth/login` | Connexion utilisateur | Non |
| `POST` | `/api/auth/admin/login` | Connexion admin | Non |
| `GET` | `/api/auth/me` | Profil connecté | Oui |
| `POST` | `/api/auth/logout` | Déconnexion | Oui |

### Administration (Admin requis)

| Méthode | Route | Description | Rôle |
|---------|-------|-------------|------|
| `GET` | `/api/admin` | Liste des admins | Admin |
| `POST` | `/api/admin` | Créer un admin | Super Admin |
| `PUT` | `/api/admin/:id` | Modifier un admin | Super Admin |
| `DELETE` | `/api/admin/:id` | Supprimer un admin | Super Admin |
| `GET` | `/api/admin/audit-logs` | Journal d'audit | Admin |
| `PUT` | `/api/admin/change-password` | Changer mot de passe | Admin |

### Gestion des utilisateurs (Admin requis)

| Méthode | Route | Description |
|---------|-------|-------------|
| `GET` | `/api/users?page=1&limit=20&status=active` | Liste paginée |
| `GET` | `/api/users/:id` | Détail d'un utilisateur |
| `PUT` | `/api/users/:id` | Modifier (statut, rôle) |
| `DELETE` | `/api/users/:id` | Supprimer (soft delete) |
| `GET` | `/api/users/:id/activity` | Journal d'activité |

### Abonnements (Admin requis)

| Méthode | Route | Description |
|---------|-------|-------------|
| `GET` | `/api/subscriptions` | Liste des abonnements |
| `GET` | `/api/subscriptions/stats` | Statistiques |
| `GET` | `/api/subscriptions/:id` | Détail |
| `PUT` | `/api/subscriptions/:id` | Modifier |
| `POST` | `/api/subscriptions/grant/:userId` | Accorder Premium |
| `POST` | `/api/subscriptions/revoke/:userId` | Révoquer Premium |

### Transactions (Admin requis)

| Méthode | Route | Description |
|---------|-------|-------------|
| `GET` | `/api/transactions` | Toutes les transactions |
| `GET` | `/api/transactions/stats` | Statistiques globales |
| `GET` | `/api/transactions/:userId/:id` | Détail |

### Analytics (Admin requis)

| Méthode | Route | Description |
|---------|-------|-------------|
| `GET` | `/api/analytics/dashboard` | Stats globales |
| `GET` | `/api/analytics/user-growth?period=30d` | Croissance utilisateurs |
| `GET` | `/api/analytics/revenue?period=30d` | Rapport de revenus |
| `GET` | `/api/analytics/system-health` | Santé du système |

### Santé

| Méthode | Route | Description |
|---------|-------|-------------|
| `GET` | `/api/health` | Health check |

---

## 3. Sécurité

### Authentification double

- **Utilisateurs mobiles** : Firebase ID Token vérifié via Firebase Admin SDK
- **Administrateurs** : JWT signé avec `JWT_SECRET`, mot de passe hashé bcrypt

### Middleware d'autorisation

```
authenticateUser → Vérifie JWT ou Firebase Token
requireAdmin     → Vérifie role === 'admin' ou 'superadmin'
requireSuperAdmin → Vérifie role === 'superadmin'
```

### Règles Firestore

- Collections `admins` et `admin_audit_logs` : `allow read, write: if false`
  - Accessibles **uniquement** via Firebase Admin SDK (backend)
- Collections utilisateur : accès limité à l'utilisateur propriétaire
- Backend utilise Admin SDK qui **bypass** toutes les règles Firestore

### Rate Limiting

- **API générale** : 100 requêtes / 15 min
- **Auth endpoints** : 10 tentatives / 15 min

### Sécurité supplémentaire

- **Helmet** : Headers HTTP sécurisés
- **CORS** : Origines autorisées configurables
- **Input validation** : Champs autorisés filtrés
- **Soft delete** : Pas de suppression physique des données

---

## 4. Panneau d'Administration

### Installation

```bash
cd admin-panel
npm install
```

### Démarrage

```bash
npm run dev
```

Le panneau démarre sur `http://localhost:5173`.

### Pages du panneau

| Page | Route | Fonctionnalités |
|------|-------|-----------------|
| **Login** | `/login` | Connexion sécurisée admin |
| **Dashboard** | `/` | Stats globales, graphiques croissance/revenus |
| **Utilisateurs** | `/users` | Liste, recherche, filtres, suspension, Premium |
| **Détail utilisateur** | `/users/:id` | Profil complet, stats, actions |
| **Abonnements** | `/subscriptions` | Liste, stats, révocation |
| **Transactions** | `/transactions` | Vue globale, filtres, statistiques |
| **Administrateurs** | `/admins` | CRUD admins (Super Admin) |
| **Journal d'audit** | `/audit-log` | Historique des actions admin |
| **Paramètres** | `/settings` | Mot de passe, santé système |

### Fonctionnalités du Dashboard

- **Cartes statistiques** : Utilisateurs, Premium, Transactions, Revenus
- **Graphique de croissance** : Nouveaux utilisateurs (30 jours)
- **Graphique de revenus** : Évolution des revenus (30 jours)
- **Stats secondaires** : Actifs, Suspendus, Volume, Moyenne/utilisateur

### Gestion des utilisateurs

- **Recherche** par nom ou email
- **Filtrage** par statut (actif, suspendu, supprimé)
- **Actions** :
  - Voir le profil détaillé
  - Accorder Premium (durée configurable)
  - Suspendre / Réactiver
  - Supprimer (soft delete)

### Rôles administrateurs

| Rôle | Permissions |
|------|-------------|
| `superadmin` | Toutes les permissions + gestion des admins |
| `admin` | Lecture/écriture utilisateurs, abonnements, analytics |

---

## 5. Collections Firestore

| Collection | Accès Client | Accès Backend | Description |
|------------|-------------|---------------|-------------|
| `users` | Propriétaire | Admin SDK | Profils utilisateurs |
| `users/{id}/transactions` | Propriétaire | Admin SDK | Transactions |
| `users/{id}/budgets` | Propriétaire | Admin SDK | Budgets |
| `subscriptions` | Propriétaire | Admin SDK | Abonnements |
| `admins` | **Interdit** | Admin SDK | Comptes admin |
| `admin_audit_logs` | **Interdit** | Admin SDK | Journal d'audit |
| `activity_logs` | Lecture propriétaire | Admin SDK | Activités |

---

## 6. Déploiement

### Backend (Production)

Options recommandées :
- **Google Cloud Run** (serverless, scale auto)
- **Railway** (simple, abordable)
- **Render** (gratuit pour commencer)
- **Heroku** (classique)

```bash
# Build et déploiement exemple avec Railway
railway up
```

### Admin Panel (Production)

```bash
cd admin-panel
npm run build
```

Le dossier `dist/` peut être déployé sur :
- **Netlify**
- **Vercel**
- **Firebase Hosting**

---

## 7. Guide de Démarrage Rapide

```bash
# 1. Configurer le backend
cd backend
npm install
cp .env.example .env
# Remplir les variables dans .env

# 2. Créer le super admin
npm run seed:admin

# 3. Démarrer le backend
npm run dev

# 4. Dans un autre terminal, configurer l'admin panel
cd admin-panel
npm install

# 5. Démarrer l'admin panel
npm run dev

# 6. Ouvrir http://localhost:5173 et se connecter avec :
#    Email: admin@fintrace.ci
#    Mot de passe: <ADMIN_DEFAULT_PASSWORD>
```

---

**Version :** 1.0.0  
**Dernière mise à jour :** 12 février 2026
