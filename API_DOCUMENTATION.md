# 📚 API Documentation - FinTrace Green
**Version**: 1.0.0  
**Base URL**: `https://fintrace-backend-k8ir.onrender.com/api`  
**Last Updated**: 2024-05-04

---

## 🔐 Authentication

### Firebase Auth Integration
Toutes les requêtes API nécessitent un token Firebase JWT dans l'en-tête Authorization:

```http
Authorization: Bearer <firebase_token>
Content-Type: application/json
```

### Obtenir un Token Firebase
```javascript
// POST https://identitytoolkit.googleapis.com/v1/accounts:signInWithPassword?key=<API_KEY>
{
  "email": "user@example.com",
  "password": "password123",
  "returnSecureToken": true
}
```

---

## 🧪 API Endpoints

### 1. Vérification Utilisateur

#### GET `/verification/status`
Vérifie le statut de vérification de l'utilisateur authentifié.

**Response:**
```json
{
  "success": true,
  "data": {
    "userId": "firebase_uid",
    "emailVerified": false,
    "phoneVerified": false,
    "profileImageUploaded": false,
    "verificationComplete": false,
    "lastUpdated": "2024-05-04T12:00:00Z"
  }
}
```

**Error Response:**
```json
{
  "success": false,
  "error": {
    "code": "USER_NOT_FOUND",
    "message": "Utilisateur introuvable"
  }
}
```

---

### 2. Envoi OTP

#### POST `/verification/send-otp`
Envoie un code OTP par email ou téléphone.

**Request Body:**
```json
{
  "method": "email|phone",
  "contact": "user@example.com|+2250789654123"
}
```

**Response:**
```json
{
  "success": true,
  "data": {
    "sessionId": "session_123456",
    "method": "email",
    "maskedContact": "u***@example.com",
    "expiresAt": "2024-05-04T12:05:00Z",
    "remainingAttempts": 3
  }
}
```

**Error Response:**
```json
{
  "success": false,
  "error": {
    "code": "MISSING_PARAMS",
    "message": "Paramètres manquants: userId, method, contact"
  }
}
```

---

### 3. Validation OTP

#### POST `/verification/verify-otp`
Valide un code OTP reçu.

**Request Body:**
```json
{
  "sessionId": "session_123456",
  "code": "123456",
  "method": "email|phone"
}
```

**Response:**
```json
{
  "success": true,
  "data": {
    "verified": true,
    "method": "email",
    "verifiedAt": "2024-05-04T12:00:00Z"
  }
}
```

---

### 4. Upload Image Profil

#### POST `/verification/upload-profile-image`
Upload une image de profil pour l'utilisateur.

**Request Body:**
```json
{
  "image": "base64_encoded_image_data",
  "filename": "profile.png"
}
```

**Response:**
```json
{
  "success": true,
  "data": {
    "imageUrl": "https://storage.googleapis.com/fintrace-images/profile_123456.png",
    "uploadedAt": "2024-05-04T12:00:00Z",
    "fileSize": 1024000
  }
}
```

**Constraints:**
- Format: PNG, JPG, JPEG
- Taille max: 5MB
- Dimensions recommandées: 400x400px

---

### 5. Vérification Complète

#### POST `/verification/complete`
Marque la vérification complète de l'utilisateur.

**Request Body:**
```json
{
  "emailVerified": true,
  "phoneVerified": true,
  "profileImageUploaded": true
}
```

**Response:**
```json
{
  "success": true,
  "data": {
    "verificationComplete": true,
    "completedAt": "2024-05-04T12:00:00Z",
    "userStatus": "verified"
  }
}
```

---

### 6. Sauter Étape (Optionnel)

#### POST `/verification/skip-step`
Permet de sauter une étape de vérification optionnelle.

**Request Body:**
```json
{
  "step": "phone_verification|profile_image"
}
```

**Response:**
```json
{
  "success": true,
  "data": {
    "skippedStep": "phone_verification",
    "remainingSteps": ["profile_image"]
  }
}
```

---

## 📱 Mobile Money API

### 1. Créer Compte Mobile Money

#### POST `/mobile-money/accounts`
Crée un nouveau compte Mobile Money pour l'utilisateur.

**Request Body:**
```json
{
  "provider": "orange_money|mtn_mobile_money|moov_money|wave",
  "accountName": "Orange Money Principal",
  "accountNumber": "+2250789654123",
  "initialBalance": 50000,
  "currency": "XOF"
}
```

