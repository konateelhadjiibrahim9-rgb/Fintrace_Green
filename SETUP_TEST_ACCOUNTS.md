# 🔧 FinTrace - Guide Installation Comptes de Test

**Date:** 23 Janvier 2026  
**Status:** 📋 Instructions Complètes

---

## 📋 Résumé

Ce guide vous explique comment créer les deux comptes de test dans Firebase:

```
test@fintrace.ci / Test@123456    ← Avec 10 transactions
demo@fintrace.ci / Demo@123456    ← Vierge
```

---

## ✅ Option 1: Via Firebase Console (Plus Simple)

### Étape 1: Créer le Premier Compte (test@fintrace.ci)

1. **Aller à Firebase Console**
   ```
   https://console.firebase.google.com
   ```

2. **Sélectionner votre projet**
   ```
   FinTrace (ou votre nom de projet)
   ```

3. **Aller à Authentication → Users**
   ```
   Menu gauche → Build → Authentication
   ```

4. **Créer utilisateur**
   - Cliquer bouton bleu "Add user" ou "Create user"
   - **Email:** test@fintrace.ci
   - **Password:** Test@123456
   - Cliquer "Create user"

   ✅ Utilisateur créé - Copier le **UID** (ex: `uid_abc123def456`)

---

### Étape 2: Créer Profil Utilisateur (Firestore)

1. **Aller à Firestore Database**
   ```
   Menu gauche → Build → Firestore Database
   ```

2. **Créer Collection**
   - Cliquer "+ Start Collection"
   - **Name:** `users`
   - Cliquer "Next"

