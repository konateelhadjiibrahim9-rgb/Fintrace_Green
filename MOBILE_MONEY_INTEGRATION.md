# Intégration Mobile Money - Architecture & Documentation

## Vue d'ensemble

L'intégration Mobile Money permet aux utilisateurs de connecter leurs comptes Orange Money, Moov Money, MTN Mobile Money, Wave et Airtel Money pour synchroniser automatiquement leurs transactions et les importer dans FinTrace.

## Architecture

### 1. Modèles de données

#### `MobileMoneyProvider` (enum)
- Définit les 5 opérateurs supportés
- Contient les informations de branding (nom, code, couleur)

#### `MobileMoneyAccount`
```dart
- id: String
- userId: String
- provider: MobileMoneyProvider
- phoneNumber: String
- accountName: String
- isActive: bool
- lastSyncDate: DateTime?
- lastSyncError: String?
- createdAt: DateTime
- updatedAt: DateTime
```

#### `MobileMoneyTransaction`
```dart
- id: String
- userId: String
- mobileMoneyAccountId: String
- provider: MobileMoneyProvider
- externalId: String (ID de la transaction chez le provider)
- type: MobileMoneyTransactionType (deposit, withdrawal, transfer, payment, refund, fee)
- status: MobileMoneyTransactionStatus (pending, completed, failed, cancelled)
- amount: double
- currency: String
- description: String
- counterparty: String?
- transactionDate: DateTime
- imported: bool (true si déjà importée dans les transactions FinTrace)
- importedTransactionId: String?
- rawData: Map<String, dynamic>? (données brutes de l'API)
- createdAt: DateTime
```

### 2. Repositories

#### `MobileMoneyAccountRepository`
- CRUD complet pour les comptes Mobile Money
- Stream pour écouter les changements en temps réel
- Mise à jour du statut de synchronisation

#### `MobileMoneyTransactionRepository`
- CRUD pour les transactions Mobile Money
- Récupération par `externalId` pour éviter les doublons
- Filtrage par compte, statut d'import, dates
- Comptage des transactions non importées
- Marquage des transactions comme importées

### 3. Services

#### `MobileMoneyApiService`
Gère les appels aux APIs des opérateurs Mobile Money.

**Méthodes:**
- `authenticate()`: Authentification auprès d'un provider
- `fetchTransactions()`: Récupération des transactions
- `getBalance()`: Récupération du solde

**Endpoints (à adapter selon les APIs réelles):**
- Orange Money: `https://api.orange.com/orange-money-webpay/ci/v1/`
- Moov Money: `https://api.moov-africa.ci/v1/`
- MTN Money: `https://api.mtn.ci/collection/v1/`
- Wave: `https://api.wave.com/v1/`
- Airtel Money: `https://api.airtel.ci/merchant/v1/`

#### `MobileMoneySyncService`
Service principal de synchronisation.

**Méthodes:**
- `syncAccount()`: Synchronise un compte spécifique
- `syncAllAccounts()`: Synchronise tous les comptes actifs d'un utilisateur
- `importMobileMoneyTransaction()`: Importe une transaction MM vers les transactions FinTrace
- `importAllPendingTransactions()`: Import en masse des transactions non importées
- `storeToken()`: Stockage sécurisé du token d'authentification
- `deleteToken()`: Suppression du token

**Flux de synchronisation:**
1. Récupération du token stocké (chiffré)
2. Appel API pour récupérer les transactions depuis la dernière sync
3. Vérification des doublons via `externalId`
4. Création des nouvelles transactions dans Firestore
5. Mise à jour du statut de sync du compte

**Import de transaction:**
1. Conversion du type Mobile Money vers type FinTrace
2. Catégorisation automatique via `AutoCategoryService`
3. Création de la transaction dans le repository principal
4. Marquage de la transaction MM comme importée

### 4. Providers (Riverpod)

#### `mobileMoneyAccountsProvider`
Stream des comptes Mobile Money d'un utilisateur.

