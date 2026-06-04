# Configuration SMS - FinTrace Green

## 🔧 Problème actuel résolu

Le service SMS est maintenant en **mode mock** - l'OTP s'affiche dans les logs Render au lieu d'être envoyé par SMS. Cela permet de tester l'application sans configurer Twilio.

### Comment tester l'inscription maintenant :

1. **Inscrivez-vous** dans l'app Flutter
2. **Allez sur Render.com** → Dashboard → `fintrace-backend` → Logs 
3. **Cherchez** la ligne `[SMS MOCK] OTP pour +225...: 123456`
4. **Entrez ce code** dans l'app pour vérifier votre compte

---

## 📱 Pour activer les vrais SMS (Twilio)

### 1. Créer un compte Twilio
- Allez sur https://www.twilio.com/try-twilio
- Vérifiez votre numéro de téléphone
- Obtenez un numéro de téléphone virtuel (numéro de test gratuit)

### 2. Récupérer les identifiants
Dans le dashboard Twilio :
- **Account SID** : Commence par `AC...`
- **Auth Token** : Cliquez sur "Show" pour l'afficher
- **Numéro de téléphone** : Format +1234567890

### 3. Configurer sur Render
1. Dashboard Render → Service `fintrace-backend`
2. Environment → Add Environment Variable
3. Ajoutez ces variables :

```
TWILIO_ACCOUNT_SID=ACxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx
TWILIO_AUTH_TOKEN=your_auth_token_here
TWILIO_PHONE_NUMBER=+1234567890
SMS_PROVIDER=twilio
```

4. **Redéployez** le service

---

## 🌍 Alternative : Africa's Talking (pour l'Afrique)

Pour l'Afrique de l'Ouest (Côte d'Ivoire, Sénégal, etc.), Africa's Talking est plus adapté :

### 1. Créer un compte
- https://account.africastalking.com/
- Vérifiez votre compte
- Obtenez une API Key

### 2. Variables d'environnement Render
```
SMS_PROVIDER=africastalking
AT_API_KEY=your_api_key
AT_USERNAME=your_username
AT_SENDER_ID=FinTrace
```

---

## ✅ Vérification du fonctionnement

Dans les logs Render, vous devriez voir :

### Mode Mock (actuel)
```
[SMS MOCK] OTP pour +22507070707: 123456
[SMS MOCK] Message: Votre code FinTrace Green est: 123456
[SMS MOCK] Mode: Aucun provider SMS configuré
```

### Mode Twilio (quand configuré)
```
Service SMS initialisé: twilio
SMS OTP envoyé à +225**07***
```

---

## 🧪 Test rapide avec cURL

```bash
curl -X POST https://fintrace-backend-k8ir.onrender.com/api/verification/send-otp \
  -H "Content-Type: application/json" \
  -d '{
    "userId": "test-user-id",
    "phoneNumber": "+22507070707",
    "method": "sms"
  }'
```

---

**Note** : En mode mock, l'OTP est visible dans les logs Render. C'est parfait pour le développement mais n'oubliez pas de configurer Twilio pour la production !
