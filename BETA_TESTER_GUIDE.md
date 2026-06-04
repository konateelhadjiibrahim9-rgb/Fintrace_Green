# 📱 FinTrace - Guide du Testeur Beta

**Version:** 1.0.0 Release  
**Date:** 23 Janvier 2026  
**Langue:** Français  

---

## 🎯 Bienvenue Testeur!

Merci d'avoir accepté de tester **FinTrace** avec nous ! 🙏

Ce guide vous aidera à:
- ✅ Installer l'application correctement
- ✅ Accéder aux données de test
- ✅ Tester toutes les fonctionnalités
- ✅ Signaler les bugs facilement

**Durée estimée:** 30-45 minutes

⚠️ **IMPORTANT:** Les deux comptes de test **doivent d'abord être créés** dans la base de données Firebase. 
**Avant** de distribuer cet APK aux testeurs, le développeur doit:
1. Créer les comptes dans Firebase Console OU exécuter le script Dart
2. Vérifier que les données s'affichent correctement dans l'app

Guide: [SETUP_TEST_ACCOUNTS.md](SETUP_TEST_ACCOUNTS.md)

---

## 📥 ÉTAPE 1: INSTALLATION DE L'APK

### Pour Android

#### Prérequis
```
✅ Téléphone Android 8.0+ (minimum)
✅ Espace libre: 200 MB minimum
✅ Connexion Internet (obligatoire pour Firebase)
```

#### Installation Rapide

1. **Télécharger le fichier APK**
   - Lien: [Partage fichier ou cloud link]
   - Fichier: `fintrace-1.0.0-release.apk`
   - Taille: ~80 MB

2. **Activer les sources inconnues** (si première fois)
   ```
   Paramètres → Sécurité → Sources inconnues → ON
   ```

3. **Installer l'APK**
   - Ouvrir le fichier APK téléchargé
   - Cliquer "Installer"
   - Attendre 30-60 secondes
   - Cliquer "Ouvrir" quand installation terminée

4. **Première Ouverture**
   ```
   Splash Screen (2 secondes) 
   → LoginScreen 
   → Créer un compte OU utiliser compte test
   ```

#### ✅ Installation Réussie?
- [ ] App lancée sans erreur
- [ ] Splash screen visible 2 secondes
- [ ] LoginScreen chargée
- [ ] Pas de message d'erreur

---

## 🔑 ÉTAPE 2: COMPTES DE TEST

### ⚠️ Important: Comptes À Créer!

Les deux comptes de test **N'EXISTENT PAS ENCORE** dans Firebase.  
Vous devez les créer avant de recevoir cette APK.

**Développeur:** Veuillez suivre [SETUP_TEST_ACCOUNTS.md](SETUP_TEST_ACCOUNTS.md)

Une fois les comptes créés, vous pourrez les utiliser immédiatement! ✅

### Option A: Utiliser un Compte de Test Pré-créé (RECOMMANDÉ) ✅

**Compte de Test 1 - Avec 10 transactions de test** ⚠️ À créer d'abord!
```
Email:    test@fintrace.ci
Password: Test@123456
Status:   ⏳ À CRÉER (sera pré-rempli avec transactions après création)
Solde:    Sera 531,500 FCFA après création
```

**Comment accéder (une fois créé):**
1. LoginScreen
2. Email: test@fintrace.ci
3. Password: Test@123456
4. Cliquer "Se connecter"
5. ✅ Dashboard avec solde et 10 transactions

---

**Compte de Test 2 - Vierge (pour découvrir)** ⚠️ À créer d'abord!
```
Email:    demo@fintrace.ci
Password: Demo@123456
Status:   ⏳ À CRÉER (compte vierge - pour découvrir les fonctionnalités)
Solde:    0 FCFA (à remplir par vos tests)
```

**Comment accéder (une fois créé):**
1. LoginScreen
2. Email: demo@fintrace.ci
3. Password: Demo@123456
4. Cliquer "Se connecter"
5. ✅ Dashboard vierge - Vous pouvez ajouter vos propres transactions!

---

### Option B: Créer Votre Propre Compte

Si vous préférez créer votre propre compte:

```
Email: votre.email@gmail.com (ou autre)
Password: Doit contenir:
  ✅ 8+ caractères
  ✅ 1 Majuscule (A-Z)
  ✅ 1 Minuscule (a-z)
  ✅ 1 Chiffre (0-9)

Exemple: MonPassword123 ✅
```

⚠️ **Attention:** Si vous créez votre propre compte, il sera VIERGE (aucune transaction). Vous devrez en ajouter pour tester.

---

