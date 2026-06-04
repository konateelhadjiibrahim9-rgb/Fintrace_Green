/**
 * Script de création du compte Super Administrateur sur le backend de production
 */

const axios = require('axios');

const API_URL = 'https://fintrace-backend-k8ir.onrender.com/api/auth/register';

const SUPER_ADMIN = {
  email: 'fintracegreen@gmail.com',
  password: 'FinTrace@SuperAdmin2026!',
  fullName: 'Super Administrateur',
  phoneNumber: '+2250160399390',
  role: 'superadmin'
};

async function createSuperAdmin() {
  try {
    console.log('🔐 Création du compte Super Administrateur sur production...');
    console.log('📧 Email:', SUPER_ADMIN.email);
    console.log('👤 Nom:', SUPER_ADMIN.fullName);
    console.log('📱 Téléphone:', SUPER_ADMIN.phoneNumber);
    console.log('🌐 API URL:', API_URL);
    console.log('');

    const response = await axios.post(API_URL, SUPER_ADMIN, {
      headers: {
        'Content-Type': 'application/json',
      },
      timeout: 30000,
    });

    if (response.data.success) {
      console.log('✅ Compte Super Administrateur créé avec succès !');
      console.log('');
      console.log('📋 Identifiants de connexion :');
      console.log('   Email :', SUPER_ADMIN.email);
      console.log('   Mot de passe :', SUPER_ADMIN.password);
      console.log('   Rôle : Super Administrateur');
      console.log('');
      console.log('🔗 URL du panel admin : https://fintrace-admin.onrender.com');
    } else {
      console.error('❌ Erreur lors de la création du compte');
      console.error(response.data);
    }
  } catch (error) {
    if (error.response) {
      console.error('❌ Erreur API:', error.response.status);
      console.error(error.response.data);
    } else if (error.request) {
      console.error('❌ Erreur de connexion au serveur');
      console.error('   Assurez-vous que le backend est accessible');
    } else {
      console.error('❌ Erreur:', error.message);
    }
    process.exit(1);
  }
}

createSuperAdmin();
