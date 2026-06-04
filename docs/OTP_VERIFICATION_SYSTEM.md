# 🔐 Système de Vérification OTP - FinTrace Green

## 📋 Vue d'ensemble

Ce système permet de vérifier les comptes utilisateurs après l'inscription via l'envoi d'un code OTP (One-Time Password) par **email** ou **SMS**. L'utilisateur doit saisir ce code pour accéder au tableau de bord, garantissant ainsi la fiabilité et la sécurité des données.

---

## ✨ Fonctionnalités

- 🔢 **Code OTP à 6 chiffres** généré aléatoirement
- 📧 **Envoi par Email** via SMTP, SendGrid, Mailgun ou Gmail
- 📱 **Envoi par SMS** via Twilio, Africa's Talking, Vonage ou Firebase
- ⏱️ **Validité de 10 minutes** pour chaque code
- 🔄 **Renvoi de code** possible après expiration
- 🚫 **Limite de 3 tentatives** pour la sécurité
- 🔒 **Masquage des contacts** pour la confidentialité

---

## 🏗️ Architecture

### Backend (Node.js/Express)

```
backend/
├── src/
│   ├── services/
│   │   ├── otp.service.js          # Génération et vérification OTP
│   │   ├── email.service.js          # Envoi d'emails
│   │   └── sms.service.js            # Envoi de SMS
│   ├── controllers/
│   │   └── verification.controller.js # API endpoints
│   ├── routes/
│   │   └── verification.routes.js    # Routes API
│   └── index.js                      # Intégration des routes
```

### Frontend (Flutter)

```
lib/
├── presentation/
│   ├── screens/
│   │   └── auth/
│   │       ├── otp_verification_screen.dart      # Saisie du code
│   │       └── verification_method_screen.dart   # Choix email/SMS
│   ├── providers/
│   │   └── verification_provider.dart            # Gestion d'état
│   └── router/
│       └── app_router.dart                       # Nouvelles routes
```

---

## 🔌 API Endpoints

### `POST /api/verification/send-otp`
Envoie un code OTP à l'utilisateur.

**Request Body:**
```json
{
  "userId": "string",
  "method": "email" | "sms",
  "contact": "user@email.com" | "+2250123456789",
  "fullName": "string (optionnel)"
}
```

**Response:**
```json
{
  "success": true,
  "message": "Code de vérification envoyé par email",
  "data": {
    "sessionId": "abc123",
    "method": "email",
    "contact": "u***r@email.com",
    "expiresAt": "2024-01-01T12:00:00Z"
  }
}
```

### `POST /api/verification/verify-otp`
Vérifie le code OTP saisi.

**Request Body:**
```json
{
  "sessionId": "string",
  "code": "123456"
}
```

**Response:**
```json
{
  "success": true,
  "message": "Compte vérifié avec succès",
  "data": {
    "verified": true,
    "method": "email",
    "userId": "uid123"
  }
}
```

### `POST /api/verification/resend-otp`
Renvoie un nouveau code OTP.

**Request Body:**
```json
{
  "sessionId": "string",
  "fullName": "string (optionnel)"
}
```

### `GET /api/verification/status/:sessionId`
Récupère le statut d'une session OTP.

### `GET /api/verification/user/:userId/status`
Vérifie le statut de vérification d'un utilisateur.

### `GET /api/verification/config`
Vérifie la configuration des services email et SMS.

---

## ⚙️ Configuration

### Variables d'environnement

Copiez `.env.example` vers `.env` et configurez :

#### Email
```env
EMAIL_PROVIDER=smtp  # smtp, sendgrid, mailgun, gmail
EMAIL_FROM=noreply@fintrace.green
SMTP_HOST=smtp.gmail.com
SMTP_PORT=587
SMTP_USER=your-email@gmail.com
SMTP_PASS=your-app-password
```

#### SMS
```env
SMS_PROVIDER=twilio  # twilio, africastalking, vonage, firebase
TWILIO_ACCOUNT_SID=ACxxxxxxxxxxxxxxxx
TWILIO_AUTH_TOKEN=xxxxxxxxxxxxxxxx
TWILIO_PHONE_NUMBER=+1234567890
```

---

## 🚀 Flux utilisateur

### 1. Inscription
```
┌─────────────┐    ┌─────────────┐    ┌─────────────────┐
│   Signup    │ →  │    API      │ →  │  Création user  │
│   Screen    │    │  /register  │    │  (status: pending)
└─────────────┘    └─────────────┘    └─────────────────┘
                                              │
                                              ↓
                                       ┌─────────────┐
                                       │   Redirect  │
                                       │   /verify   │
                                       └─────────────┘
```

### 2. Choix de la méthode
```
┌─────────────────┐
│  Method Screen  │
│                 │
│ 📧 Email        │
│ 📱 SMS          │
└────────┬────────┘
         │
         ↓
┌─────────────────┐
│  OTP Screen     │
│  [ ][ ][ ][ ]   │
│  [ ][ ]         │
│  Vérifier       │
└─────────────────┘
```

### 3. Vérification réussie
```
Code correct → Compte vérifié → Email de confirmation → Dashboard
```

---

## 🛡️ Sécurité

- 🔒 **Codes à usage unique** - chaque code est unique et non réutilisable
- ⏱️ **Expiration automatique** - 10 minutes maximum
- 🚫 **Limite de tentatives** - 3 essais maximum par session
- 🎭 **Masquage des contacts** - email/téléphone masqués dans l'UI
- 📝 **Logs de sécurité** - toutes les actions sont tracées
- 🔐 **Rate limiting** - protection contre les attaques par force brute

---

## 📱 Interfaces utilisateur

### Écran de sélection de méthode
![Method Selection](https://via.placeholder.com/300x600/4CAF50/FFFFFF?text=Méthode+de+vérification)

### Écran de saisie OTP
![OTP Screen](https://via.placeholder.com/300x600/2E7D32/FFFFFF?text=Code+de+vérification)

---

## 🧪 Test en mode développement

En mode `development`, les codes OTP sont visibles dans les logs et les emails/SMS ne sont pas réellement envoyés (simulation).

```
[DEV] Email simulé à user@test.com: Votre code est 123456
```

---

## 📝 Routes Flutter

| Route | Description |
|-------|-------------|
| `/verify` | Choix entre email et SMS |
| `/verify-email` | Vérification par email direct |
| `/verify-sms` | Vérification par SMS direct |

---

## 🔧 Installation des dépendances

```bash
cd backend
npm install nodemailer twilio africastalking vonage
```

---

## 🎯 Prochaines étapes

1. ✅ Configurer les variables d'environnement
2. ✅ Installer les dépendances
3. ✅ Tester l'envoi d'emails en mode développement
4. ✅ Tester l'envoi de SMS avec un provider
5. ✅ Intégrer le flux dans l'écran d'inscription
6. ✅ Tests utilisateur complets

---

## 📞 Support

Pour toute question ou problème :
- 📧 Email : support@fintrace.green
- 📱 Téléphone : +225 XX XX XX XX

---

**✅ Système de vérification OTP - Implémenté et prêt à l'emploi !**
