/**
 * Script de test de connexion administrateur
 */

require('dotenv').config();
const { initializeFirebase, getDb, getAuth } = require('../config/firebase');
const logger = require('../utils/logger');
const bcrypt = require('bcryptjs');
const jwt = require('jsonwebtoken');

async function testAdminLogin() {
  logger.info('\n' + '='.repeat(60));
  logger.info('🧪 TEST DE CONNEXION ADMIN');
  logger.info('='.repeat(60));

  try {
    // 1. Initialiser Firebase
    initializeFirebase();
    const db = getDb();
    const auth = getAuth();

    const email = process.env.ADMIN_DEFAULT_EMAIL || 'admin@fintrace.ci';
    const password = process.env.ADMIN_DEFAULT_PASSWORD || 'FinTrace@SuperAdmin2026!';

    logger.info(`\n📧 Email: ${email}`);
    logger.info(`🔐 Mot de passe: ${'*'.repeat(password.length)}`);

    // 2. Vérifier dans Firestore
    logger.info('\n📡 1. Recherche dans Firestore (admins)...');
    const adminSnapshot = await db.collection('admins')
      .where('email', '==', email)
      .get();

    if (adminSnapshot.empty) {
      logger.error('   ❌ Admin non trouvé dans collection admins');
      
      // Vérifier dans users
      logger.info('\n📡 2. Recherche dans Firestore (users)...');
      const userSnapshot = await db.collection('users')
        .where('profile.email', '==', email)
        .get();

      if (userSnapshot.empty) {
        logger.error('   ❌ Admin non trouvé dans collection users');
        logger.error('\n⚠️ Solution: Exécuter "npm run seed:admin" pour créer le super admin');
        process.exit(1);
      } else {
        logger.info('   ℹ️ Admin trouvé dans users/ mais pas dans admins/');
      }
    }

    const adminDoc = adminSnapshot.docs[0];
    const adminData = adminDoc.data();

    logger.info('   ✅ Admin trouvé');
    logger.info(`   📄 ID: ${adminDoc.id}`);
    logger.info(`   🎯 Rôle: ${adminData.role || 'non défini'}`);
    logger.info(`   📊 Statut: ${adminData.status || 'non défini'}`);

    // 3. Vérifier le mot de passe
    logger.info('\n🔐 2. Vérification du mot de passe...');
    if (!adminData.passwordHash) {
      logger.error('   ❌ Aucun hash de mot de passe trouvé!');
      logger.error('   Le document admin est incomplet');
      process.exit(1);
    }

    const isValid = await bcrypt.compare(password, adminData.passwordHash);
    if (!isValid) {
      logger.error('   ❌ Mot de passe incorrect!');
      logger.error('   Vérifiez la variable ADMIN_DEFAULT_PASSWORD dans .env');
      process.exit(1);
    }
    logger.info('   ✅ Mot de passe valide');

    // 4. Générer un token JWT
    logger.info('\n🎫 3. Génération du token JWT...');
    const jwtSecret = process.env.JWT_SECRET || 'fintrace-dev-secret-key-change-in-production-2026';
    const token = jwt.sign(
      { 
        uid: adminDoc.id, 
        email: adminData.email, 
        role: adminData.role,
        permissions: adminData.permissions || []
      },
      jwtSecret,
      { expiresIn: '24h' }
    );

    logger.info('   ✅ Token généré');
    logger.info(`   📝 Token: ${token.substring(0, 50)}...`);

    // 5. Afficher le curl pour tester
    logger.info('\n' + '='.repeat(60));
    logger.info('✅ TEST RÉUSSI!');
    logger.info('='.repeat(60));
    logger.info('\n🔧 Utilisez ce curl pour tester l\'API:');
    logger.info(`curl -X GET http://localhost:3000/api/admin/dashboard \\\n  -H "Authorization: Bearer ${token}" \\\n  -H "Content-Type: application/json"`);
    
    logger.info('\n📊 Ou testez les endpoints de tracking:');
    logger.info(`curl -X GET http://localhost:3000/api/tracking/dashboard \\\n  -H "Authorization: Bearer ${token}"`);

    logger.info('\n' + '='.repeat(60) + '\n');

  } catch (error) {
    logger.error('\n❌ Erreur:', error.message);
    logger.error(error.stack);
    process.exit(1);
  }
}

testAdminLogin();
