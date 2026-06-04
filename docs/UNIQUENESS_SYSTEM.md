# Système d'Unicité des Emails et Numéros de Téléphone

## 📋 Vue d'ensemble

Ce système garantit l'intégrité des données en assurant que chaque email et chaque numéro de téléphone est unique dans l'ensemble du système FinTrace Green. Aucun utilisateur ne peut enregistrer un email ou un numéro déjà utilisé, que ce soit pour un même compte ou pour un autre compte.

---

## 🎯 Objectifs

- **Intégrité des données** : Éviter les doublons d'emails et numéros de téléphone
- **Sécurité** : Empêcher les usurpations d'identité
- **Expérience utilisateur** : Validation en temps réel lors de l'inscription
- **Protection backend** : Vérification côté serveur avant toute création

---

## 🏗️ Architecture

### Backend (Node.js)

| Fichier | Description |
|---------|-------------|
| `uniqueness.service.js` | Service de vérification et gestion d'unicité |
| `uniqueness.controller.js` | Contrôleur API REST |
| `uniqueness.routes.js` | Routes API (publiques et privées) |
| `auth.service.js` | Intégration dans l'inscription |
| `init-firestore-indexes.js` | Script d'initialisation Firestore |

### Frontend (Flutter)

| Fichier | Description |
|---------|-------------|
| `uniqueness_provider.dart` | Provider Riverpod pour validation temps réel |
| `signup_screen.dart` | Validation lors de l'inscription |
| `mobile_money_connection_screen.dart` | Validation lors de l'ajout de compte MM |

---

## 🔌 API Endpoints

| Endpoint | Méthode | Description | Auth |
|----------|---------|-------------|------|
| `/api/uniqueness/check-email` | GET | Vérifie si un email est déjà utilisé | ❌ Public |
| `/api/uniqueness/check-phone` | GET | Vérifie si un téléphone est déjà utilisé | ❌ Public |
| `/api/uniqueness/check-both` | POST | Vérifie email et téléphone simultanément | ❌ Public |
| `/api/uniqueness/update-email` | POST | Met à jour l'email d'un utilisateur | ✅ Requise |
| `/api/uniqueness/update-phone` | POST | Met à jour le téléphone d'un utilisateur | ✅ Requise |

---

## 📊 Structure des Données Firestore

### Collection : `uniqueEmails`

Chaque document représente un email unique.

```json
{
  "userId": "user_uid",
  "email": "user@example.com",
  "registeredAt": "2024-01-01T00:00:00.000Z"
}
```

### Collection : `uniquePhones`

Chaque document représente un numéro de téléphone unique.

```json
{
  "userId": "user_uid",
  "phoneNumber": "+2250123456789",
  "type": "user|mobileMoneyAccount",
  "registeredAt": "2024-01-01T00:00:00.000Z"
}
```

---

## 🔄 Flux de Validation

### Inscription d'un utilisateur

```
┌─────────────────────────────────────────────────────────────────┐
│  1. Utilisateur saisit email et téléphone                        │
├─────────────────────────────────────────────────────────────────┤
│  2. Frontend valide en temps réel (debounce 500ms)               │
│     - Appel API /check-email                                     │
│     - Appel API /check-phone                                     │
├─────────────────────────────────────────────────────────────────┤
│  3. Backend vérifie dans les collections d'unicité               │
│     - uniqueEmails (Firestore)                                    │
│     - uniquePhones (Firestore)                                    │
│     - users (double vérification)                                 │
│     - mobileMoneyAccounts (pour téléphone)                       │
├─────────────────────────────────────────────────────────────────┤
│  4. Si unique → Enregistrement dans collections d'unicité         │
│     - registerEmail()                                            │
│     - registerPhone()                                            │
├─────────────────────────────────────────────────────────────────┤
│  5. Création du compte utilisateur                               │
└─────────────────────────────────────────────────────────────────┘
```

### Ajout d'un compte Mobile Money

```
┌─────────────────────────────────────────────────────────────────┐
│  1. Utilisateur saisit numéro de téléphone MM                    │
├─────────────────────────────────────────────────────────────────┤
│  2. Frontend valide en temps réel                                 │
│     - Appel API /check-phone                                     │
├─────────────────────────────────────────────────────────────────┤
│  3. Backend vérifie unicité du téléphone                          │
│     - uniquePhones (Firestore)                                    │
│     - users (double vérification)                                 │
│     - mobileMoneyAccounts (tous les utilisateurs)                 │
├─────────────────────────────────────────────────────────────────┤
│  4. Si unique → Procède à la vérification SMS                    │
├─────────────────────────────────────────────────────────────────┤
│  5. Après vérification SMS → Enregistrement compte MM             │
└─────────────────────────────────────────────────────────────────┘
```

---

## ⚙️ Configuration

### Normalisation des données