**Response:**
```json
{
  "success": true,
  "data": {
    "accountId": "mm_acc_123456",
    "provider": "orange_money",
    "accountName": "Orange Money Principal",
    "accountNumber": "+2250789654123",
    "currentBalance": 50000,
    "currency": "XOF",
    "createdAt": "2024-05-04T12:00:00Z",
    "color": "#FF7900",
    "icon": "🟠"
  }
}
```

---

### 2. Lister Comptes Mobile Money

#### GET `/mobile-money/accounts`
Récupère tous les comptes Mobile Money de l'utilisateur.

**Response:**
```json
{
  "success": true,
  "data": [
    {
      "accountId": "mm_acc_123456",
      "provider": "orange_money",
      "accountName": "Orange Money Principal",
      "accountNumber": "+2250789654123",
      "currentBalance": 50000,
      "currency": "XOF",
      "createdAt": "2024-05-04T12:00:00Z",
      "color": "#FF7900",
      "icon": "🟠"
    }
  ]
}
```

---

### 3. Créer Transaction Mobile Money

#### POST `/mobile-money/transactions`
Crée une nouvelle transaction Mobile Money.

**Request Body:**
```json
{
  "accountId": "mm_acc_123456",
  "type": "deposit|withdrawal|transfer",
  "amount": 10000,
  "description": "Transfert vers Moov",
  "recipientAccount": "mm_acc_789012",
  "category": "transfer"
}
```

**Response:**
```json
{
  "success": true,
  "data": {
    "transactionId": "tx_123456",
    "accountId": "mm_acc_123456",
    "type": "transfer",
    "amount": 10000,
    "description": "Transfert vers Moov",
    "balanceBefore": 50000,
    "balanceAfter": 40000,
    "createdAt": "2024-05-04T12:00:00Z",
    "status": "completed"
  }
}
```

---

## 🏦 Banking API

### 1. Créer Compte Bancaire

#### POST `/banking/accounts`
Crée un nouveau compte bancaire.

**Request Body:**
```json
{
  "bankName": "Ecobank",
  "accountName": "Compte Courant",
  "accountNumber": "0147852012345678",
  "accountType": "current|savings",
  "initialBalance": 100000,
  "currency": "XOF"
}
```

---

### 2. Lister Comptes Bancaires

#### GET `/banking/accounts`
Récupère tous les comptes bancaires de l'utilisateur.

---

### 3. Créer Transaction Bancaire

#### POST `/banking/transactions`
Crée une nouvelle transaction bancaire.

**Request Body:**
```json
{
  "accountId": "bank_acc_123456",
  "type": "income|expense|transfer",
  "amount": 25000,
  "description": "Salaire Mai 2024",
  "category": "salary",
  "date": "2024-05-01"
}
```

---

## 📊 Analytics API

### 1. Statistiques Utilisateur

#### GET `/analytics/overview`
Récupère les statistiques générales de l'utilisateur.

**Response:**
```json
{
  "success": true,
  "data": {
    "totalBalance": 150000,
    "monthlyIncome": 250000,
    "monthlyExpenses": 180000,
    "accountCount": 5,
    "transactionCount": 127,
    "lastUpdated": "2024-05-04T12:00:00Z"
  }
}
```

---

### 2. Historique des Transactions

#### GET `/analytics/transactions`
Récupère l'historique des transactions avec pagination.

**Query Parameters:**
- `page`: Numéro de page (default: 1)
- `limit`: Nombre d'éléments par page (default: 50)
- `type`: Filtre par type (income|expense|transfer)
- `category`: Filtre par catégorie
- `startDate`: Date de début (YYYY-MM-DD)
- `endDate`: Date de fin (YYYY-MM-DD)

**Response:**
```json
{
  "success": true,
  "data": {
    "transactions": [
      {
        "transactionId": "tx_123456",
        "type": "expense",
        "amount": 5000,
        "description": "Restaurant",
        "category": "food",
        "date": "2024-05-04T12:00:00Z",
        "accountType": "mobile_money",
        "accountName": "Orange Money"
      }
    ],
    "pagination": {
      "currentPage": 1,
      "totalPages": 3,
      "totalItems": 127,
      "hasNext": true,
      "hasPrev": false
    }
  }
}
```

---

## 🔧 Error Codes

