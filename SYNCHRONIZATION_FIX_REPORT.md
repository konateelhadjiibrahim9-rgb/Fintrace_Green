# Rapport de Correction des Synchronisations

## Date: 24 Avril 2026

## Problèmes Identifiés

### 1. Règles Firestore Dupliquées
**Fichier:** `firestore.rules`
**Problème:** Les règles pour `/subscriptions` sont définies deux fois (lignes 63-69 et 127-131)
**Impact:** Comportement imprévisible des permissions

### 2. Format de Dates Incompatible
**Backend:** Utilise `new Date().toISOString()` (chaînes ISO)
**Flutter:** Utilise `Timestamp.fromDate()` (objets Firestore)
**Impact:** Erreurs de parsing, requêtes échouent

### 3. Structure Utilisateur Non Alignée
**Backend attend:**
- `fullName`, `profile`, `isAdmin`, `permissions`
- `subscription` comme chaîne ('free', 'premium')

**Flutter crée:**
- Via Firebase Auth directement
- Structure différente dans Firestore

### 4. Collections Mobile Money
**Flutter utilise:**
- `mobileMoneyAccounts` (sous-collection)
- `mobileMoneyTransactions` (sous-collection)

**Backend peut ne pas voir** ces données si les règles ne sont pas correctes.

## Plan de Correction

### Phase 1: Correction Immédiate des Règles Firestore

```javascript
// Supprimer les lignes dupliquées 127-131 dans firestore.rules
// Garder uniquement la première définition (lignes 63-69)
```

### Phase 2: Standardisation des Dates

**Option A - Backend (Recommandée):**
Modifier le backend pour utiliser Firestore Timestamps:
```javascript
// Au lieu de:
createdAt: new Date().toISOString()
// Utiliser:
createdAt: admin.firestore.Timestamp.now()
```

**Option B - Flutter:**
Modifier Flutter pour utiliser des chaînes ISO (moins recommandé)

### Phase 3: Synchronisation des Modèles Utilisateur

Créer une fonction de normalisation dans le backend:
```javascript
function normalizeUserData(userData) {
  return {
    uid: userData.uid,
    email: userData.email,
    fullName: userData.fullName || userData.displayName || '',
    profile: userData.profile || {},
    role: userData.role || 'user',
    isAdmin: userData.isAdmin || false,
    isActive: userData.isActive !== false,
    createdAt: userData.createdAt || new Date().toISOString(),
    updatedAt: new Date().toISOString(),
  };
}
```

### Phase 4: Vérification des Collections

Vérifier que les collections suivantes sont cohérentes:
- `users/{userId}/mobileMoneyAccounts`
- `users/{userId}/mobileMoneyTransactions`
- `subscriptions` (collection globale)
- `paymentMethods` (collection globale)
- `paymentTransactions` (collection globale)

## Actions Immédiates Requises

1. **Corriger firestore.rules** - Supprimer duplication
2. **Redéployer les règles** : `firebase deploy --only firestore:rules`
3. **Vérifier backend** - S'assurer qu'il lit/écrit dans les bonnes collections
4. **Test de synchronisation** - Créer un utilisateur et vérifier la cohérence

## Vérification Post-Correction

1. Créer un utilisateur via l'app Flutter
2. Vérifier qu'il apparaît dans l'admin panel
3. Modifier l'abonnement via l'admin
4. Vérifier que l'app Flutter voit le changement
5. Créer une transaction et vérifier qu'elle apparaît partout
