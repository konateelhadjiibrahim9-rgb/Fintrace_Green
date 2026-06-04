# 🔧 Guide de Diagnostic - Espace Admin FinTrace

Ce guide vous aide à identifier et résoudre les dysfonctionnements dans l'espace administrateur.

## 🚀 Commandes de Diagnostic Rapide

### 1. Vérifier l'état global du système
```bash
cd backend
npm run diagnose
```

Cette commande vérifie :
- ✅ Connexion Firebase
- ✅ Collections Firestore
- ✅ Super Admin existant
- ✅ Configuration JWT
- ✅ Endpoints API

### 2. Tester la connexion admin
```bash
cd backend
npm run test:admin
```

Teste le login avec les identifiants par défaut :
- Email: `admin@fintrace.ci`
- Password: `FinTrace@SuperAdmin2026!`

### 3. Vérifier le backend
```bash
curl http://localhost:3000/api/health
```

Réponse attendue :
```json
{
  "status": "ok",
  "service": "FinTrace API",
  "version": "1.0.0",
  "timestamp": "2026-01-21T10:30:00Z"
}
```

---

## 🔍 Problèmes Courants et Solutions

### ❌ Problème 1 : "Connexion impossible" / "Erreur réseau"

**Symptômes** :
- L'admin-panel affiche "Erreur réseau"
- Impossible de charger les données
- Page blanche après login

**Vérifications** :
1. **Le backend est-il démarré ?**
   ```bash
   cd backend
   npm run dev
   ```
   Vous devriez voir : `🚀 FinTrace API running on port 3000`

2. **La variable d'environnement API est-elle configurée ?**
   Dans `admin-panel/.env` :
   ```
   VITE_API_URL=http://localhost:3000/api
   ```

3. **Le CORS est-il configuré correctement ?**
   Vérifiez `backend/src/index.js` ligne 31-43 :
   ```javascript
   app.use(cors({
     origin: ['http://localhost:5173', 'http://localhost:5174'],
     credentials: true
   }));
   ```

---

### ❌ Problème 2 : "Token invalide" / "Session expirée"

**Symptômes** :
- Redirection automatique vers /login
- "401 Unauthorized" dans la console
- "Token invalide ou expiré"

**Solutions** :
1. **Vider le cache et se reconnecter**
   - Cliquez sur "Paramètres" → "Nettoyer le cache"
   - Ou : DevTools → Application → Local Storage → Clear

2. **Vérifier JWT_SECRET**
   ```bash
   cd backend
   npm run diagnose
   ```
   Vérifiez que JWT_SECRET est configuré dans `.env`

3. **Régénérer le Super Admin**
   ```bash
   cd backend
   npm run seed:admin
   ```

---

### ❌ Problème 3 : "Admin non trouvé" / "403 Forbidden"

**Symptômes** :
- "Accès réservé aux administrateurs"
- Connexion réussie mais pas d'accès aux pages
- Erreur après création du premier admin

**Solutions** :
1. **Créer le Super Admin**
   ```bash
   cd backend
   npm run seed:admin
   ```

2. **Vérifier les collections Firestore**
   La collection `admins` doit contenir un document avec :
   ```json
   {
     "email": "admin@fintrace.ci",
     "role": "superadmin",
     "status": "active",
     "passwordHash": "..."
   }
   ```

3. **Vérifier Firebase Auth**
   Allez sur [Firebase Console](https://console.firebase.google.com) :
   - Authentication → Users
   - Vérifiez que `admin@fintrace.ci` existe

---

### ❌ Problème 4 : "Données non chargées" / "Liste vide"

**Symptômes** :
- "Aucun utilisateur trouvé"
- Tables vides alors que Firestore contient des données
- Chargement infini

**Solutions** :
1. **Vérifier les permissions Firestore**
   ```bash
   cd backend
   npm run diagnose
   ```

2. **Vérifier la structure des collections**
   Collections requises :
   - `users` - Utilisateurs de l'app mobile
   - `admins` - Administrateurs
   - `transactions` - Transactions
   - `subscriptions` - Abonnements

3. **Vérifier les règles de sécurité Firestore**
   Dans Firebase Console → Firestore Database → Rules :
   ```javascript
   service cloud.firestore {
     match /databases/{database}/documents {
       match /{document=**} {
         allow read, write: if request.auth != null;
       }
     }
   }
   ```

---

### ❌ Problème 5 : Module Tracking non fonctionnel

**Symptômes** :
- "404 Not Found" sur `/api/tracking/dashboard`
- "Module non installé" dans le diagnostic

**Solutions** :
1. **Vérifier que les routes sont enregistrées**
   Dans `backend/src/index.js` ligne 78 :
   ```javascript
   app.use('/api/tracking', userTrackingRoutes);
   ```

2. **Redémarrer le serveur**
   ```bash
   cd backend
   npm run dev
   ```

3. **Vérifier les fichiers du module tracking**
   - `src/services/userTracking.service.js` ✅
   - `src/controllers/userTracking.controller.js` ✅
   - `src/routes/userTracking.routes.js` ✅

---

## 🔧 Outils de Debug dans l'Admin-Panel

### Page de Diagnostic Intégrée
1. Connectez-vous à l'admin-panel
2. Allez sur **Diagnostic** dans le menu latéral
3. Observez l'état de tous les services en temps réel

### Console du Navigateur
Ouvrez DevTools (F12) → Console :
```javascript
// Vérifier le token
localStorage.getItem('admin_token')

// Vérifier l'utilisateur
localStorage.getItem('admin_user')

// Tester l'API
fetch('http://localhost:3000/api/health')
  .then(r => r.json())
  .then(console.log)
```

---

## 📊 Diagnostic Backend Avancé

### Logs en temps réel
```bash
cd backend
npm run dev 2>&1 | tee backend.log
```

### Tester un endpoint spécifique
```bash
# Avec token valide
TOKEN=$(node -e "const jwt=require('jsonwebtoken'); console.log(jwt.sign({uid:'test',email:'admin@fintrace.ci',role:'superadmin'}, 'votre-secret'))")

curl -H "Authorization: Bearer $TOKEN" \
     http://localhost:3000/api/admin/dashboard
```

### Vérifier Firebase
```bash
# Via le script node
cd backend
node -e "
const {initializeFirebase, getDb} = require('./src/config/firebase');
initializeFirebase();
const db = getDb();
db.collection('admins').get().then(snap => {
  console.log('Admins trouvés:', snap.size);
  snap.forEach(doc => console.log(' -', doc.data().email));
});
"
```

---

## 🆘 Support et Aide

Si les problèmes persistent après ces vérifications :

1. **Collecter les logs** :
   ```bash
   cd backend
   npm run diagnose > diagnostic.txt 2>&1
   ```

2. **Vérifier la configuration** :
   ```bash
   cd backend
   cat .env | grep -v PRIVATE_KEY
   ```

3. **Redémarrer complètement** :
   ```bash
   # Backend
   cd backend
   pkill -f node
   npm run dev
   
   # Admin-panel (dans un autre terminal)
   cd admin-panel
   npm run dev
   ```

---

## ✅ Checklist de Validation

Après résolution des problèmes, vérifiez :

- [ ] Backend démarré sans erreurs
- [ ] Super Admin créé (`npm run seed:admin`)
- [ ] Connexion admin fonctionnelle
- [ ] Dashboard affiche les statistiques
- [ ] Liste des utilisateurs chargée
- [ ] Page Diagnostic tous systèmes "OK"
- [ ] Module Tracking accessible

---

**Dernière mise à jour : 21/01/2026**
