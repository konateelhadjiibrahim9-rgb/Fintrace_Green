# ✅ FinTrace - Checklist Setup Comptes de Test

**Date:** 23 Janvier 2026  
**Status:** 📋 À Compléter

---

## 📋 Avant de Distribuer l'APK

### ✅ IMPORTANT: 2 Étapes

#### Étape 1: Créer les Comptes dans Firebase (OBLIGATOIRE)

**À faire une fois:**

```
□ Créer compte Firebase Auth: test@fintrace.ci / Test@123456
□ Créer document Firestore: users/{uid_test_user}
  └─ Ajouter champs utilisateur (email, displayName, etc.)
□ Créer subcollection: transactions (10 documents)
  └─ Ajouter les 10 transactions avec solde = 531,500 FCFA

□ Créer compte Firebase Auth: demo@fintrace.ci / Demo@123456
□ Créer document Firestore: users/{uid_demo_user}
  └─ Ajouter champs utilisateur
□ VIDE (pas de transactions)

Guide complet: SETUP_TEST_ACCOUNTS.md
```

**Temps estimé:** 20-30 minutes (via Firebase Console)

---

#### Étape 2: Vérifier dans l'App

```
□ flutter run
□ Login avec test@fintrace.ci / Test@123456
  ✅ Doit afficher dashboard avec 531,500 FCFA
  ✅ Doit afficher 10 transactions
  ✅ Doit afficher graphiques

□ Logout puis Login demo@fintrace.ci / Demo@123456
  ✅ Doit afficher dashboard VIERGE (0 FCFA)
  ✅ Aucune transaction
  ✅ Graphiques avec "Aucune donnée"

□ Tester créer une transaction avec demo@fintrace.ci
  ✅ Doit fonctionner
  ✅ Solde doit se mettre à jour
```

**Temps estimé:** 5 minutes

---

## 🎁 Avantages des Comptes Pré-créés

✅ **Testeurs n'ont rien à créer** - Pas de friction  
✅ **Données de test cohérentes** - Tous les testeurs voient la même chose  
✅ **Solde correct** - 531,500 FCFA pré-calculé  
✅ **Transactions variées** - 10 cas d'usage différents  
✅ **Compte vierge disponible** - Pour découvrir  
✅ **Prêt pour distribution** - APK + Comptes = Tests rapides

---

## 📊 Résumé des Comptes

### Compte 1: test@fintrace.ci

| Champ | Valeur |
|-------|--------|
| **Email** | test@fintrace.ci |
| **Password** | Test@123456 |
| **DisplayName** | Test User |
| **Solde** | 531,500 FCFA |
| **Transactions** | 10 |
| **Catégories** | 6 (Nourriture, Transport, Logement, Santé, Épargne, Divertissement) |
| **Utilité** | Test complet avec données réalistes |

#### Détail des 10 Transactions:

```
1. ✅ Salaire         +500,000 (income)   → Revenus Salaires
2. ✅ Épicerie        -25,000  (expense)  → Nourriture
3. ✅ Essence         -8,500   (expense)  → Transport
4. ✅ Divertissement  -15,000  (expense)  → Divertissement
5. ✅ Loyer           -150,000 (expense)  → Logement
6. ✅ Bonus           +100,000 (income)   → Revenus Salaires
7. ✅ Courses         -35,000  (expense)  → Nourriture
8. ✅ Transport       -5,000   (expense)  → Transport
9. ✅ Santé           -30,000  (expense)  → Santé
10.✅ Épargne         -200,000 (transfer) → Épargne

═══════════════════════════════════════════════════
Solde = (500k + 100k + 200k) - (25k + 8.5k + 15k + 150k + 35k + 5k + 30k)
      = 800k - 268.5k = 531,500 FCFA ✅
```

---

### Compte 2: demo@fintrace.ci

| Champ | Valeur |
|-------|--------|
| **Email** | demo@fintrace.ci |
| **Password** | Demo@123456 |
| **DisplayName** | Demo User |
| **Solde** | 0 FCFA |
| **Transactions** | 0 |
| **Utilité** | Découvrir les fonctionnalités de zéro |

**Cas d'usage:**
- Testeur peut créer ses propres transactions
- Tester formulaire d'ajout
- Vérifier que les nouveaux montants sont corrects
- Tester avec ses propres données

---

## 🚀 Checklist de Déploiement

### Avant de partager l'APK:

