# Guide de Déploiement Production - Render (Gratuit)

Ce guide explique comment déployer le backend et l'espace administrateur de FinTrace sur Render (hébergement gratuit).

## Architecture de Déploiement

```
┌─────────────────────────────────────────────────────────────┐
│                     RENDER (Gratuit)                        │
│  ┌─────────────────────┐    ┌──────────────────────────┐   │
│  │  fintrace-backend   │    │    fintrace-admin        │   │
│  │   (Node.js API)     │◄───│   (React Static Site)    │   │
│  │   URL: *.onrender.com    │   URL: *.onrender.com    │   │
│  └─────────────────────┘    └──────────────────────────┘   │
│            │                          │                     │
│            ▼                          ▼                     │
│  ┌──────────────────────────────────────────────────────┐   │
│  │              Firebase (Firestore, Auth)             │   │
│  └──────────────────────────────────────────────────────┘   │
└─────────────────────────────────────────────────────────────┘
```

## Prérequis

1. Compte GitHub avec le projet FinTrace poussé
2. Compte Render (créé sur https://render.com)
3. Clé Firebase Admin SDK

## Étape 1 : Préparer Firebase Admin SDK

### Option A - Utiliser le fichier existant (serviceAccountKey.json)

Le fichier `backend/serviceAccountKey.json` existe déjà. Vous devez encoder son contenu en base64 pour Render :

```bash
# Sous Windows (PowerShell)
[Convert]::ToBase64String([IO.File]::ReadAllBytes("backend/serviceAccountKey.json"))

# Sous Linux/Mac
base64 backend/serviceAccountKey.json
```

### Option B - Utiliser les variables d'environnement

Récupérez les valeurs du fichier `serviceAccountKey.json` :
- `client_email`
- `private_key`

## Étape 2 : Déployer le Backend

### Méthode 1 : Déploiement Automatique via render.yaml (Recommandé)

1. Connectez-vous à Render : https://dashboard.render.com
2. Cliquez sur **"Blueprints"** dans le menu
3. Cliquez sur **"New Blueprint Instance"**
4. Sélectionnez votre repository GitHub **FINTRACE_GREEN**
5. Cliquez sur **"Apply"**

Render créera automatiquement :
- Le service web `fintrace-backend`
- Le site statique `fintrace-admin`

### Méthode 2 : Déploiement Manuel

#### 2.1 Créer le Web Service (Backend)

1. Dans Render Dashboard, cliquez sur **"New +"** → **"Web Service"**
2. Connectez votre repository GitHub
3. Configurez :
   - **Name** : `fintrace-backend`
   - **Runtime** : `Node`
   - **Build Command** : `cd backend && npm install`
   - **Start Command** : `cd backend && npm start`
   - **Plan** : `Free`

4. Cliquez sur **"Advanced"** et ajoutez les variables d'environnement :

| Clé | Valeur | Description |
|-----|--------|-------------|
| `NODE_ENV` | `production` | Environnement |
| `FIREBASE_PROJECT_ID` | `fintracegreen-e803a` | ID Firebase |
| `FIREBASE_CLIENT_EMAIL` | `firebase-adminsdk-...` | Email service account |
| `FIREBASE_PRIVATE_KEY` | `-----BEGIN PRIVATE KEY...` | Clé privée (avec \n) |
| `JWT_SECRET` | `votre-secret-jwt` | Secret JWT aléatoire |
| `ADMIN_DEFAULT_EMAIL` | `admin@fintrace.ci` | Email admin par défaut |
| `ADMIN_DEFAULT_PASSWORD` | `MotDePasse123!` | Mot de passe admin |
| `CORS_ORIGIN` | `https://fintrace-admin.onrender.com` | URL admin panel |

5. Cliquez sur **"Create Web Service"**

#### 2.2 Vérifier le déploiement

Attendez que le build se termine (2-3 minutes), puis testez :

```bash
curl https://fintrace-backend-XXXX.onrender.com/api/health
```

Réponse attendue :
```json
{
  "status": "ok",
  "service": "FinTrace API",
  "version": "1.0.0",
  "timestamp": "2024-...",
  "environment": "production"
}
```

## Étape 3 : Déployer l'Admin Panel

### 3.1 Créer le Static Site

1. Dans Render Dashboard, cliquez sur **"New +"** → **"Static Site"**
2. Connectez votre repository GitHub
3. Configurez :
   - **Name** : `fintrace-admin`
   - **Runtime** : `Node`
   - **Build Command** : `cd admin-panel && npm install && npm run build`
   - **Publish Directory** : `admin-panel/dist`
   - **Plan** : `Free`

4. Ajoutez la variable d'environnement :
   - **VITE_API_URL** : `https://fintrace-backend-XXXX.onrender.com/api`
   (Remplacez par l'URL réelle de votre backend)

5. Cliquez sur **"Create Static Site"**

### 3.2 Configurer les Redirections

Dans les paramètres du site statique, ajoutez une règle de redirection :
- **Source** : `/api/*`
- **Destination** : `https://fintrace-backend-XXXX.onrender.com/api/:splat`

## Étape 4 : Configuration Finale

### 4.1 Mettre à jour le CORS du Backend

Dans les variables d'environnement du backend, assurez-vous que `CORS_ORIGIN` contient l'URL de l'admin panel :

```
CORS_ORIGIN=https://fintrace-admin-XXXX.onrender.com
```

Redéployez le backend après modification.

### 4.2 Initialiser l'Administrateur

Exécutez le script de création d'admin (une seule fois) :

```bash
# En local avec les variables de production
set FIREBASE_CLIENT_EMAIL=your-email
set FIREBASE_PRIVATE_KEY=your-key
set FIREBASE_PROJECT_ID=fintracegreen-e803a
node backend/src/scripts/seedAdmin.js
```

Ou utilisez l'API directement :

```bash
curl -X POST https://fintrace-backend-XXXX.onrender.com/api/admin/setup \
  -H "Content-Type: application/json" \
  -d '{"email":"admin@fintrace.ci","password":"MotDePasse123!","secret":"your-admin-secret"}'
```

## Étape 5 : Accéder aux Services

| Service | URL | Description |
|---------|-----|-------------|
| Backend API | `https://fintrace-backend-XXXX.onrender.com` | API REST |
| Admin Panel | `https://fintrace-admin-XXXX.onrender.com` | Interface Admin |
| Health Check | `/api/health` | Vérification état |

## Limitations du Plan Gratuit Render

- **Backend** : S'endort après 15 min d'inactivité (démarrage ~30 sec)
- **Admin Panel** : Toujours disponible (CDN)
- **Bande passante** : 100 GB/mois
- **Builds** : 500 min/mois

## Dépannage

### Le backend ne démarre pas

1. Vérifiez les logs dans Render Dashboard → Service → Logs
2. Assurez-vous que `FIREBASE_PRIVATE_KEY` contient les sauts de ligne comme `\n`
3. Vérifiez que `serviceAccountKey.json` est présent ou les variables Firebase sont définies

### CORS errors dans l'admin panel

1. Vérifiez que `CORS_ORIGIN` contient l'URL exacte de l'admin panel
2. Redéployez le backend après modification des variables

### 401 Unauthorized

1. Vérifiez que l'admin a été créé via le script seedAdmin
2. Vérifiez le JWT_SECRET (doit être identique à la création)

## Mise à Jour

Pour mettre à jour le déploiement :

1. Poussez les modifications sur GitHub
2. Render redéploie automatiquement

Ou manuellement dans Render Dashboard :
- Service → **"Manual Deploy"** → **"Deploy latest commit"**

## Ressources

- [Render Documentation](https://render.com/docs)
- [Firebase Admin SDK](https://firebase.google.com/docs/admin/setup)
- [FinTrace GitHub Repository](https://github.com/votre-repo/FINTRACE_GREEN)

---

**Note** : Ce guide utilise l'infrastructure gratuite de Render. Pour une production à grande échelle, envisagez un plan payant pour éviter la mise en veille du backend.