**Emails :**
- Conversion en minuscules
- Suppression des espaces
- Trim

**Téléphones :**
- Suppression des espaces
- Suppression des tirets
- Suppression des parenthèses
- Conservation du format international (+225...)

### Validation

**Email :**
- Regex : `^[^\s@]+@[^\s@]+\.[^\s@]+$`
- Vérification format avant appel API

**Téléphone :**
- Minimum 10 chiffres
- Uniquement des chiffres après normalisation

---

## 🔒 Sécurité

### Protection implémentée

1. **Double vérification** : Collections d'unicité + collections originales
2. **Normalisation** : Format uniforme pour éviter les doublons
3. **Validation temps réel** : Feedback immédiat à l'utilisateur
4. **Debounce frontend** : 500ms pour éviter trop de requêtes
5. **Validation backend** : Vérification finale avant création
6. **Transaction Firestore** : Garantie d'atomicité

### Gestion des conflits

Si un conflit est détecté :
- **Frontend** : Affiche message d'erreur immédiat
- **Backend** : Renvoie erreur 409 (Conflict)
- **Code d'erreur** : `EMAIL_EXISTS` ou `PHONE_EXISTS`

---

## 🧪 Initialisation

### Script d'initialisation

```bash
# Initialiser les collections d'unicité
node backend/scripts/init-firestore-indexes.js

# Migrer les données existantes
node backend/scripts/init-firestore-indexes.js --migrate
```

### Ce que fait le script

1. **Crée les collections** :
   - `uniqueEmails` avec métadonnées
   - `uniquePhones` avec métadonnées

2. **Migre les données existantes** (option `--migrate`) :
   - Emails des utilisateurs existants
   - Téléphones des utilisateurs existants
   - Téléphones des comptes Mobile Money existants

3. **Génère les index recommandés** :
   - `users.email` (ASC)
   - `users.phoneNumber` (ASC)
   - `mobileMoneyAccounts.phoneNumber` (ASC)

---

## 📱 Flutter Provider

### UniquenessProvider

**Fonctionnalités :**
- `checkEmail(String email)` : Vérifie email avec debounce
- `checkPhone(String phone)` : Vérifie téléphone avec debounce
- `checkBoth({email, phone})` : Vérification simultanée
- `reset()` : Réinitialise l'état

**État :**
```dart
class UniquenessState {
  Map<String, bool> emailStatus;    // email -> isTaken
  Map<String, bool> phoneStatus;    // phone -> isTaken
  Map<String, String> emailMessages;
  Map<String, String> phoneMessages;
  bool isLoading;
  String? error;
}
```

**Utilisation :**
```dart
final uniquenessState = ref.watch(uniquenessProvider);

// Vérifier email
ref.read(uniquenessProvider.notifier).checkEmail(email);

// Vérifier téléphone
ref.read(uniquenessProvider.notifier).checkPhone(phone);

// Vérifier unicité
if (uniquenessState.isEmailTaken(email)) {
  // Email déjà utilisé
}
```

---

## 🚀 Déploiement

### Étapes

1. **Exécuter le script d'initialisation** :
   ```bash
   node backend/scripts/init-firestore-indexes.js --migrate
   ```

2. **Créer les index Firestore** :
   - Via console Firebase
   - Ou via CLI : `firebase firestore:indexes`

3. **Redémarrer le backend** :
   ```bash
   npm start
   ```

4. **Rebuild l'application Flutter** :
   ```bash
   flutter build apk
   ```

---

## 🔧 Maintenance

### Nettoyage des données

**Supprimer un utilisateur** :
```javascript
await uniquenessService.cleanupUserRegistrations(userId);
```

**Mettre à jour un email** :
```javascript
await uniquenessService.updateEmail(oldEmail, newEmail, userId);
```

**Mettre à jour un téléphone** :
```javascript
await uniquenessService.updatePhone(oldPhone, newPhone, userId);
```

### Surveillance

**Logs à surveiller** :
- `Email déjà utilisé` : Tentative de duplication
- `Téléphone déjà utilisé` : Tentative de duplication
- `Erreur enregistrement email/phone` : Problème technique

---

## 📝 Notes importantes

1. **Performance** : Le debounce de 500ms réduit la charge serveur
2. **Scalabilité** : Les collections Firestore sont optimisées pour les requêtes
3. **Compatibilité** : Fonctionne avec Firebase Auth et Firestore
4. **Réversibilité** : Le script de migration peut être exécuté plusieurs fois
5. **Sécurité** : Les routes de mise à jour nécessitent une authentification

---

## 🎯 Résultat

Après l'implémentation :
- ✅ **Aucun doublon d'email** dans le système
- ✅ **Aucun doublon de téléphone** dans le système
- ✅ **Validation en temps réel** pour l'utilisateur
- ✅ **Protection backend** garantie
- ✅ **Intégrité des données** maintenue
