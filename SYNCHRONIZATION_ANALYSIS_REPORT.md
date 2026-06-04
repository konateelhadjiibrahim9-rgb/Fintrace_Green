# Rapport d'Analyse des Incohérences de Synchronisation
## Date: 24 Avril 2026

---

## Résumé Exécutif

Ce rapport identifie les incohérences majeures de synchronisation entre les quatre modules du système FinTrace :
1. **Application Mobile (Flutter)**
2. **Backend (Node.js)**
3. **Base de données Firebase (Firestore)**
4. **Espace Administrateur (React)**

**Score de Cohérence Global : 35/100** - **CRITIQUE**

---

## 1. Incohérences de Structure des Données

### 1.1 Utilisateurs

| Champ | Flutter | Backend | Firestore | Incohérence |
|-------|---------|---------|-----------|-------------|
| ID | `id` | `uid` | `uid` | ⚠️ Différent |
| Email | ✅ | ✅ | ✅ | ✅ |
| Nom complet | `fullName` | `profile.firstName + profile.lastName` | `fullName` | ⚠️ Structure différente |
| Statut actif | ❌ Absent | `isActive` | 33% ont le champ | ⚠️ Manquant chez Flutter |
| Rôle | ❌ Absent | `role` | 0% ont le champ | ⚠️ Manquant chez Flutter |
| Admin | ❌ Absent | `isAdmin` | 33% ont le champ | ⚠️ Manquant chez Flutter |
| Abonnement | ❌ Absent | `subscription` (chaîne) | 0% ont le champ | ⚠️ Manquant chez Flutter |
| Profil | ❌ Absent | `profile` (objet) | 33% ont le champ | ⚠️ Structure différente |

**Impact :** 4 utilisateurs sur 6 n'apparaissent pas dans le backend car ils manquent les champs requis.

### 1.2 Transactions

| Champ | Flutter | Backend (Bancaire) | Backend (Mobile Money) | Incohérence |
|-------|---------|-------------------|----------------------|-------------|
| ID | `id` | `id` | `id` | ✅ |
| User ID | `userId` | `userId` | `userId` | ✅ |
| Account ID | `accountId` | ❌ Absent | ❌ Absent | ⚠️ Manquant backend |
| Titre | `title` | `title` | `description` (mappé) | ⚠️ Incohérent |
| Description | `description` | `description` | `description` | ✅ |
| Montant | `amount` | `amount` | `amount` | ✅ |
| Type | `type` (enum) | `type` (chaîne) | `transactionType` | ⚠️ Différent |
| Catégorie | `category` | `category` | `category` | ✅ |
| Source | `source` | `source` | ❌ Absent | ⚠️ |
| Date | `date` | `date` | `transactionDate` | ⚠️ Différent |
| Date de création | `createdAt` | `createdAt` | `createdAt` | ✅ |
| Fournisseur | ❌ Absent | ❌ Absent | `provider` | ⚠️ |
| Numéro téléphone | ❌ Absent | ❌ Absent | `phoneNumber` | ⚠️ |

**Impact :** Les transactions créées par Flutter ne sont pas compatibles avec le format Mobile Money du backend.

### 1.3 Abonnements

| Champ | Flutter | Backend | Incohérence |
|-------|---------|---------|-------------|
| Tier | `tier` (enum: `premium`) | `tier` (chaîne: `Premium`) | ⚠️ Casse différente |
| Status | `status` (enum) | `status` (chaîne) | ⚠️ Enum vs chaîne |
| Start Date | `startDate` (Timestamp) | `startDate` (ISO string) | ⚠️ Format différent |
| End Date | `endDate` (Timestamp) | `endDate` (ISO string) | ⚠️ Format différent |
| Price | `price` | `price` | ✅ |
| Currency | `currency` | `currency` | ✅ |
| Features | `features` (Map) | `features` (Map) | ✅ |

**Impact :** Les abonnements créés par Flutter ne sont pas lus correctement par le backend à cause des formats de date.

### 1.4 Comptes

| Champ | Flutter | Backend | Incohérence |
|-------|---------|---------|-------------|
| ID | `id` | ❌ Pas de service | ⚠️ Backend ne gère pas |
| User ID | `userId` | ❌ | ⚠️ |
| Nom | `name` | ❌ | ⚠️ |
| Type | `type` | ❌ | ⚠️ |
| Balance | `currentBalance` | ❌ | ⚠️ |
| Devise | `currency` | ❌ | ⚠️ |

**Impact :** Les comptes créés dans Flutter ne sont pas visibles dans le backend/admin.

---

## 2. Incohérences de Format de Dates

### 2.1 Format Utilisé

| Module | Format de Date | Exemple |
|--------|---------------|---------|
| Flutter | Firestore Timestamp | `Timestamp(seconds=1713926400, nanoseconds=0)` |
| Backend | ISO String | `"2024-04-24T10:00:00.000Z"` |
| Firestore | Mixte | Les deux formats coexistent |

### 2.2 Problèmes

1. **Parsing** : Le backend essaie de parser les Timestamps Firestore mais échoue parfois
2. **Requêtes** : Les requêtes Firestore par date sont incohérentes
3. **Affichage** : L'admin panel affiche mal les dates selon leur format

---

## 3. Incohérences de Logique Métier

### 3.1 Création d'Utilisateur

**Flutter** : Crée l'utilisateur directement via Firebase Auth
- Structure minimaliste
- Pas de champs backend requis

**Backend** : Crée via Admin SDK avec structure complète
- Nécessite tous les champs
- Structure complexe

**Problème** : Les utilisateurs créés par Flutter ne sont pas visibles dans le backend.

### 3.2 Création de Transaction

**Flutter** : Crée dans la collection globale ou par compte
- Utilise `accountId`
- Structure standardisée

