#!/usr/bin/env node
/**
 * Script pour préparer les variables d'environnement Render
 * Extrait les informations de serviceAccountKey.json
 */

const fs = require('fs');
const path = require('path');

const keyFilePath = path.join(__dirname, '..', 'backend', 'serviceAccountKey.json');

if (!fs.existsSync(keyFilePath)) {
  console.error('❌ Fichier serviceAccountKey.json non trouvé dans backend/');
  console.error('   Téléchargez-le depuis Firebase Console > Paramètres > Comptes de service');
  process.exit(1);
}

try {
  const serviceAccount = JSON.parse(fs.readFileSync(keyFilePath, 'utf8'));
  
  console.log('\n✅ Variables d\'environnement pour Render:\n');
  console.log('='.repeat(60));
  console.log('\n# Firebase Configuration');
  console.log(`FIREBASE_PROJECT_ID=${serviceAccount.project_id}`);
  console.log(`FIREBASE_CLIENT_EMAIL=${serviceAccount.client_email}`);
  console.log(`FIREBASE_PRIVATE_KEY="${serviceAccount.private_key.replace(/\n/g, '\\n')}"`);
  console.log('\n# JWT Secret (générez un secret fort avec: openssl rand -base64 32)');
  console.log('JWT_SECRET=votre_secret_jwt_tres_securise_ici');
  console.log('\n# Admin Credentials');
  console.log('ADMIN_EMAIL=admin@fintrace.ci');
  console.log('ADMIN_PASSWORD=votre_mot_de_passe_admin_securise');
  console.log('\n# API Configuration');
  console.log('NODE_ENV=production');
  console.log('PORT=10000');
  console.log('\n' + '='.repeat(60));
  console.log('\n📋 Instructions:');
  console.log('1. Copiez ces variables dans Render Dashboard > Environment Variables');
  console.log('2. Pour FIREBASE_PRIVATE_KEY, assurez-vous de garder les \\n');
  console.log('3. Générez un JWT_SECRET sécurisé');
  console.log('4. Changez le mot de passe admin par défaut\n');
  
} catch (error) {
  console.error('❌ Erreur lors de la lecture du fichier:', error.message);
  process.exit(1);
}
