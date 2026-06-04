# 🔧 Configuration Firebase - FinTrace Green

**Date:** 18 Mars 2026  
**Statut:** ⚠️ **CONFIGURATION REQUISE**  
**Projet:** fintracegreen-e803a

---

## 🚨 **État Actuel**

### ❌ **Configuration Firebase Manquante**
- **Variables d'environnement** : Non configurées
- **Fichier serviceAccountKey.json** : Non trouvé
- **Backend** : Ne peut pas démarrer
- **Migration** : Impossible d'exécuter

---

## 🔑 **Étapes de Configuration**

### **Étape 1 : Générer Service Account**

1. **🌐 Accéder à Firebase Console** :
   ```
   https://console.firebase.google.com/project/fintracegreen-e803a/settings/serviceaccounts/adminsdk
   ```

2. **🔑 Générer Service Account** :
   - Cliquez sur "Générer une nouvelle clé privée"
   - Sélectionnez "JSON"
   - Cliquez sur "Générer"

3. **📁 Télécharger le Fichier** :
   - Le fichier sera nommé : `[nom]-firebase-adminsdk-xxxxx-xxxxx.json`
   - Renommez-le en : `serviceAccountKey.json`

### **Étape 2 : Placer le Fichier**

Placez le fichier dans :
```
backend/serviceAccountKey.json
```

**Chemin complet :**
```
C:\Users\EL_HADJI_IBRAHIM\Desktop\FINTRACE_GREEN\backend\serviceAccountKey.json
```

### **Étape 3 : Vérifier la Configuration**

Exécutez le test :
```bash
cd backend/src/scripts
node testFirebaseConnection.js
```

**Résultat attendu :**
```
✅ Configuration Firebase valide !
📝 Prochaine étape: Exécuter migrateDatabase.js
```

---

## 🔧 **Alternative : Variables d'Environnement**

Si vous préférez utiliser les variables d'environnement :

### **1. Éditer .env**
```bash
# backend/.env
FIREBASE_PROJECT_ID=fintracegreen-e803a
FIREBASE_CLIENT_EMAIL=votre-email@fintracegreen-e803a.iam.gserviceaccount.com
FIREBASE_PRIVATE_KEY="-----BEGIN PRIVATE KEY-----\nVOTRE_CLÉ_PRIVÉE\n-----END PRIVATE KEY-----"
```

### **2. Extraire les informations du fichier JSON**
Ouvrez le fichier JSON téléchargé et copiez :
- `project_id` → FIREBASE_PROJECT_ID
- `client_email` → FIREBASE_CLIENT_EMAIL  
- `private_key` → FIREBASE_PRIVATE_KEY

---

## 🛠️ **Scripts de Test**

### **testFirebaseConnection.js**
Script pour vérifier la configuration Firebase :
```bash
cd backend/src/scripts
node testFirebaseConnection.js
```

### **migrateDatabase.js**
Script pour créer les collections ESG :
```bash
cd backend/src/scripts
node migrateDatabase.js
```

---

## 📋 **Checklist de Configuration**

### ✅ **À Vérifier**

- [ ] Service Account généré depuis Firebase Console
- [ ] Fichier `serviceAccountKey.json` placé dans `backend/`
- [ ] Test de connexion réussi
- [ ] Migration des données exécutée
- [ ] Backend démarré sans erreur

### 🔍 **Commandes de Vérification**

```bash
# 1. Test de configuration
cd backend/src/scripts
node testFirebaseConnection.js

# 2. Migration des données
node migrateDatabase.js

# 3. Démarrage backend
cd ../..
npm run dev
```

---

## 🚨 **Dépannage**

### **Erreur : "Aucune configuration Firebase trouvée"**
**Cause** : Variables d'environnement ET fichier manquants
**Solution** : Suivre les étapes 1 et 2

### **Erreur : "Cannot find module serviceAccountKey.json"**
**Cause** : Fichier non trouvé ou mal placé
**Solution** : Vérifier le chemin `backend/serviceAccountKey.json`

### **Erreur : "PERMISSION_DENIED"**
**Cause** : Service Account n'a pas les permissions
**Solution** : Régénérer la clé avec les bonnes permissions

---

## 🎯 **Prochaines Étapes**

### **Immédiat**
1. **🔑 Générer Service Account** depuis Firebase Console
2. **📁 Placer serviceAccountKey.json** dans `backend/`
3. **🧪 Exécuter testFirebaseConnection.js** pour vérifier
4. **🗄️ Exécuter migrateDatabase.js** pour créer les collections

### **Post-Configuration**
1. **🚀 Démarrer le backend** : `npm run dev`
2. **📱 Démarrer Flutter** : `flutter run -d chrome`
3. **🧪 Tester l'application** complète
4. **📊 Vérifier Firebase Console** pour les données

---

## 🌐 **Liens Utiles**

### **Firebase Console**
- **🏠 Accueil** : https://console.firebase.google.com/project/fintracegreen-e803a/overview
- **🔑 Service Accounts** : https://console.firebase.google.com/project/fintracegreen-e803a/settings/serviceaccounts
- **🗄️ Firestore** : https://console.firebase.google.com/project/fintracegreen-e803a/firestore/data
- **🔐 Authentication** : https://console.firebase.google.com/project/fintracegreen-e803a/authentication

### **Documentation**
- **📚 Guide Migration** : FIREBASE_MIGRATION_COMPLETE.md
- **🛠️ Scripts** : backend/src/scripts/
- **📋 Configuration** : backend/.env.example

---

## 💡 **Conseils**

### 🔐 **Sécurité**
- Ne jamais commit `serviceAccountKey.json` dans Git
- Utiliser `.env` pour les variables sensibles
- Régénérer les clés si compromises

### 📁 **Organisation**
- Garder le fichier `serviceAccountKey.json` dans `backend/`
- Ne pas le déplacer ou renommer
- Faire une sauvegarde sécurisée

### 🧪 **Tests**
- Toujours tester avec `testFirebaseConnection.js` d'abord
- Vérifier les logs du backend pour les erreurs
- Utiliser Firebase Console pour confirmer les données

---

## 🎉 **Une Fois Configuré**

Une fois la configuration terminée, vous aurez :

1. **🔥 Backend connecté** à Firebase
2. **🗄️ Collections ESG** créées
3. **📱 Application fonctionnelle** avec base de données
4. **🌱 FinTrace Green** prêt pour production

---

**Configuration Firebase Requise - Suivez les étapes ci-dessus !** 🔧🔥

---

*Firebase Configuration Guide*  
*18 Mars 2026*  
*Project: fintracegreen-e803a*  
*Status: ⚠️ CONFIGURATION REQUIRED*  
*Next Step: Generate Service Account Key*
