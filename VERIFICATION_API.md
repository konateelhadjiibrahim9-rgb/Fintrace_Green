# API de Vérification Complète - FinTrace Green

## 🔐 Vue d'ensemble

Le système de vérification complète garantit la fiabilité et sécurité des utilisateurs via :
- ✅ Validation de l'email (OTP par email)
- ✅ Validation du téléphone (OTP par SMS)
- ✅ Upload et validation de l'image de profil

---

## 📡 Endpoints API

### 1. Récupérer le statut de vérification

```http
GET /api/verification/{userId}/complete-status
```

**Réponse :**
```json
{
  "success": true,
  "data": {
    "userId": "abc123",
    "verificationStatus": "pending",
    "fullyVerified": false,
    "checks": {
      "email": { "verified": false, "email": "user@example.com" },
      "phone": { "verified": false, "phoneNumber": "+22507070707" },
      "profilePicture": { "hasImage": false },
      "identity": { "fullName": "John Doe", "hasValidName": true }
    },
    "pendingSteps": ["email", "phone", "profile_picture"],
    "canAccessApp": false
  }
}
```

---

### 2. Envoyer OTP Email

```http
POST /api/verification/{userId}/send-complete-otp
Content-Type: application/json

{
  "method": "email",
  "contact": "user@example.com",
  "fullName": "John Doe"
}
```

**Réponse :**
```json
{
  "success": true,
  "message": "Code de vérification envoyé par email",
  "data": {
    "sessionId": "session_abc123",
    "expiresAt": "2024-04-30T17:30:00Z",
    "nextStep": "verify_email"
  }
}
```

---

### 3. Envoyer OTP SMS

```http
POST /api/verification/{userId}/send-complete-otp
Content-Type: application/json

{
  "method": "sms",
  "contact": "+22507070707",
  "fullName": "John Doe"
}
```

**Note** : Le code OTP s'affiche dans les logs Render si SMS non configuré.

---

### 4. Vérifier les codes (Email + Téléphone)

```http
POST /api/verification/{userId}/verify-complete
Content-Type: application/json

{
  "emailCode": "123456",
  "emailSessionId": "session_email_123",
  "phoneCode": "654321",
  "phoneSessionId": "session_sms_456"
}
```

**Réponse :**
```json
{
  "success": true,
  "data": {
    "userId": "abc123",
    "results": {
      "email": { "verified": true },
      "phone": { "verified": true }
    },
    "fullyVerified": true,
    "verificationStatus": "verified",
    "canAccessApp": true
  }
}
```

---

### 5. Upload Image de Profil

```http
POST /api/verification/{userId}/profile-picture
Content-Type: application/json

{
  "image": "data:image/jpeg;base64,/9j/4AAQSkZJRg..."
}
```

**Contraintes d'image :**
- Formats acceptés : JPEG, PNG, WebP
- Taille maximale : 5MB
- Dimensions minimales : 100x100px
- Dimensions maximales : 2048x2048px

**Réponse :**
```json
{
  "success": true,
  "message": "Image de profil uploadée avec succès",
  "data": {
    "imageUploaded": true,
    "imageMeta": {
      "mimeType": "image/jpeg",
      "fileSize": 24576,
      "dimensions": { "width": 400, "height": 400 }
    },
    "recommendations": [
      "Utilisez une photo carrée pour un meilleur rendu",
      "Le visage devrait être centré et bien visible"
    ],
    "verificationStatus": "verified"
  }
}
```

---

### 6. Ignorer une étape optionnelle

```http
POST /api/verification/{userId}/skip/profile_picture
Content-Type: application/json

{
  "reason": "User prefers to skip for now"
}
```

**Note** : Seule l'étape `profile_picture` peut être ignorée. Email et téléphone sont obligatoires.

---

## 🔒 Middleware de Protection

### Protection des routes sensibles

```javascript
const { requireVerified, requireFullyVerified } = require('./middleware/verification.middleware');

// Routes protégées (minimum: email + téléphone vérifiés)
app.use('/api/transactions', requireVerified, transactionsRoutes);

// Routes très sensibles (tout vérifié + photo)
app.use('/api/high-value-transactions', requireFullyVerified, highValueRoutes);
```