3. **Créer Document**
   - **Document ID:** [Copier le UID de l'utilisateur créé]
   - Cliquer "Save"

4. **Ajouter Champs**

   | Champ | Type | Valeur |
   |-------|------|--------|
   | `email` | String | `test@fintrace.ci` |
   | `displayName` | String | `Test User` |
   | `currency` | String | `FCFA` |
   | `language` | String | `fr` |
   | `notificationsEnabled` | Boolean | `true` |
   | `createdAt` | Timestamp | 2026-01-20 (maintenant) |
   | `photoUrl` | String (null) | (laisser vide) |

   **Comment ajouter champs:**
   ```
   Cliquer "Add field"
   Remplir Champ, Type, Valeur
   Cliquer "Save"
   Répéter pour tous les champs
   ```

---

### Étape 3: Ajouter les 10 Transactions

1. **Créer Subcollection**
   - Cliquer sur le document utilisateur
   - Cliquer "Add Subcollection"
   - **Name:** `transactions`
   - Cliquer "Create"

2. **Ajouter 10 Transactions**

   Cliquer "Add document" et remplir pour chacune:

#### Transaction 1: Salaire
```
document ID: (auto)
title: Salaire
description: Salaire mensuel
amount: 500000
type: income
category: Revenus Salaires
source: Employeur
date: 2026-01-20 (Timestamp)
createdAt: (maintenant)
```

#### Transaction 2: Épicerie
```
title: Épicerie
description: Marché local
amount: 25000
type: expense
category: Nourriture
date: 2026-01-19
```

#### Transaction 3: Essence
```
title: Essence
description: Station service
amount: 8500
type: expense
category: Transport
date: 2026-01-18
```

#### Transaction 4: Divertissement
```
title: Divertissement
description: Cinéma
amount: 15000
type: expense
category: Divertissement
date: 2026-01-17
```

#### Transaction 5: Loyer
```
title: Loyer
description: Loyer mensuel janvier
amount: 150000
type: expense
category: Logement
date: 2026-01-16
```

#### Transaction 6: Bonus
```
title: Bonus
description: Bonus performance
amount: 100000
type: income
category: Revenus Salaires
source: Employeur
date: 2026-01-15
```

#### Transaction 7: Courses
```
title: Courses
description: Supermarché
amount: 35000
type: expense
category: Nourriture
date: 2026-01-14
```

#### Transaction 8: Transport
```
title: Transport
description: Taxi domicile
amount: 5000
type: expense
category: Transport
date: 2026-01-13
```

#### Transaction 9: Santé
```
title: Santé
description: Consultation médecin
amount: 30000
type: expense
category: Santé
date: 2026-01-12
```

#### Transaction 10: Épargne
```
title: Épargne
description: Transfert épargne
amount: 200000
type: transfer
category: Épargne
source: Portefeuille
date: 2026-01-11
```

✅ **Solde Total:** 500k + 100k + 200k - (25k + 8.5k + 15k + 150k + 35k + 5k + 30k) = **531,500 FCFA**

---

### Étape 4: Créer le Deuxième Compte (demo@fintrace.ci)

Répéter les étapes 1-2 avec:

```
Email:    demo@fintrace.ci
Password: Demo@123456
```

⚠️ **NE PAS ajouter de transactions** (compte vierge pour découvrir)

---

## 🚀 Option 2: Via Script Dart (Automatisé)

### Prérequis
```
✅ Firebase Admin SDK configuré
✅ Service Account JSON téléchargé
✅ Dart/Flutter installé
```

### Étapes

1. **Télécharger la clé Firebase**
   ```
   Firebase Console → Project Settings → Service Accounts
   Generate new private key → Télécharger JSON
   ```

2. **Placer dans le projet**
   ```
   cp ~/Downloads/serviceAccountKey.json \
      lib/scripts/serviceAccountKey.json
   ```

3. **Exécuter le script**
   ```bash
   cd lib/scripts
   dart pub add firebase_admin
   dart run setup_test_accounts.dart
   ```

   ✅ Les deux comptes et transactions sont créés automatiquement

---

## ✅ Vérification Finale

### Tester dans l'App

```bash
flutter run
```

1. **Test Login 1**
   - Email: test@fintrace.ci
   - Password: Test@123456
   - ✅ Doit afficher 10 transactions et solde 531,500

2. **Test Login 2**
   - Email: demo@fintrace.ci
   - Password: Demo@123456
   - ✅ Doit afficher écran vierge (0 transactions)

### Vérifier dans Firebase Console

```
Firestore → users → [uid_test_user]
├─ Email: test@fintrace.ci ✅
├─ displayName: Test User ✅
└─ transactions/ (10 documents) ✅
   ├─ Salaire (500k)
   ├─ Épicerie (-25k)
   ├─ Essence (-8.5k)
   └─ ... (7 autres)

Firestore → users → [uid_demo_user]
├─ Email: demo@fintrace.ci ✅
├─ displayName: Demo User ✅
└─ transactions/ (VIDE) ✅
```

---

## 🐛 Troubleshooting

### Problème: "Email already exists"
```
Solução: Le compte existe déjà
→ Supprimer dans Firebase Console
→ Ou utiliser email différent
```

### Problème: "Solde incorrect"
```
Vérifier calcul:
Revenus: 500k + 100k + 200k (transfert) = 800k
Dépenses: 25k + 8.5k + 15k + 150k + 35k + 5k + 30k = 268.5k
Solde: 800k - 268.5k = 531.5k ✅
```

### Problème: "Transactions ne s'affichent pas"
```
→ Vérifier que transactions sont dans subcollection users/{uid}/transactions
→ Vérifier que type est exactement: income, expense, transfer
→ Vérifier que category correspond à catégories de l'app
```

---

## 📊 Structure Firestore Finale

```
firestore
└── users/
    ├── [uid_test_user]/
    │   ├── email: test@fintrace.ci
    │   ├── displayName: Test User
    │   ├── currency: FCFA
    │   ├── language: fr
    │   ├── notificationsEnabled: true
    │   ├── createdAt: Timestamp
    │   └── transactions/
    │       ├── doc1: {Salaire, 500k, income}
    │       ├── doc2: {Épicerie, -25k, expense}
    │       ├── doc3: {Essence, -8.5k, expense}
    │       ├── ... (7 autres)
    │       └── doc10: {Épargne, -200k, transfer}
    │
    └── [uid_demo_user]/
        ├── email: demo@fintrace.ci
        ├── displayName: Demo User
        ├── currency: FCFA
        ├── language: fr
        ├── notificationsEnabled: true
        ├── createdAt: Timestamp
        └── transactions/ (VIDE - no documents)
```

---

## ⏱️ Temps Estimé

| Méthode | Temps |
|---------|-------|
| **Via Console** | 20-30 minutes |
| **Via Script** | 2-3 minutes |

**Recommandation:** Console (plus sûr pour première fois)

---

## ✨ Résumé

✅ **Après setup complet, vous pouvez:**
- Tester avec test@fintrace.ci (données complètes)
- Découvrir avec demo@fintrace.ci (vierge)
- Distribuer l'APK aux testeurs avec données prêtes
- Testeurs ne doivent pas créer leurs propres données

✅ **Données de test PRÊTES pour BETA testing!**

---

**Version:** 1.0.0  
**Dernière mise à jour:** 23 Jan 2026
