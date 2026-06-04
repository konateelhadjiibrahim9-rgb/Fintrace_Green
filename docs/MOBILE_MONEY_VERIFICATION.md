# Vérification SMS pour Ajout de Comptes Mobile Money

## 📋 Vue d'ensemble

Ce système ajoute une couche de sécurité obligatoire lors de l'ajout d'un nouveau compte Mobile Money. L'utilisateur doit recevoir et saisir un code de confirmation par SMS sur le numéro associé avant que le compte ne soit activé.

---

## 🎯 Objectifs de sécurité

- **Authenticité** : Vérifier que l'utilisateur est bien le propriétaire du numéro de téléphone
- **Fiabilité** : Empêcher l'ajout frauduleux de comptes
- **Confiance** : Garantir que les comptes Mobile Money sont valides avant utilisation

---

## 🏗️ Architecture

### Backend (Node.js)

| Fichier | Description |
|---------|-------------|
| `mobileMoneyVerification.service.js` | Service de génération/vérification OTP |
| `mobileMoneyVerification.controller.js` | Contrôleur API REST |
| `mobileMoneyVerification.routes.js` | Routes API protégées |

### Frontend (Flutter)

| Fichier | Description |
|---------|-------------|
| `mobile_money_verification_provider.dart` | Provider Riverpod pour l'état de vérification |
| `mobile_money_connection_screen.dart` | Écran d'ajout avec vérification SMS |

---

## 🔌 API Endpoints

| Endpoint | Méthode | Description | Auth |
|----------|---------|-------------|------|
| `/api/mobile-money-verification/send-otp` | POST | Envoie un code OTP par SMS | ✅ Requise |
| `/api/mobile-money-verification/verify-otp` | POST | Vérifie le code saisi | ✅ Requise |
| `/api/mobile-money-verification/resend-otp` | POST | Renvoie un nouveau code | ✅ Requise |
| `/api/mobile-money-verification/status/:sessionId` | GET | Récupère le statut | ✅ Requise |

---

## 📱 Flux Utilisateur

```
┌─────────────────────────────────────────────────────────────────┐
│  1. Utilisateur remplit le formulaire (opérateur, numéro, solde) │
├─────────────────────────────────────────────────────────────────┤
│  2. Clique sur "Connecter le compte"                             │
├─────────────────────────────────────────────────────────────────┤
│  3. 📱 SMS envoyé avec code OTP à 6 chiffres                     │
├─────────────────────────────────────────────────────────────────┤
│  4. Overlay de vérification s'affiche                           │
├─────────────────────────────────────────────────────────────────┤
│  5. Utilisateur saisit le code reçu (6 champs)                  │
├─────────────────────────────────────────────────────────────────┤
│  6. ✅ Code vérifié → Compte créé automatiquement                │
│     ❌ Code invalide → 3 tentatives maximum                      │
│     ⏰ Expiré → Possibilité de renvoyer (après 60s)              │
└─────────────────────────────────────────────────────────────────┘
```

---

## ⚙️ Configuration

### Variables d'environnement (Backend)

Les mêmes variables que pour le SMS standard sont utilisées :

```env
# SMS Provider (Twilio, Africa's Talking, Vonage)
SMS_PROVIDER=twilio
TWILIO_ACCOUNT_SID=your_account_sid
TWILIO_AUTH_TOKEN=your_auth_token
TWILIO_PHONE_NUMBER=your_phone_number
```

### Paramètres du système

| Paramètre | Valeur | Description |
|-----------|--------|-------------|
| `otpExpiryMinutes` | 10 min | Durée de validité du code |
| `maxAttempts` | 3 | Nombre maximum de tentatives |
| `otpLength` | 6 | Longueur du code |

---

## 🔒 Sécurité

### Protection implémentée

1. **Tentatives limitées** : Maximum 3 essais par session
2. **Expiration automatique** : Code valide 10 minutes
3. **Nettoyage automatique** : Sessions expirées nettoyées périodiquement
4. **Masquage numéro** : Seuls les 4 derniers chiffres sont affichés
5. **Authentification requise** : JWT Firebase obligatoire pour toutes les routes

### Messages SMS

```
FinTrace Green - Code de vérification pour votre compte [OPERATEUR]: [CODE]. 
Valide pendant 10 minutes. Ne partagez ce code avec personne.
```

---

## 🧪 Test en Développement

En mode développement (`NODE_ENV=development`), le code OTP est retourné dans la réponse API pour faciliter les tests :

```json
{
  "success": true,
  "data": {
    "sessionId": "uuid",
    "code": "123456",  // ← Visible en dev uniquement
    "expiresAt": "2024-..."
  }
}
```

---

## 📁 Routes Flutter

| Route | Écran |
|-------|-------|
| `/accounts/mobile-money` | `MobileMoneyConnectionScreen` |

---

## 🎨 Interface Utilisateur

### Avant la vérification
- Info-bulle orange expliquant la vérification obligatoire
- Bouton "Connecter le compte" initie le processus

### Pendant la vérification
- Overlay modal avec 6 champs pour le code
- Timer de renvoi (60 secondes)
- Affichage des tentatives restantes
- Bouton "Annuler" pour retourner au formulaire

### Après vérification
- Compte créé automatiquement
- Message de succès
- Navigation vers la liste des comptes

---

## 📊 Modèle de données Firestore

### Collection : `mobileMoneyVerificationSessions`

```json
{
  "sessionId": "uuid",
  "userId": "user_uid",
  "phoneNumber": "+2250123456789",
  "provider": "orangeMoney",
  "accountData": { /* données du compte */ },
  "otp": "123456",
  "attempts": 0,
  "verified": false,
  "status": "pending",
  "createdAt": "timestamp",
  "expiresAt": "timestamp"
}
```

---

## 🚀 Déploiement

1. **Backend** : Redémarrer le serveur Node.js
2. **Flutter** : Rebuild l'application
3. **Configuration** : Vérifier les variables SMS dans `.env`

---

## 🔧 Maintenance

### Nettoyage des sessions

Endpoint admin pour nettoyer manuellement :
```bash
POST /api/mobile-money-verification/cleanup
```

Ou automatiquement via un cron job appelant :
```javascript
mobileMoneyVerificationService.cleanupExpiredSessions();
```

---

## 📝 Notes

- La vérification est **obligatoire** et ne peut pas être contournée
- Les comptes bancaires ne sont pas concernés par cette vérification
- Le numéro de téléphone saisi doit être valide et accessible
- En cas de problème SMS, l'utilisateur peut demander un renvoi après 60 secondes