```
□ Comptes créés dans Firebase
  □ test@fintrace.ci avec 10 transactions
  □ demo@fintrace.ci vierge

□ APK construit: flutter build apk --release
  □ Taille: ~55 MB
  □ Version: 1.0.0

□ Guides prêts
  □ BETA_TESTER_GUIDE.md
  □ USER_TESTING_GUIDE.md
  □ BUILD_DISTRIBUTION_GUIDE.md

□ Distribution choisie
  □ Google Drive
  □ Firebase App Distribution
  □ GitHub Releases
  □ Direct APK

□ Email de distribution prêt
  □ Lien APK
  □ Lien guide testeur
  □ Comptes de test (test@/demo@)
  □ Contact support
  □ Date limite feedback

□ Support setup
  □ Email disponible
  □ WhatsApp disponible
  □ Formulaire feedback (optionnel)
```

---

## ⏱️ Timeline Setup

```
Jour 1 (23 Jan):
├─ 10 min: Lire SETUP_TEST_ACCOUNTS.md
├─ 20-30 min: Créer comptes dans Firebase Console
├─ 5 min: Tester dans l'app
├─ Build APK
└─ ✅ Prêt à distribuer

Jour 2-5 (24-28 Jan):
├─ Distribuer APK via lien
├─ Envoyer BETA_TESTER_GUIDE.md
├─ Testeurs téléchargent
├─ Testeurs créent des comptes OR utilisent test@/demo@
└─ Testeurs signalent bugs

Jour 6-7 (29-30 Jan):
├─ Collecter feedback
├─ Documenter bugs
└─ Planifier v1.0.1 hotfix
```

---

## 🎯 Quick Start Guide (Pour Vous)

**Vous, en tant que développeur:**

### Créer les Comptes (Première fois):

```bash
# Option 1: Via Firebase Console (Simple)
1. Ouvrir https://console.firebase.google.com
2. Suivre SETUP_TEST_ACCOUNTS.md
3. Créer 2 comptes + transactions
4. Copier UIDs et vérifier

# Option 2: Via Script (Rapide)
flutter run lib/scripts/setup_test_accounts.dart
# ✅ Comptes créés automatiquement
```

### Vérifier que tout fonctionne:

```bash
flutter run

# Login test@fintrace.ci / Test@123456
# ✅ Dashboard avec solde 531,500

# Logout
# Login demo@fintrace.ci / Demo@123456
# ✅ Dashboard vierge

# Ajouter transaction
# ✅ Solde mis à jour
```

### Distribuer:

```bash
flutter build apk --release

# Partager APK + BETA_TESTER_GUIDE.md
# Les testeurs utilisent immédiatement test@fintrace.ci
# Boom! Tests lancés! 🚀
```

---

## ❓ FAQ Setup

### Q: Dois-je créer les comptes avant de distribuer?
**R:** OUI! C'est OBLIGATOIRE. Les testeurs ont besoin des comptes pour accéder immédiatement.

### Q: Puis-je distribuer l'APK avant de créer les comptes?
**R:** NON. Les testeurs ne pourront que créer des comptes vierges.

### Q: Combien de temps pour créer les comptes?
**R:** 20-30 min via Console, 2-3 min via Script.

### Q: Les transactions sont correctes?
**R:** OUI. Solde = 531,500 FCFA. Vérifié!

### Q: Je peux réutiliser ces comptes pour chaque version?
**R:** OUI, mais supprimez les transactions modifiées par testeurs entre versions.

### Q: Et si je veux des données différentes?
**R:** Modifiez SETUP_TEST_ACCOUNTS.md + lib/scripts/setup_test_accounts.dart

---

## ✨ Prochaines Actions

```
1️⃣  Lire SETUP_TEST_ACCOUNTS.md complet
2️⃣  Créer les 2 comptes dans Firebase Console
3️⃣  Vérifier avec flutter run
4️⃣  Build APK: flutter build apk --release
5️⃣  Distribuer APK + BETA_TESTER_GUIDE.md
6️⃣  Attendre feedback
7️⃣  Documenter bugs
8️⃣  Planifier v1.0.1
```

---

**Status:** 🔴 À FAIRE (créer comptes) → 🟢 PRÊT (après setup)

**Guide Complet:** [SETUP_TEST_ACCOUNTS.md](SETUP_TEST_ACCOUNTS.md)

---

**Version:** 1.0.0  
**Dernière mise à jour:** 23 Jan 2026