## 📊 DONNÉES DE TEST INCLUSES

### Compte: test@fintrace.ci

Si vous utilisez ce compte, vous aurez déjà 10 transactions:

| # | Date | Titre | Montant | Type | Catégorie | Statut |
|---|------|-------|---------|------|-----------|--------|
| 1 | 20 Jan | Salaire | +500,000 | Revenu | Salaire | ✅ |
| 2 | 19 Jan | Épicerie | -25,000 | Dépense | Nourriture | ✅ |
| 3 | 18 Jan | Essence | -8,500 | Dépense | Transport | ✅ |
| 4 | 17 Jan | Divertissement | -15,000 | Dépense | Divertissement | ✅ |
| 5 | 16 Jan | Loyer | -150,000 | Dépense | Logement | ✅ |
| 6 | 15 Jan | Bonus | +100,000 | Revenu | Salaire | ✅ |
| 7 | 14 Jan | Courses | -35,000 | Dépense | Nourriture | ✅ |
| 8 | 13 Jan | Transport | -5,000 | Dépense | Transport | ✅ |
| 9 | 12 Jan | Santé | -30,000 | Dépense | Santé | ✅ |
| 10 | 11 Jan | Savings | +200,000 | Transfert | Épargne | ✅ |

**Solde attendu:** 531,500 FCFA

---

## 🎮 ÉTAPE 3: DÉCOUVERTE GUIDÉE (20 minutes)

### Partie 1: Dashboard (3 minutes)

```
🏠 Onglet 1 - Dashboard
├─ [Voir] Solde total (haut de page)
├─ [Voir] Solde = 531,500 FCFA
├─ [Voir] 5 dernières transactions
├─ [Voir] Groupage par date
├─ [Voir] Icônes colorées par catégorie
└─ [Faire] Cliquer sur une transaction → Détails
```

**Questions à vous poser:**
- Solde correspond-t-il? ✅/❌
- Transactions bien affichées? ✅/❌
- Icônes claires? ✅/❌

---

### Partie 2: Ajouter une Transaction (5 minutes)

```
📜 Onglet 2 - Transactions
├─ [Cliquer] Bouton "+" (en haut à droite)
├─ [Remplir] Titre: "Café"
├─ [Sélectionner] Type: "Dépense"
├─ [Entrer] Montant: "3500"
├─ [Choisir] Catégorie: "Nourriture"
├─ [Ajouter] Description (optionnel): "Starbucks"
├─ [Confirmer] Date: Aujourd'hui
├─ [Cliquer] Bouton "Ajouter"
├─ [Observer] Loader 2-3 secondes
├─ [Vérifier] Transaction ajoutée à la liste
├─ [Retourner] HomeScreen
└─ [Vérifier] Solde diminue de 3,500
```

**Checklist:**
- [ ] Formulaire facile à comprendre?
- [ ] Validation des champs fonctionne?
- [ ] Montant soustrait correctement?
- [ ] Icône de catégorie apparaît?

---

### Partie 3: Analytics (5 minutes)

```
📈 Onglet 4 - Analytics
├─ [Voir] Graphiques "Dépenses par Catégorie"
├─ [Voir] Graphiques "Revenus par Source"
├─ [Voir] Cartes résumées:
│  ├─ Total Revenus: 600,000 (ou nouveau montant)
│  ├─ Total Dépenses: 68,500 (ou nouveau montant)
│  ├─ Solde Total: 531,500 (ou nouveau montant)
│  ├─ Moyenne par transaction
│  └─ Ratio Dépenses/Revenus (%)
└─ [Cliquer] Légende des graphiques
```

**Checklist:**
- [ ] Graphiques affichent correctement?
- [ ] Montants correspondent?
- [ ] Couleurs bien visibles?
- [ ] Pas de freeze/lag?

---

### Partie 4: Budget (4 minutes)

```
📊 Onglet 3 - Budget
├─ [Cliquer] "Ajouter Budget"
├─ [Sélectionner] Catégorie: "Nourriture"
├─ [Entrer] Limite: "50000" (50k par mois)
├─ [Cliquer] "Créer"
├─ [Observer] Budget ajouté avec:
│  ├─ Barre de progression
│  ├─ Montant dépensé / Limite
│  └─ Pourcentage
├─ [Tester] Cliquer menu "..." → "Modifier"
├─ [Tester] Changer limite à 100000
├─ [Tester] Cliquer menu "..." → "Supprimer"
└─ [Confirmer] Budget supprimé
```

**Checklist:**
- [ ] Création facile?
- [ ] Barre de progression correcte?
- [ ] Édition fonctionne?
- [ ] Suppression fonctionne?

