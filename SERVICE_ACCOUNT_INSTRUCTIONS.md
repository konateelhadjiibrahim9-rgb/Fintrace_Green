# Instructions pour Téléchargement Service Account Firebase

**Pour El Hadji Ibrahim**

---

## Étape Requise : Téléchargement Service Account Backend

Pour des raisons de sécurité, le fichier JSON du service account ne peut pas être généré automatiquement par la CLI. Vous devez le télécharger manuellement depuis la console Firebase.

---

## Procédure de Téléchargement

1. **Accéder à la Console Firebase**
   - Allez sur : https://console.firebase.google.com/project/fintrace-green-pro/settings/serviceaccounts/adminsdk

2. **Générer la Clé Privée**
   - Cliquez sur "Générer une nouvelle clé privée"
   - Sélectionnez "JSON" comme format
   - Cliquez sur "Générer"

3. **Télécharger le Fichier**
   - Le fichier JSON sera téléchargé automatiquement
   - Le fichier aura un nom similaire à : `fintrace-green-pro-xxxxx.json`

4. **Placer le Fichier dans le Projet**
   - Renommez le fichier en : `firebase-service-account.json`
   - Placez-le dans le dossier : `backend/firebase-service-account.json`

5. **Vérifier le Placement**
   - Le chemin complet doit être : `/home/konate/development/Fintrace_Green/backend/firebase-service-account.json`

---

## Vérification

Une fois le fichier placé, vous pouvez vérifier qu'il est correctement positionné :

```bash
ls -la backend/firebase-service-account.json
```

Le fichier doit exister et être lisible.

---

## Mise à jour des Variables d'Environnement

Après avoir placé le fichier service account, vous devrez mettre à jour les variables d'environnement dans les fichiers `.env` et `backend/.env` avec les valeurs réelles du nouveau projet Firebase.

---

## Prochaine Étape

Une fois le service account téléchargé et placé, informez Devin pour qu'il puisse :
1. Vérifier que le fichier est correctement positionné
2. Mettre à jour les variables d'environnement
3. Tester la connexion backend
4. Lancer une session de test d'inscription

---

**Important** : Ne partagez jamais le fichier firebase-service-account.json avec qui que ce soit. Il contient des informations d'authentification sensibles pour votre projet Firebase.
