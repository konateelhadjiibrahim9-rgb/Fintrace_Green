# 🚀 Guide de Déploiement Complet - FinTrace

Ce guide explique comment déployer l'ensemble du projet (backend, admin panel, et application mobile) sur des infrastructures gratuites.

## 📋 Architecture de Déploiement

| Composant | Plateforme | URL de production | Statut |
|-----------|------------|-------------------|--------|
| **Backend API** | Render (Web Service) | `https://fintrace-api.onrender.com` | Gratuit |
| **Admin Panel** | Render (Static Site) | `https://fintrace-admin.onrender.com` | Gratuit |
| **App Mobile** | Firebase Hosting | `https://fintracegreen-e803a.web.app` | Gratuit |
| **Base de données** | Firebase Firestore | Inclus dans Firebase | Gratuit |

---

## Phase 1: Préparation (5 minutes)

### 1.1 Prérequis

- Compte GitHub avec le projet poussé
- Compte Render (https://render.com) - Gratuit
- Compte Firebase (https://console.firebase.google.com) - Déjà configuré
- Clé SSH pour Git (recommandé)

### 1.2 Variables d'environnement nécessaires

Exécutez ce script pour obtenir vos variables Firebase :

```bash
cd backend
node ..\scripts\prepare-render-env.js
```

**Variables critiques à copier dans Render Dashboard :**

```env
# Firebase (depuis serviceAccountKey.json)
FIREBASE_PROJECT_ID=fintracegreen-e803a
FIREBASE_CLIENT_EMAIL=firebase-adminsdk-xxxxx@fintracegreen-e803a.iam.gserviceaccount.com
FIREBASE_PRIVATE_KEY="-----BEGIN PRIVATE KEY-----\nMIIEvQIBADANBgkqhkiG9w0BAQEFAASCBKcwggSjAgEAAoIBAQC...\n-----END PRIVATE KEY-----\n"

# Sécurité (générez un secret fort)
JWT_SECRET=remplacez_par_un_secret_de_32_caracteres_min!
ADMIN_EMAIL=admin@fintrace.ci
ADMIN_PASSWORD=remplacez_par_un_mot_de_passe_securise

# Configuration
NODE_ENV=production
PORT=10000
CORS_ORIGIN=*
```

---

## Phase 2: Déploiement du Backend (10 minutes)

### 2.1 Créer le Web Service sur Render

1. Connectez-vous sur [dashboard.render.com](https://dashboard.render.com)
2. Cliquez **"New +"** → **"Web Service"**
3. Connectez votre repository GitHub **FINTRACE_GREEN**
4. Configurez :
   - **Name**: `fintrace-backend`
   - **Runtime**: Node
   - **Branch**: `main` (ou votre branche principale)
   - **Region**: Frankfurt (Europe) - proche de la Côte d'Ivoire
   - **Build Command**: `cd backend && npm ci --production`
   - **Start Command**: `cd backend && npm start`

### 2.2 Configurer les variables d'environnement

Dans l'onglet **Environment** du service :

1. Ajoutez chaque variable une par une :
   - `FIREBASE_PROJECT_ID` = `fintracegreen-e803a`
   - `FIREBASE_CLIENT_EMAIL` = (copiez depuis le script)
   - `FIREBASE_PRIVATE_KEY` = (copiez depuis le script, **important**: gardez les `\n`)
   - `JWT_SECRET` = (générez un secret de 32 caractères minimum)
   - `ADMIN_EMAIL` = `admin@fintrace.ci`
   - `ADMIN_PASSWORD` = (votre mot de passe sécurisé)
   - `NODE_ENV` = `production`
   - `PORT` = `10000`
   - `CORS_ORIGIN` = `*`

2. **Important pour FIREBASE_PRIVATE_KEY** :
   - Assurez-vous que les saut de lignes sont représentés par `\n`
   - La clé doit inclure `-----BEGIN PRIVATE KEY-----` et `-----END PRIVATE KEY-----`

### 2.3 Déployer et vérifier

1. Cliquez **"Create Web Service"**
2. Attendez le build (2-3 minutes)
3. Vérifiez le health check : `https://fintrace-api.onrender.com/api/health`
4. Vous devriez voir : `{"status":"healthy","timestamp":"..."}`

---

## Phase 3: Déploiement de l'Admin Panel (10 minutes)

### 3.1 Créer le Static Site sur Render

1. Sur Render, cliquez **"New +"** → **"Static Site"**
2. Sélectionnez le même repository
3. Configurez :
   - **Name**: `fintrace-admin`
   - **Branch**: `main`
   - **Build Command**: 
     ```bash
     cd admin-panel && npm ci && npm run build && echo "VITE_API_URL=https://fintrace-backend.onrender.com/api" > .env.production && npm run build
     ```
   - **Publish Directory**: `admin-panel/dist`

### 3.2 Configurer les routes

Dans l'onglet **Redirects/Rewrites** :

| Source | Destination | Action |
|--------|-------------|--------|
| `/api/*` | `https://fintrace-backend.onrender.com/api/*` | Rewrite |
| `/*` | `/index.html` | Rewrite (SPA fallback) |

### 3.3 Headers de sécurité

Dans l'onglet **Headers** :

| Path | Name | Value |
|------|------|-------|
| `/*` | Cache-Control | no-cache |
| `/assets/*` | Cache-Control | public, max-age=31536000, immutable |

### 3.4 Déployer

1. Cliquez **"Create Static Site"**
2. Attendez le build (3-4 minutes)
3. Accédez à : `https://fintrace-admin.onrender.com`
4. Connectez-vous avec :
   - Email: `admin@fintrace.ci`
   - Password: (votre ADMIN_PASSWORD configuré)

---

## Phase 4: Déploiement de l'Application Flutter (15 minutes)

### 4.1 Compilation Web

1. Ouvrez le projet dans VS Code
2. Assurez-vous que `.env` contient l'URL de production :
   ```
   API_URL=https://fintrace-api.onrender.com/api
   ```
3. Exécutez :
   ```bash
   flutter build web --release
   ```

### 4.2 Configurer Firebase Hosting

1. Installez Firebase CLI si ce n'est pas déjà fait :
   ```bash
   npm install -g firebase-tools
   firebase login
   ```

2. Initialisez Hosting (si ce n'est pas déjà fait) :
   ```bash
   firebase init hosting
   ```
   - Sélectionnez le projet `fintracegreen-e803a`
   - Définissez le dossier public : `build/web`
   - Configurez comme SPA : **Oui**
   - Écrasez index.html : **Non**

3. Déployez :
   ```bash
   firebase deploy --only hosting
   ```

4. Votre app est maintenant accessible sur :
   `https://fintracegreen-e803a.web.app`

---

## Phase 5: Vérification Post-Déploiement (10 minutes)

### 5.1 Checklist de validation

- [ ] Backend health check OK : `https://fintrace-api.onrender.com/api/health`
- [ ] Admin Panel accessible : `https://fintrace-admin.onrender.com`
- [ ] Connexion admin fonctionne
- [ ] Dashboard affiche les données
- [ ] Application web mobile accessible : `https://fintracegreen-e803a.web.app`
- [ ] Test de création d'utilisateur dans l'app
- [ ] Test de transaction dans l'app
- [ ] Vérification des données dans le panel admin

### 5.2 Commandes de test

```bash
# Test backend
curl https://fintrace-api.onrender.com/api/health

# Test connexion admin
curl -X POST https://fintrace-api.onrender.com/api/auth/admin/login \
  -H "Content-Type: application/json" \
  -d '{"email":"admin@fintrace.ci","password":"votre_mot_de_passe"}'
```

---

## 🔧 Dépannage Courant

### Problème: "Firebase initialization failed"

**Cause**: Mauvaise configuration des variables d'environnement

**Solution**:
1. Vérifiez que `FIREBASE_PRIVATE_KEY` contient les `\n`
2. Assurez-vous que la clé commence et termine par les marqueurs `-----BEGIN/END PRIVATE KEY-----`
3. Redéployez le service

### Problème: "Cannot connect to backend" dans l'admin

**Cause**: Mauvaise configuration de l'URL API

**Solution**:
1. Vérifiez que `VITE_API_URL` pointe vers `https://fintrace-api.onrender.com/api`
2. Vérifiez les routes rewrite dans Render
3. Vérifiez CORS_ORIGIN sur le backend

### Problème: "Admin login fails"

**Cause**: Mauvais credentials ou JWT_SECRET

**Solution**:
1. Vérifiez que `ADMIN_EMAIL` et `ADMIN_PASSWORD` correspondent
2. Régénérez un `JWT_SECRET` si nécessaire
3. Redémarrez le service backend

### Problème: App Flutter ne se connecte pas

**Cause**: Mauvaise URL API dans l'app

**Solution**:
1. Mettez à jour `.env` dans le projet Flutter :
   ```
   API_URL=https://fintrace-api.onrender.com/api
   ```
2. Rebuild et redeploy

---

## 📱 Déploiement Mobile (Play Store)

Pour déployer sur le Play Store, vous devez :

1. **Générer un APK/AAB** :
   ```bash
   flutter build appbundle --release
   ```

2. **Créer un compte Google Play Console** (25$ une fois)

3. **Suivre le guide** : `PLAY_STORE_PUBLISHING_GUIDE.md` dans le projet

4. **Soumettre l'app** pour révision (24-48h)

---

## 🔄 Mise à jour après déploiement

### Mise à jour du backend :
```bash
git add .
git commit -m "Mise à jour backend"
git push origin main
# Render déploie automatiquement
```

### Mise à jour de l'admin :
```bash
git add .
git commit -m "Mise à jour admin panel"
git push origin main
# Render déploie automatiquement
```

### Mise à jour de l'app mobile :
```bash
flutter build web --release
firebase deploy --only hosting
```

---

## 📊 Limitations du Plan Gratuit

| Plateforme | Limitation | Impact |
|------------|------------|--------|
| **Render Web Service** | Spin down après 15 min d'inactivité | Premier accès lent (30s de réveil) |
| **Render Static Site** | Aucune limitation majeure | - |
| **Firebase Hosting** | 10GB/mois de transfert | Suffisant pour démarrage |
| **Firebase Firestore** | 50K lectures/jour | Surveiller l'usage |
| **Firebase Auth** | 10K utilisateurs/mois | Suffisant pour MVP |

---

## 🎯 Prochaines Étapes Recommandées

1. **Configuration DNS personnalisée** :
   - Backend: `api.fintrace.ci`
   - Admin: `admin.fintrace.ci`
   - App: `app.fintrace.ci`

2. **SSL/TLS** : Déjà inclus sur toutes les plateformes

3. **Monitoring** : Configurez Firebase Analytics + Crashlytics

4. **Sécurité** : Activez App Check sur Firebase

---

## 📞 Support

En cas de problème :
1. Consultez les logs sur Render Dashboard
2. Vérifiez Firebase Console > Logs
3. Revenez à ce guide et suivez la section "Dépannage"

**URLs de production attendues après déploiement :**
- 🌐 App Mobile: https://fintracegreen-e803a.web.app
- 🔧 Admin Panel: https://fintrace-admin.onrender.com  
- ⚙️ API Backend: https://fintrace-api.onrender.com

---

Dernière mise à jour: Avril 2026
Projet: FinTrace Green v1.0.0
