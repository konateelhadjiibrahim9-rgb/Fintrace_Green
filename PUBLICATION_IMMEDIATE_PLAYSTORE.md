# 🚀 Guide Publication Immédiate - Play Store

> **Objectif** : Publier FinTrace Green sur le Play Store AUJOURD'HUI

---

## ⚡ PRÉREQUIS (Avoir sous la main)

Avant de commencer, assurez-vous d'avoir :
- [ ] **Compte Google** (Gmail) actif
- [ ] **Carte bancaire** avec 25 USD (~15 000 FCFA)
- [ ] **Fichier AAB** : `build\app\outputs\bundle\release\app-release.aab` (51.1 MB) ✅
- [ ] **Icône 512x512** : `android\app\src\main\res\mipmap-xxxhdpi\ic_launcher.png`
- [ ] **Captures d'écran** de l'app (minimum 2, idéalement 6-8)

---

## ÉTAPE 1 : Créer Compte Play Console (10 min)

### 1.1 Inscription
1. Allez sur : https://play.google.com/console
2. Connectez-vous avec votre compte Google
3. Cliquez sur **"Payer les frais d'inscription"**
4. Remplissez :
   - Nom développeur : **FinTrace CI**
   - Email : contact@fintrace.ci
   - Adresse : [Votre adresse en Côte d'Ivoire]
5. Payez **25 USD** par carte bancaire
6. Attendez la confirmation (immédiat)

---

## ÉTAPE 2 : Créer l'Application (5 min)

### 2.1 Nouvelle Application
1. Dans Play Console, cliquez **"Créer une application"**
2. Remplissez :
   | Champ | Valeur |
   |-------|--------|
   | **Nom de l'application** | FinTrace Green |
   | **Langue par défaut** | Français |
   | **Type d'application** | Application |
   | **Prix** | Gratuit |
3. Acceptez les déclarations
4. Cliquez **"Créer une application"**

---

## ÉTAPE 3 : Configurer la Fiche Produit (15 min)

### 3.1 Informations de base

**Titre** (50 caractères max) :
```
FinTrace Green - Gestion Financière
```

**Description courte** (80 caractères max) :
```
Gérez vos finances personnelles et mobiles money simplement. Suivi, budget, analyses IA inclus.
```

**Description complète** (copier-coller depuis `play_store_assets/store_listing/full_description.txt`)

---

### 3.2 Graphiques

| Élément | Fichier requis | Spécifications |
|---------|----------------|----------------|
| **Icône** | `ic_launcher.png` | 512x512 PNG, transparent |
| **Captures d'écran** | Minimum 2 | 1080x1920 ou 1080x2160 |
| **Feature Graphic** | À créer | 1024x500 (bannière) |

**Pour les captures rapidement** :
- Utilisez l'émulateur Android Studio
- Ouvrez les écrans principaux (Dashboard, Transactions, Budget)
- Screenshot + redimensionnez à 1080x1920

---

### 3.3 Catégorisation

- **Catégorie** : Finance
- **Tags** : Budget, Mobile Money, Finance personnelle, Épargne
- **Email développeur** : support@fintrace.ci
- **Téléphone** : [Votre numéro]

---

## ÉTAPE 4 : Politique de Confidentialité (5 min)

### 4.1 Créer la page rapidement

Créez le fichier `web/privacy.html` :

```html
<!DOCTYPE html>
<html lang="fr">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>Politique de Confidentialité - FinTrace Green</title>
    <style>
        body { font-family: Arial, sans-serif; max-width: 800px; margin: 40px auto; padding: 20px; line-height: 1.6; }
        h1 { color: #4CAF50; }
        h2 { color: #333; margin-top: 30px; }
    </style>
</head>
<body>
    <h1>Politique de Confidentialité</h1>
    <p><strong>Dernière mise à jour :</strong> 13 Avril 2026</p>
    
    <h2>1. Qui sommes-nous ?</h2>
    <p>FinTrace Green est une application de gestion financière personnelle développée par FinTrace CI, basée en Côte d'Ivoire.</p>
    
    <h2>2. Données collectées</h2>
    <p>Nous collectons :</p>
    <ul>
        <li><strong>Informations de compte</strong> : email, nom (via Firebase Auth)</li>
        <li><strong>Données financières</strong> : transactions, budgets, objectifs d'épargne</li>
        <li><strong>Données Mobile Money</strong> : comptes connectés (avec votre consentement)</li>
        <li><strong>Données techniques</strong> : modèle d'appareil, version OS (pour debugging)</li>
    </ul>
    
    <h2>3. Utilisation des données</h2>
    <p>Vos données servent uniquement à :</p>
    <ul>
        <li>Fournir les services de gestion financière</li>
        <li>Générer vos analyses personnelles</li>
        <li>Sauvegarder vos informations (cloud)</li>
        <li>Envoyer des notifications importantes (alertes budget)</li>
    </ul>
    
    <h2>4. Stockage et sécurité</h2>
    <p>Les données sont stockées sur <strong>Firebase (Google Cloud)</strong> avec :</p>
    <ul>
        <li>Chiffrement AES-256</li>
        <li>Serveurs situés en Europe (conformité RGPD)</li>
        <li>Accès restreint à vous uniquement</li>
    </ul>
    
    <h2>5. Partage des données</h2>
    <p>Nous ne vendons JAMAIS vos données personnelles. Données partagées uniquement :</p>
    <ul>
        <li>Avec Firebase/Google (hébergement technique)</li>
        <li>Données anonymisées agrégées pour statistiques de marché</li>
    </ul>
    
    <h2>6. Vos droits</h2>
    <p>Vous pouvez :</p>
    <ul>
        <li>Accéder à vos données dans l'application</li>
        <li>Exporter vos données (CSV/Excel)</li>
        <li>Supprimer votre compte et données</li>
        <li>Désactiver les notifications</li>
    </ul>
    
    <h2>7. Contact</h2>
    <p>Pour toute question : <strong>support@fintrace.ci</strong></p>
    
    <h2>8. Modifications</h2>
    <p>Cette politique peut être mise à jour. Nous vous notifierons des changements importants.</p>
</body>
</html>
```

### 4.2 Déployer sur Firebase

```bash
firebase deploy --only hosting
```

### 4.3 URL à indiquer dans Play Console
```
https://fintracegreen-e803a.web.app/privacy
```

---

## ÉTAPE 5 : Upload AAB et Lancement (10 min)

### 5.1 Aller à la section Versions
1. Dans le menu gauche : **"Tester > Versions internes"**
   - OU **"Production > Créer une version"** pour lancement direct

### 5.2 Créer une version
1. Cliquez **"Créer une version"**
2. **Nom de la version** : `1.0.0`
3. **Notes de version** :
```
Version initiale de FinTrace Green.

Fonctionnalités incluses :
- Tableau de bord financier unifié
- Suivi des transactions Mobile Money
- Gestion de budget avec alertes
- Objectifs d'épargne personnalisés
- Suivi de l'empreinte carbone (ESG)
- Analyses IA des habitudes de dépense
```

### 5.3 Upload le fichier AAB
1. Cliquez **"Importer un App Bundle"**
2. Sélectionnez : `build\app\outputs\bundle\release\app-release.aab`
3. Attendez la validation (1-2 min)

### 5.4 Réviser et Lancer
1. Vérifiez que tout est en vert ✅
2. Cliquez **"Passer en revue"**
3. Cliquez **"Démarrer le déploiement vers Production"**

---

## ⏱️ Timeline Réelle

| Étape | Temps estimé | Statut |
|-------|---------------|--------|
| Créer compte Play Console | 10 min | ⏳ À faire |
| Configurer fiche produit | 15 min | ⏳ À faire |
| Upload AAB | 5 min | ✅ Prêt |
| Relecture Google | 1-3 jours | ⏳ Attente |
| **APP EN LIGNE** | | 🎯 Objectif |

---

## 🆘 En Cas de Problème

### Erreur "Package name exists"
**Solution** : Le nom `ci.fintrace.green` est déjà pris. Modifiez dans :
- `android/app/build.gradle.kts` : `applicationId = "ci.fintrace.green.XYZ"`
- Regénérez l'AAB

### Erreur "Keystore manquant"
**Solution** : Exécutez d'abord le script de création keystore :
```powershell
.\scripts\create_keystore.ps1
```

### Rejet pour manque contenu
**Solution** : Ajoutez plus de captures d'écran (minimum 4 recommandé)

---

## ✅ Checklist Finale avant Soumission

- [ ] Compte Play Console créé et payé (25$)
- [ ] Fiche produit complète (titre, description, icône)
- [ ] Minimum 2 captures d'écran uploadées
- [ ] Politique confidentialité en ligne
- [ ] AAB uploadé et validé
- [ ] Classification application remplie
- [ ] Bouton "Démarrer déploiement" cliqué

---

## 🎉 Après Publication

### Notifications automatiques
- Email confirmation de soumission
- Email approbation/rejet (1-3 jours)

### Si APPROUVÉE
- L'app est immédiatement disponible sur Play Store
- URL : `https://play.google.com/store/apps/details?id=ci.fintrace.green`
- **Partagez l'URL !**

### Si REJETÉE
- Email explicite avec raison du rejet
- Corrigez le problème
- Resoumettez (gratuit)

---

## 📞 Besoin d'Aide ?

| Ressource | Lien |
|-----------|------|
| Play Console Help | https://support.google.com/googleplay/android-developer |
| Contact Google | Via Play Console > Aide |
| Guide complet | `PLAY_STORE_PUBLISHING_GUIDE.md` dans ce projet |

---

**🚀 C'EST PARTI ! PUBLIEZ MAINTENANT !**

https://play.google.com/console