---

### Partie 5: Profil (3 minutes)

```
👤 Onglet 5 - Profil
├─ [Voir] Avatar (photo par défaut)
├─ [Voir] Email affiché (lecture seule)
├─ [Tester] Cliquer avatar → "Changer photo"
├─ [Choisir] Image de galerie
├─ [Observer] Photo uploadée (2-3s)
├─ [Voir] Section "Sécurité"
│  └─ Cliquer "Changer mot de passe"
├─ [Voir] Section "Paramètres"
│  ├─ Toggle "Notifications"
│  ├─ Devise: "FCFA"
│  └─ Langue: "Français"
└─ [Bottom] "Se déconnecter" rouge
```

**Checklist:**
- [ ] Avatar s'affiche?
- [ ] Photo upload fonctionne?
- [ ] Paramètres sauvegardés?

---

## 🧪 ÉTAPE 4: TESTS RAPIDES (15 minutes)

### Test 1: Créer un Revenu ✅

```
Titre: "Prime"
Type: Revenu
Montant: 200000
Catégorie: Salaire
→ Solde doit AUGMENTER de 200,000
```

### Test 2: Créer une Dépense ✅

```
Titre: "Restaurant"
Type: Dépense
Montant: 45000
Catégorie: Nourriture
→ Solde doit DIMINUER de 45,000
```

### Test 3: Créer un Transfert ✅

```
Titre: "Épargne"
Type: Transfert
Montant: 100000
Source: Mon compte
→ Solde doit DIMINUER de 100,000
```

### Test 4: Éditer une Transaction ✅

```
1. Cliquer une transaction
2. Cliquer "Modifier"
3. Changer montant: 5000 → 7000
4. Cliquer "Enregistrer"
→ Solde recalculé automatiquement
```

### Test 5: Supprimer une Transaction ✅

```
1. Cliquer une transaction
2. Cliquer menu "..."
3. Sélectionner "Supprimer"
4. Confirmer
→ Transaction disparaît
→ Solde recalculé
```

### Test 6: Navigation Fluide ✅

```
Switcher rapidement entre onglets (5-6 fois)
→ Pas de crash
→ Pas de lag
→ État préservé
```

---

## 📱 FONCTIONNALITÉS À TESTER

### ✅ Doit Fonctionner

| Fonctionnalité | Test | Status |
|---|---|---|
| **Authentification** | Login avec test@fintrace.ci | ✅ |
| **Authentification** | Signup nouveau compte | ✅ |
| **Dashboard** | Affichage solde correct | ✅ |
| **Dashboard** | Transactions groupées par date | ✅ |
| **Transactions** | Ajouter (Revenu/Dépense/Transfert) | ✅ |
| **Transactions** | Éditer transaction | ✅ |
| **Transactions** | Supprimer transaction | ✅ |
| **Analytics** | Graphiques affichés | ✅ |
| **Analytics** | KPIs calculés | ✅ |
| **Budget** | Créer budget | ✅ |
| **Budget** | Éditer budget | ✅ |
| **Budget** | Supprimer budget | ✅ |
| **Profil** | Upload photo | ✅ |
| **Profil** | Déconnexion | ✅ |
| **Performance** | App lance < 5s | ✅ |
| **Performance** | Scroll fluide | ✅ |

---

## 🐛 REPORTING DES BUGS

### Comment Signaler un Bug?

**Par Email:**
```
À: support@fintrace.ci
Sujet: [BUG] Titre court du problème

Corps:
Bonjour,

J'ai trouvé un bug dans FinTrace:

🔴 Sévérité: Critique / Haute / Moyenne
📱 Appareil: [Samsung Galaxy A65 / iPhone 12 / etc]
🔄 Étapes de reproduction:
1. ...
2. ...
3. ...

❌ Résultat réel: ...
✅ Résultat attendu: ...

📷 Screenshot: [Attachez si possible]

Merci!
```

**Par Message WhatsApp/SMS:**
```
"Bug FinTrace: [Description courte]"
Vous pouvez m'appeler pour détails rapides
```

---

## 📋 CHECKLIST TESTEUR

Marquez chaque élément testé:

### Authentication
- [ ] Login réussit avec test@fintrace.ci
- [ ] Signup crée un compte
- [ ] Validation mot de passe stricte
- [ ] Logout fonctionne

### Dashboard
- [ ] Solde affichage correct
- [ ] Transactions récentes visibles
- [ ] Groupage par date OK
- [ ] Icônes claires

### Transactions
- [ ] Ajouter Revenu OK
- [ ] Ajouter Dépense OK
- [ ] Ajouter Transfert OK
- [ ] Éditer OK
- [ ] Supprimer OK
- [ ] Solde mis à jour

