// Test API avec authentification Firebase valide
const https = require('https');

// Configuration
const BASE_URL = 'https://fintrace-backend-k8ir.onrender.com/api';
const FIREBASE_API_KEY = 'AIzaSyDemoKey'; // À remplacer avec la vraie clé API
const TEST_EMAIL = 'test@fintrace.com';
const TEST_PASSWORD = 'Test123456';

// Fonction pour faire des requêtes HTTP
function makeRequest(url, options = {}) {
  return new Promise((resolve, reject) => {
    const req = https.request(url, options, (res) => {
      let data = '';
      res.on('data', (chunk) => data += chunk);
      res.on('end', () => {
        try {
          const jsonData = JSON.parse(data);
          resolve({ status: res.statusCode, data: jsonData });
        } catch (e) {
          resolve({ status: res.statusCode, data: data });
        }
      });
    });
    
    req.on('error', reject);
    if (options.body) {
      req.write(options.body);
    }
    req.end();
  });
}

// Fonction pour obtenir un token Firebase
async function getFirebaseToken() {
  console.log('🔐 Obtention du token Firebase...');
  
  try {
    // Utiliser l'API REST de Firebase pour l'authentification
    const authUrl = `https://identitytoolkit.googleapis.com/v1/accounts:signInWithPassword?key=${FIREBASE_API_KEY}`;
    
    const options = {
      method: 'POST',
      headers: {
        'Content-Type': 'application/json',
      },
      body: JSON.stringify({
        email: TEST_EMAIL,
        password: TEST_PASSWORD,
        returnSecureToken: true,
      }),
    };
    
    const response = await makeRequest(authUrl, options);
    
    if (response.status === 200 && response.data.idToken) {
      console.log('✅ Token Firebase obtenu avec succès');
      return response.data.idToken;
    } else {
      console.log('❌ Erreur authentification Firebase:', response.data);
      return null;
    }
  } catch (error) {
    console.log('❌ Erreur connexion Firebase:', error.message);
    return null;
  }
}

// Fonction pour tester les API avec authentification
async function testAuthenticatedAPI(token) {
  console.log('\n🧪 Tests API avec authentification...');
  
  const headers = {
    'Authorization': `Bearer ${token}`,
    'Content-Type': 'application/json',
  };
  
  // Test 1: Créer/utiliser un utilisateur de test
  console.log('\n👤 Test 1: Vérification utilisateur authentifié');
  try {
    const userResponse = await makeRequest(`${BASE_URL}/verification/status`, { headers });
    console.log('Statut:', userResponse.status, userResponse.data);
  } catch (error) {
    console.log('❌ Erreur:', error.message);
  }
  
  // Test 2: Envoi OTP email
  console.log('\n📧 Test 2: Envoi OTP email');
  try {
    const otpData = {
      method: 'email',
      contact: 'test@example.com',
    };
    
    const otpResponse = await makeRequest(`${BASE_URL}/verification/send-otp`, {
      method: 'POST',
      headers,
      body: JSON.stringify(otpData),
    });
    
    console.log('OTP Email:', otpResponse.status, otpResponse.data);
  } catch (error) {
    console.log('❌ Erreur OTP email:', error.message);
  }
  
  // Test 3: Envoi OTP téléphone
  console.log('\n📱 Test 3: Envoi OTP téléphone');
  try {
    const otpPhoneData = {
      method: 'phone',
      contact: '+2250789654123',
    };
    
    const otpPhoneResponse = await makeRequest(`${BASE_URL}/verification/send-otp`, {
      method: 'POST',
      headers,
      body: JSON.stringify(otpPhoneData),
    });
    
    console.log('OTP Téléphone:', otpPhoneResponse.status, otpPhoneResponse.data);
  } catch (error) {
    console.log('❌ Erreur OTP téléphone:', error.message);
  }
  
  // Test 4: Upload image de profil (base64)
  console.log('\n📸 Test 4: Upload image de profil');
  try {
    // Image de test en base64 (1x1 pixel PNG)
    const testImageBase64 = 'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNkYPhfDwAChwGA60e6kgAAAABJRU5ErkJggg==';
    
    const imageData = {
      image: testImageBase64,
      filename: 'test.png',
    };
    
    const imageResponse = await makeRequest(`${BASE_URL}/verification/upload-profile-image`, {
      method: 'POST',
      headers,
      body: JSON.stringify(imageData),
    });
    
    console.log('Upload Image:', imageResponse.status, imageResponse.data);
  } catch (error) {
    console.log('❌ Erreur upload image:', error.message);
  }
  
  // Test 5: Vérification complète
  console.log('\n✅ Test 5: Vérification complète');
  try {
    const verifyData = {
      emailVerified: true,
      phoneVerified: true,
      profileImageUploaded: true,
    };
    
    const verifyResponse = await makeRequest(`${BASE_URL}/verification/complete`, {
      method: 'POST',
      headers,
      body: JSON.stringify(verifyData),
    });
    
    console.log('Vérification complète:', verifyResponse.status, verifyResponse.data);
  } catch (error) {
    console.log('❌ Erreur vérification complète:', error.message);
  }
  
  // Test 6: Statut final
  console.log('\n📊 Test 6: Statut final de vérification');
  try {
    const finalStatusResponse = await makeRequest(`${BASE_URL}/verification/status`, { headers });
    console.log('Statut final:', finalStatusResponse.status, finalStatusResponse.data);
  } catch (error) {
    console.log('❌ Erreur statut final:', error.message);
  }
}

// Test principal
async function main() {
  console.log('🚀 Test API FinTrace avec authentification Firebase');
  console.log('==================================================\n');
  
  // Obtenir le token Firebase
  const token = await getFirebaseToken();
  
  if (!token) {
    console.log('\n❌ Impossible d\'obtenir le token Firebase');
    console.log('💡 Solutions possibles:');
    console.log('   1. Vérifier que l\'utilisateur test existe dans Firebase');
    console.log('   2. Mettre à jour FIREBASE_API_KEY avec la vraie clé');
    console.log('   3. Créer un utilisateur de test dans Firebase Console');
    return;
  }
  
  // Tester les API avec le token
  await testAuthenticatedAPI(token);
  
  console.log('\n🎯 Tests terminés!');
  console.log('📊 Pour des résultats complets, assurez-vous que:');
  console.log('   - L\'utilisateur test existe dans Firebase Auth');
  console.log('   - La clé API Firebase est correcte');
  console.log('   - Le backend est en ligne et accessible');
}

// Exécuter le test
main().catch(console.error);