| Code | Description | Solution |
|------|-------------|----------|
| `AUTH_REQUIRED` | Token d'authentification requis | Fournir un token Firebase valide |
| `INVALID_TOKEN` | Token invalide ou expiré | Rafraîchir le token |
| `USER_NOT_FOUND` | Utilisateur introuvable | Créer un compte utilisateur |
| `MISSING_PARAMS` | Paramètres manquants | Vérifier la requête |
| `INVALID_PARAMS` | Paramètres invalides | Corriger les valeurs |
| `RATE_LIMIT` | Trop de requêtes | Attendre avant de réessayer |
| `SERVER_ERROR` | Erreur interne serveur | Réessayer plus tard |
| `NETWORK_ERROR` | Erreur réseau | Vérifier la connexion |

---

## 🧪 Testing

### Environment de Test
- **URL**: `https://fintrace-backend-k8ir.onrender.com/api`
- **Auth**: Firebase Auth avec compte de test
- **Rate Limit**: 100 requêtes/heure par IP

### Scripts de Test
```javascript
// test_api_with_auth.js - Script complet avec authentification
node test_api_with_auth.js

// test_verification_api.js - Test basique sans auth
node test_verification_api.js
```

### Postman Collection
Une collection Postman est disponible dans `/docs/postman/fintrace-api.json`

---

## 📱 SDK Examples

### Flutter/Dart
```dart
import 'package:http/http.dart' as http;
import 'package:firebase_auth/firebase_auth.dart';

class FinTraceAPI {
  static const String baseUrl = 'https://fintrace-backend-k8ir.onrender.com/api';
  
  static Future<Map<String, dynamic>> getVerificationStatus() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) throw Exception('User not authenticated');
    
    final token = await user.getIdToken();
    
    final response = await http.get(
      Uri.parse('$baseUrl/verification/status'),
      headers: {
        'Authorization': 'Bearer $token',
        'Content-Type': 'application/json',
      },
    );
    
    return json.decode(response.body);
  }
}
```

### JavaScript/Node.js
```javascript
const https = require('https');

class FinTraceAPI {
  constructor(baseUrl, token) {
    this.baseUrl = baseUrl;
    this.token = token;
  }
  
  async getVerificationStatus() {
    return this.makeRequest('/verification/status', 'GET');
  }
  
  async sendOTP(method, contact) {
    return this.makeRequest('/verification/send-otp', 'POST', {
      method,
      contact,
    });
  }
  
  async makeRequest(endpoint, method = 'GET', body = null) {
    const options = {
      hostname: 'fintrace-backend-k8ir.onrender.com',
      path: `/api${endpoint}`,
      method,
      headers: {
        'Authorization': `Bearer ${this.token}`,
        'Content-Type': 'application/json',
      },
    };
    
    if (body) {
      options.body = JSON.stringify(body);
    }
    
    return new Promise((resolve, reject) => {
      const req = https.request(options, (res) => {
        let data = '';
        res.on('data', chunk => data += chunk);
        res.on('end', () => resolve(JSON.parse(data)));
      });
      
      req.on('error', reject);
      req.end();
    });
  }
}
```

---

## 🔄 Webhooks

### Transaction Events
Les webhooks peuvent être configurés pour recevoir des notifications en temps réel.

**Endpoint POST**: `/webhooks/transactions`

**Payload:**
```json
{
  "event": "transaction.created",
  "data": {
    "transactionId": "tx_123456",
    "userId": "user_123456",
    "type": "expense",
    "amount": 5000,
    "timestamp": "2024-05-04T12:00:00Z"
  },
  "signature": "sha256=abc123..."
}
```

---

## 📞 Support

### Contact Technique
- **Email**: api-support@fintrace.green
- **Documentation**: https://docs.fintrace.green
- **Status Page**: https://status.fintrace.green

### SLA
- **Uptime**: 99.9%
- **Response Time**: <200ms (95th percentile)
- **Support**: 24/7 pour les plans Enterprise

---

## 🚀 Roadmap API

### v1.1 (Prochain trimestre)
- [ ] GraphQL endpoints
- [ ] Real-time subscriptions (WebSocket)
- [ ] Advanced analytics
- [ ] Bulk operations

### v1.2 (Q3 2024)
- [ ] Multi-currency support
- [ ] International transfers
- [ ] AI-powered insights
- [ ] Enhanced security

---

**📚 FINTRACE GREEN API DOCUMENTATION - V1.0.0**  

*Pour toute question ou support technique, contactez api-support@fintrace.green*