### Analytics
- [ ] Graphiques affichent
- [ ] Montants corrects
- [ ] KPIs calculés

### Budget
- [ ] Créer budget OK
- [ ] Barre progression OK
- [ ] Éditer OK
- [ ] Supprimer OK

### Profil
- [ ] Info affichées
- [ ] Upload photo OK
- [ ] Paramètres sauvegardés
- [ ] Déconnexion OK

### Performance
- [ ] Lancement < 5s
- [ ] Scroll fluide
- [ ] Pas de crash
- [ ] Pas de freeze

**Score:** _____ / 30 ✅

---

## 💡 TRUCS & ASTUCES

### Pour que les Tests Soient Efficaces

✅ **Utiliser les comptes de test fournis**
```
Ne pas inviter d'amis pour tester
Utiliser: test@fintrace.ci ou demo@fintrace.ci
```

✅ **Tester sur une connexion stable**
```
WiFi recommandé (minimum 4G)
Firebase a besoin d'une bonne connexion
```

✅ **Prendre des screenshots des bugs**
```
Appui: Volume Bas + Power (Android)
Appui: Home + Power (iPhone)
Très utile pour montrer le problème
```

✅ **Signaler même les petits détails**
```
Texte mal aligné → BUG
Bouton non centré → BUG
Typo → BUG
Tout est important pour la v1.0!
```

✅ **Tester avec vrai argent mental**
```
Prétendez que c'est votre argent réel
Utilisez des montants réalistes
Ça aide à découvrir des cas d'erreur
```

---

## ❓ FAQ TESTEURS

### Q: L'app demande "Localisation"?
**R:** Vous pouvez refuser, ça ne bloque rien pour v1.0

### Q: L'app demande "Permissions Camera/Photos"?
**R:** C'est normal pour upload photo profil. Acceptez pour tester.

### Q: J'ai oublié mon mot de passe?
**R:** Pas encore de "Mot de passe oublié". Créez un nouveau compte.

### Q: Puis-je partager le compte test avec mon ami?
**R:** ⚠️ NON - Créez-lui son propre compte. Sinon données brouillées.

### Q: Les transactions changent après logout?
**R:** Non, elles sont sauvegardées dans le cloud. C'est normal.

### Q: L'app demande des permissions bizarres?
**R:** Signalez immédiatement, ça pourrait être un bug de permissions.

### Q: Je veux tester offline?
**R:** Pas implémenté pour v1.0. App nécessite connexion Internet.

### Q: Puis-je uninstall et reinstall?
**R:** Oui! Ça teste si les données persistent. Elles doivent.

---

## ⏱️ TIMING RECOMMANDÉ

```
Installation & Login:        5 minutes
Dashboard & découverte:      5 minutes
Ajouter transactions:       10 minutes
Tests rapides:              10 minutes
Analytics & Budget:          5 minutes
Profil & Paramètres:         5 minutes
Signaler bugs:               5 minutes
─────────────────────────────────────
TOTAL:                     45 minutes
```

---

## 📞 SUPPORT TESTEUR

**Problème pendant test?**

1. **App crash?**
   ```
   → Relancez l'app
   → Si persiste → Screenshot de l'erreur + email
   ```

2. **Login impossible?**
   ```
   → Vérifiez connexion Internet
   → Essayez l'autre compte (demo@fintrace.ci)
   → Attendez 30s puis réessayez
   ```

3. **Données bizarres?**
   ```
   → Logout → Login
   → Si persiste → Screenshot + email
   ```

4. **Questions rapides?**
   ```
   → WhatsApp/SMS
   → Je répondrai en < 2h
   ```

---

## 🎁 MERCI!

**Votre contribution est PRÉCIEUSE** pour:
- ✅ Améliorer l'app
- ✅ Détecter les bugs avant lancement
- ✅ Rendre FinTrace meilleur

### Feedback Attendu:
1. ✅ Checklist complétée
2. ✅ Screenshots des bugs (si trouvés)
3. ✅ Vos impressions générales
4. ✅ Suggestions d'amélioration

### Délai:
```
Please test between: [Date début]
Feedback required by: [Date fin]
```

---

## 📧 INFOS DE CONTACT

**Email Support:**
```
support@fintrace.ci
```

**WhatsApp:**
```
+225 [Votre numéro]
```

**Merci d'être testeur FinTrace!** 🚀

---

**Version:** 1.0.0 Beta  
**Dernière mise à jour:** 23 Jan 2026  
**Langue:** Français 🇫🇷
