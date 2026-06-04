const axios = require('axios');

const BASE_URL = 'https://fintrace-backend-k8ir.onrender.com';

// Test user data
const testUser = {
  email: 'test.verification@fintrace.green',
  uid: 'test-verification-user-123',
  phoneNumber: '+22507070707',
  fullName: 'Test Verification User'
};

async function testVerificationAPI() {
  console.log('🧪 Test du système de vérification complète...\n');

  try {
    // Test 0: Créer un utilisateur de test dans Firestore
    console.log('👤 Test 0: Création utilisateur de test');
    try {
      const response = await axios.post(`${BASE_URL}/api/users`, {
        uid: testUser.uid,
        email: testUser.email,
        phoneNumber: testUser.phoneNumber,
        fullName: testUser.fullName,
        isActive: true,
        role: 'user',
        verificationStatus: 'pending',
        createdAt: new Date().toISOString()
      });
      console.log('✅ Utilisateur de test créé:', response.data);
    } catch (error) {
      if (error.response?.status === 409) {
        console.log('ℹ️ Utilisateur existe déjà');
      } else {
        console.log('❌ Erreur création utilisateur:', error.response?.data || error.message);
      }
    }

    // Test 1: Vérifier le statut initial
    console.log('\n📊 Test 1: Vérification statut initial');
    try {
      const response = await axios.get(`${BASE_URL}/api/verification/${testUser.uid}/complete-status`);
      console.log('✅ Statut initial:', response.data);
    } catch (error) {
      if (error.response?.status === 404) {
        console.log('ℹ️ Utilisateur non trouvé (normal pour le test)');
      } else {
        console.log('❌ Erreur statut:', error.response?.data || error.message);
      }
    }

    // Test 2: Envoyer OTP complet (email + téléphone)
    console.log('\n📧📱 Test 2: Envoi OTP complet (email + téléphone)');
    try {
      const response = await axios.post(`${BASE_URL}/api/verification/${testUser.uid}/send-complete-otp`, {
        email: testUser.email,
        phoneNumber: testUser.phoneNumber
      });
      console.log('✅ OTP complet envoyé:', response.data);
      if (response.data.emailOtp) {
        console.log('🔢 Code OTP Email (mode mock):', response.data.emailOtp);
      }
      if (response.data.smsOtp) {
        console.log('🔢 Code OTP SMS (mode mock):', response.data.smsOtp);
      }
    } catch (error) {
      console.log('❌ Erreur OTP complet:', error.response?.data || error.message);
    }

    // Test 3: Upload image de profil (test avec base64)
    console.log('\n� Test 3: Upload image de profil');
    try {
      // Image de test 1x1 pixel en base64
      const testImage = 'data:image/png;base64,iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNkYPhfDwAChwGA60e6kgAAAABJRU5ErkJggg==';
      
      const response = await axios.post(`${BASE_URL}/api/verification/${testUser.uid}/profile-picture`, {
        image: testImage,
        filename: 'test-profile.png'
      });
      console.log('✅ Image uploadée:', response.data);
    } catch (error) {
      console.log('❌ Erreur upload image:', error.response?.data || error.message);
    }

    // Test 4: Vérification complète (email + téléphone)
    console.log('\n📧� Test 4: Vérification complète (email + téléphone)');
    try {
      const response = await axios.post(`${BASE_URL}/api/verification/${testUser.uid}/verify-complete`, {
        emailCode: '123456', // Code de test
        smsCode: '123456'    // Code de test
      });
      console.log('✅ Vérification complète réussie:', response.data);
    } catch (error) {
      console.log('❌ Erreur vérification complète:', error.response?.data || error.message);
    }

    // Test 7: Vérifier le statut final
    console.log('\n📊 Test 7: Vérification statut final');
    try {
      const response = await axios.get(`${BASE_URL}/api/verification/${testUser.uid}/complete-status`);
      console.log('✅ Statut final:', response.data);
    } catch (error) {
      console.log('❌ Erreur statut final:', error.response?.data || error.message);
    }

    // Test 5: Sauter étape optionnelle
    console.log('\n⏭️ Test 5: Sauter étape optionnelle');
    try {
      const response = await axios.post(`${BASE_URL}/api/verification/${testUser.uid}/skip/profile_picture`);
      console.log('✅ Étape sautée:', response.data);
    } catch (error) {
      console.log('❌ Erreur saut étape:', error.response?.data || error.message);
    }

  } catch (error) {
    console.log('❌ Erreur générale:', error.message);
  }

  console.log('\n🎯 Tests terminés!');
}

// Exécuter les tests
testVerificationAPI();