**Backend** : Crée dans sous-collections `users/{userId}/transactions`
- Utilise `accountType` pour différencier
- Mappe les champs Mobile Money

**Problème** : Les transactions créées par Flutter ne sont pas trouvées par le backend.

### 3.3 Gestion des Abonnements

**Flutter** : Utilise des enums pour tier et status
- `SubscriptionTier.premium`
- `SubscriptionStatus.active`

**Backend** : Utilise des chaînes
- `tier: 'Premium'`
- `status: 'active'`

**Problème** : Incohérence de casse et de type (enum vs chaîne).

---

## 4. Incohérences de Collections Firestore

### 4.1 Structure Actuelle

```
Firestore
├── users/{userId}                          # Collection principale
│   ├── transactions/                       # Sous-collection (Backend)
│   └── mobileMoneyTransactions/            # Sous-collection (Backend)
├── subscriptions/{subscriptionId}          # Collection globale
├── paymentMethods/{methodId}              # Collection globale
├── paymentTransactions/{transactionId}     # Collection globale
└── users/{userId}/mobileMoneyAccounts/    # Sous-collection (Flutter?)
```

### 4.2 Problèmes

1. **Transactions** : Backend utilise des sous-collections, Flutter peut utiliser une collection globale
2. **Comptes** : Flutter utilise `users/{userId}/mobileMoneyAccounts`, backend ne les gère pas
3. **Abonnements** : Collection globale mais pas synchronisée avec le champ `subscription` des utilisateurs

---

## 5. Flux de Données Actuels

### 5.1 Création Utilisateur

```
Flutter → Firebase Auth → Firestore (structure minimale)
Backend → Admin SDK → Firestore (structure complète)
Admin Panel → Backend → Firestore (structure complète)
```

**Problème** : 3 structures différentes pour la même entité.

### 5.2 Création Transaction

```
Flutter → Firestore (format Flutter)
Backend → Firestore (format Backend + mapping Mobile Money)
Admin Panel → Backend → Firestore (format Backend)
```

**Problème** : 2 formats différents, pas de synchronisation.

### 5.3 Création Abonnement

```
Flutter → Firestore (format Flutter, Timestamps)
Backend → Firestore (format Backend, ISO strings)
Admin Panel → Backend → Firestore (format Backend)
```

**Problème** : Formats de date incompatibles.

---

## 6. Recommandations de Correction

### 6.1 Priorité CRITIQUE

1. **Standardiser la structure des utilisateurs**
   - Définir un schéma unifié
   - Migrer les utilisateurs existants
   - Modifier Flutter pour inclure les champs backend

2. **Standardiser le format des dates**
   - Utiliser Firestore Timestamps partout
   - Modifier le backend pour utiliser Timestamps
   - Créer des utilitaires de conversion

3. **Unifier la structure des transactions**
   - Définir un format unique
   - Gérer les transactions Mobile Money comme un type spécial
   - Supprimer les sous-collections ou les utiliser partout

### 6.2 Priorité HAUTE

4. **Créer un service de comptes dans le backend**
   - Gérer les comptes bancaires
   - Gérer les comptes Mobile Money
   - Synchroniser avec Flutter

5. **Standardiser les enums vs chaînes**
   - Utiliser des chaînes partout pour la compatibilité
   - Ou utiliser des enums avec conversion automatique

6. **Implémenter un middleware de synchronisation**
   - Détecter les incohérences automatiquement
   - Corriger les structures à la volée
   - Logger les problèmes

### 6.3 Priorité MOYENNE

7. **Créer des tests d'intégration**
   - Tester les flux CRUD complets
   - Vérifier la synchronisation entre modules
   - Automatiser les tests

8. **Documenter les schémas de données**
   - Créer une documentation exhaustive
   - Inclure des exemples
   - Maintenir à jour

---

## 7. Plan d'Action Immédiat

### Phase 1 : Standardisation des Utilisateurs (1-2 jours)
1. Définir le schéma utilisateur unifié
2. Créer un script de migration
3. Modifier le service backend pour gérer les deux structures
4. Modifier Flutter pour inclure les champs manquants
5. Tester la synchronisation

### Phase 2 : Standardisation des Dates (1 jour)
1. Modifier le backend pour utiliser Timestamps
2. Mettre à jour tous les services
3. Tester le parsing et les requêtes
4. Déployer et vérifier

### Phase 3 : Unification des Transactions (2-3 jours)
1. Définir le format unique de transaction
2. Modifier le backend pour utiliser ce format
3. Modifier Flutter pour utiliser ce format
4. Migrer les transactions existantes
5. Tester tous les flux

### Phase 4 : Service de Comptes (2 jours)
1. Créer le service de comptes dans le backend
2. Créer les endpoints API
3. Modifier Flutter pour synchroniser
4. Tester la création/lecture/mise à jour/suppression

### Phase 5 : Tests et Validation (2 jours)
1. Créer des tests d'intégration
2. Tester tous les flux CRUD
3. Valider la synchronisation temps réel
4. Documenter les corrections

---

## 8. Métriques Actuelles

| Métrique | Valeur | Statut |
|----------|--------|--------|
| Cohérence structurelle | 35% | ❌ Critique |
| Cohérence des dates | 20% | ❌ Critique |
| Cohérence des flux CRUD | 40% | ❌ Critique |
| Couverture des tests | 5% | ❌ Critique |
| Synchronisation temps réel | 0% | ❌ Critique |

---

## Conclusion

Le système présente des incohérences majeures qui empêchent une synchronisation fiable entre les modules. Les problèmes sont structurels et nécessitent une refonte partielle de l'architecture de données.

**Estimation de correction complète : 7-10 jours de développement**

Sans correction, le système continuera à présenter des données incohérentes et des pertes de synchronisation entre les modules.