---

## 🔄 Flux de Vérification

### Scénario 1 : Inscription nouvelle

1. **Signup** → Utilisateur créé (`verificationStatus: "pending"`)
2. **Status check** → `GET /complete-status` (voir les étapes manquantes)
3. **Envoi OTP Email** → `POST /send-complete-otp` (method: "email")
4. **Envoi OTP SMS** → `POST /send-complete-otp` (method: "sms")
5. **Vérification** → `POST /verify-complete` avec les codes
6. **Upload photo** → `POST /profile-picture` (optionnel pour l'accès, obligatoire pour complète)
7. **Dashboard** → Accès accordé !

### Scénario 2 : Renvoi OTP

Si l'utilisateur n'a pas reçu le code, refaire l'étape 3 ou 4.

---

## 📋 Codes d'erreur

| Code | Description | Solution |
|------|-------------|----------|
| `VERIFICATION_REQUIRED` | Email ou téléphone non vérifié | Suivre les étapes proposées |
| `FULL_VERIFICATION_REQUIRED` | Photo de profil manquante | Uploader une photo |
| `INVALID_IMAGE` | Format/taille image incorrecte | Respecter les contraintes |
| `INVALID_PHONE` | Numéro de téléphone invalide | Vérifier le format international |
| `SESSION_EXPIRED` | Code OTP expiré | Demander un nouveau code |

---

## 🧪 Test avec cURL

### Vérifier le statut
```bash
curl https://fintrace-backend-k8ir.onrender.com/api/verification/USER_ID/complete-status
```

### Envoyer OTP Email
```bash
curl -X POST https://fintrace-backend-k8ir.onrender.com/api/verification/USER_ID/send-complete-otp \
  -H "Content-Type: application/json" \
  -d '{"method":"email","contact":"test@example.com","fullName":"Test"}'
```

### Vérifier les codes
```bash
curl -X POST https://fintrace-backend-k8ir.onrender.com/api/verification/USER_ID/verify-complete \
  -H "Content-Type: application/json" \
  -d '{"emailCode":"123456","emailSessionId":"SESSION_ID","phoneCode":"654321","phoneSessionId":"SESSION_ID"}'
```

---

## 📱 Intégration Flutter

### Exemple de flow dans l'app

```dart
// 1. Après signup, vérifier le statut
final status = await http.get(
  Uri.parse('$API/verification/$userId/complete-status')
);

// 2. Si email non vérifié, envoyer OTP
if (!status.data['checks']['email']['verified']) {
  await http.post(
    Uri.parse('$API/verification/$userId/send-complete-otp'),
    body: jsonEncode({'method': 'email', 'contact': email})
  );
}

// 3. Demander le code à l'utilisateur et vérifier
final verify = await http.post(
  Uri.parse('$API/verification/$userId/verify-complete'),
  body: jsonEncode({
    'emailCode': userInputCode,
    'emailSessionId': sessionId
  })
);

// 4. Upload photo de profil
final upload = await http.post(
  Uri.parse('$API/verification/$userId/profile-picture'),
  body: jsonEncode({'image': base64Image})
);

// 5. Redirection vers dashboard si fullyVerified
```

---

## 🔧 Configuration Backend

Les variables d'environnement pour le SMS (Twilio) :
```bash
TWILIO_ACCOUNT_SID=ACxxxxxxxxxxxxxxxxxxxxxxxxxxxxx
TWILIO_AUTH_TOKEN=xxxxxxxxxxxxxxxxxxxxxxxxxxxxx
TWILIO_PHONE_NUMBER=+1234567890
```

Sans ces variables, le système fonctionne en **mode mock** - l'OTP apparaît dans les logs.

---

## 📚 Documentation complémentaire

- `SMS_SETUP.md` - Configuration Twilio/Africa's Talking
- `backend/src/controllers/complete-verification.controller.js` - Code source
- `backend/src/middleware/verification.middleware.js` - Protection routes