#### `mobileMoneyTransactionsProvider`
Stream des transactions Mobile Money avec filtres (compte, statut d'import).

#### `unimportedTransactionsCountProvider`
Compte des transactions en attente d'import.

#### `MobileMoneyNotifier`
StateNotifier pour gérer les actions:
- `connectAccount()`: Connexion d'un nouveau compte
- `disconnectAccount()`: Déconnexion d'un compte
- `syncAccount()`: Synchronisation manuelle
- `syncAllAccounts()`: Synchronisation de tous les comptes
- `importTransaction()`: Import d'une transaction
- `importAllPending()`: Import en masse
- `toggleAccountStatus()`: Activer/désactiver un compte

### 5. Écrans UI

#### `MobileMoneyConnectionScreen`
Écran de connexion d'un nouveau compte Mobile Money.

**Fonctionnalités:**
- Sélection du provider (Orange, Moov, MTN, Wave, Airtel)
- Saisie du nom du compte
- Saisie du numéro de téléphone
- Saisie du code PIN
- Authentification et stockage sécurisé du token
- Première synchronisation automatique

#### `MobileMoneyManagementScreen`
Écran de gestion des comptes Mobile Money connectés.

**Fonctionnalités:**
- Liste des comptes avec statut (actif/inactif)
- Affichage de la dernière sync et des erreurs
- Badge pour les transactions en attente d'import
- Actions par compte:
  - Synchroniser manuellement
  - Activer/désactiver
  - Déconnecter
- Bouton de synchronisation globale
- Bouton d'ajout de nouveau compte

#### `MobileMoneyTransactionsScreen`
Écran de visualisation et import des transactions Mobile Money.

**Fonctionnalités:**
- Liste des transactions avec filtrage (toutes / non importées)
- Affichage détaillé de chaque transaction:
  - Montant avec couleur (vert = entrée, rouge = sortie)
  - Type et statut
  - Date et contrepartie
  - Provider d'origine
- Actions:
  - Import individuel vers FinTrace
  - Import en masse de toutes les transactions non importées
- Badge de comptage des transactions en attente

## Sécurité

### Stockage des tokens
Les tokens d'authentification sont stockés via `flutter_secure_storage`:
- Chiffrement automatique sur iOS (Keychain)
- Chiffrement automatique sur Android (EncryptedSharedPreferences)
- Clé unique par compte: `mm_token_{accountId}`

### Firestore Security Rules (à ajouter)
```javascript
// Mobile Money Accounts
match /users/{userId}/mobileMoneyAccounts/{accountId} {
  allow read, write: if request.auth != null && request.auth.uid == userId;
}

// Mobile Money Transactions
match /users/{userId}/mobileMoneyTransactions/{transactionId} {
  allow read, write: if request.auth != null && request.auth.uid == userId;
}
```

### Firestore Indexes (à créer)
```
Collection: users/{userId}/mobileMoneyTransactions
- externalId (ASC)
- imported (ASC), transactionDate (DESC)
- mobileMoneyAccountId (ASC), transactionDate (DESC)
```

## Flux utilisateur

### 1. Connexion d'un compte
1. Utilisateur ouvre "Mobile Money" depuis le menu
2. Clique sur "Connecter un compte"
3. Sélectionne son opérateur
4. Saisit nom du compte, numéro et PIN
5. L'app authentifie auprès de l'API
6. Token stocké de manière sécurisée
7. Première synchronisation automatique
8. Retour à l'écran de gestion

### 2. Synchronisation automatique
- Peut être déclenchée périodiquement (à implémenter avec background tasks)
- Ou manuellement via le bouton de sync
- Récupère les nouvelles transactions depuis la dernière sync
- Stocke dans Firestore collection `mobileMoneyTransactions`

### 3. Import de transactions
1. Utilisateur voit le badge "X transactions en attente"
2. Clique pour voir la liste
3. Peut importer individuellement ou en masse
4. Les transactions sont:
   - Converties au format FinTrace
   - Catégorisées automatiquement
   - Ajoutées au compte par défaut
   - Marquées comme importées

### 4. Gestion des comptes
- Activer/désactiver la synchronisation automatique
- Voir l'historique de sync et les erreurs
- Déconnecter un compte (supprime le token)

## Prochaines étapes

### À implémenter
1. **Synchronisation périodique en arrière-plan**
   - Utiliser `workmanager` ou `flutter_background_service`
   - Sync toutes les heures ou quotidienne

2. **Webhooks (optionnel)**
   - Recevoir des notifications push des providers
   - Sync immédiate lors d'une nouvelle transaction

3. **Gestion des erreurs réseau**
   - Retry automatique en cas d'échec
   - Queue de synchronisation

4. **Réconciliation intelligente**
   - Détection des doublons entre transactions manuelles et importées
   - Suggestions de fusion

5. **Multi-devises**
   - Conversion automatique si nécessaire
   - Support XOF, EUR, USD, etc.

### APIs réelles des opérateurs
Les endpoints actuels sont des placeholders. Il faut:
1. S'inscrire auprès de chaque opérateur pour obtenir les credentials API
2. Lire la documentation officielle de chaque API
3. Adapter les appels et le parsing selon les specs réelles
4. Gérer les spécificités de chaque provider (formats, limites, etc.)

### Documentation des APIs officielles
- **Orange Money CI**: https://developer.orange.com/apis/orange-money-webpay/
- **Moov Money**: Contacter Moov Africa CI pour accès API
- **MTN Mobile Money**: https://momodeveloper.mtn.com/
- **Wave**: Contacter Wave pour accès API entreprise
- **Airtel Money**: https://developers.airtel.africa/

## Tests

### Tests unitaires à créer
- `mobile_money_sync_service_test.dart`
- `mobile_money_api_service_test.dart`
- `mobile_money_account_repository_test.dart`
- `mobile_money_transaction_repository_test.dart`

### Tests d'intégration
- Flux complet de connexion
- Synchronisation et import
- Gestion des erreurs API

## Notes techniques

### Dépendances ajoutées
- `flutter_secure_storage: ^9.0.0` pour le stockage sécurisé des tokens

### Collections Firestore
- `users/{userId}/mobileMoneyAccounts`
- `users/{userId}/mobileMoneyTransactions`

### Fichiers créés
```
lib/data/models/
  - mobile_money_provider.dart
  - mobile_money_account.dart
  - mobile_money_transaction.dart

lib/data/repositories/
  - mobile_money_account_repository.dart
  - mobile_money_transaction_repository.dart

lib/data/services/
  - mobile_money_api_service.dart
  - mobile_money_sync_service.dart

lib/presentation/providers/
  - mobile_money_provider.dart

lib/presentation/screens/mobile_money/
  - mobile_money_connection_screen.dart
  - mobile_money_management_screen.dart
  - mobile_money_transactions_screen.dart
```

## Support et maintenance

### Logs
Tous les services utilisent `AppLogger` pour tracer:
- Authentifications réussies/échouées
- Synchronisations (début, fin, erreurs)
- Imports de transactions
- Erreurs API

### Monitoring recommandé
- Taux de succès des authentifications
- Fréquence des synchronisations
- Nombre de transactions importées
- Erreurs API par provider
- Temps de réponse des APIs

---

**Date de création**: Février 2026  
**Version**: 1.0  
**Statut**: Architecture complète, implémentation initiale terminée, tests en attente
