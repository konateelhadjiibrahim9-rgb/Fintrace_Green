/**
 * Script pour ajouter le hash du mot de passe au document Firestore du Super Admin
 */

const admin = require('firebase-admin');
const bcrypt = require('bcryptjs');
const fs = require('fs');
const path = require('path');

// Charger les credentials Firebase
const keyFilePath = path.join(__dirname, '..', 'serviceAccountKey.json');
const serviceAccount = JSON.parse(fs.readFileSync(keyFilePath, 'utf8'));

admin.initializeApp({
  credential: admin.credential.cert(serviceAccount),
  projectId: serviceAccount.projectId,
});

const db = admin.firestore();

const SUPER_ADMIN_EMAIL = 'fintracegreen@gmail.com';
const SUPER_ADMIN_PASSWORD = 'FinTrace@SuperAdmin2026!';

async function addPasswordHash() {
  try {
    console.log('🔐 Ajout du hash du mot de passe pour le Super Admin...');
    console.log('📧 Email:', SUPER_ADMIN_EMAIL);
    console.log('');

    // Chercher l'utilisateur dans Firestore
    const userQuery = await db.collection('users')
      .where('email', '==', SUPER_ADMIN_EMAIL)
      .limit(1)
      .get();

    if (userQuery.empty) {
      console.error('❌ Utilisateur non trouvé dans Firestore');
      process.exit(1);
    }

    const userDoc = userQuery.docs[0];
    const userData = userDoc.data();
    console.log('✅ Utilisateur trouvé:', userDoc.id);
    console.log('📋 Données actuelles:', JSON.stringify(userData, null, 2));
    console.log('');

    // Générer le hash du mot de passe
    const saltRounds = 10;
    const passwordHash = await bcrypt.hash(SUPER_ADMIN_PASSWORD, saltRounds);
    console.log('🔑 Hash généré:', passwordHash.substring(0, 30) + '...');
    console.log('');

    // Mettre à jour le document
    await userDoc.ref.update({
      passwordHash: passwordHash,
      updatedAt: new Date().toISOString(),
    });

    console.log('✅ Mot de passe hashé ajouté avec succès !');
    console.log('');
    console.log('📋 Le Super Admin peut maintenant se connecter avec:');
    console.log('   Email:', SUPER_ADMIN_EMAIL);
    console.log('   Mot de passe:', SUPER_ADMIN_PASSWORD);
    console.log('');
    console.log('🔗 URL du panel admin : https://fintrace-admin.onrender.com');
  } catch (error) {
    console.error('❌ Erreur:', error.message);
    console.error(error.stack);
    process.exit(1);
  } finally {
    await admin.app().delete();
  }
}

addPasswordHash();
