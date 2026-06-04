/**
 * Script pour réinitialiser le mot de passe admin
 */

require('dotenv').config();
const bcrypt = require('bcryptjs');
const { initializeFirebase, getDb } = require('../config/firebase');
const logger = require('../utils/logger');

async function resetAdminPassword() {
  logger.info('\n' + '='.repeat(60));
  logger.info('🔑 REINITIALISATION DU MOT DE PASSE ADMIN');
  logger.info('='.repeat(60));

  try {
    // Initialiser Firebase
    initializeFirebase();
    const db = getDb();

    const email = 'admin@fintrace.ci';
    const newPassword = 'FinTrace@SuperAdmin2026!';

    logger.info(`\n📧 Email: ${email}`);
    logger.info(`🔐 Nouveau mot de passe: ${'*'.repeat(newPassword.length)}`);

    // Vérifier si l'admin existe
    const adminSnapshot = await db.collection('admins')
      .where('email', '==', email)
      .get();

    if (adminSnapshot.empty) {
      logger.error('\n❌ Admin non trouvé!');
      logger.info('   Exécutez: npm run seed:admin');
      process.exit(1);
    }

    const adminDoc = adminSnapshot.docs[0];
    const adminId = adminDoc.id;

    // Générer le nouveau hash
    logger.info('\n🔐 Génération du nouveau hash...');
    const newHash = await bcrypt.hash(newPassword, 12);

    // Supprimer password en clair et mettre à jour passwordHash
    logger.info('📝 Mise à jour du document admin...');
    await db.collection('admins').doc(adminId).update({
      passwordHash: newHash,
      password: admin.firestore.FieldValue.delete(),
      status: 'active',
      updatedAt: new Date().toISOString(),
      lastPasswordReset: new Date().toISOString(),
    });

    // Ajouter un log d'audit
    await db.collection('admin_audit_logs').add({
      action: 'ADMIN_PASSWORD_RESET',
      adminId: adminId,
      performedBy: 'system',
      timestamp: new Date().toISOString(),
      details: 'Password reset via script',
    });

    logger.info('\n' + '='.repeat(60));
    logger.info('✅ MOT DE PASSE REINITIALISE AVEC SUCCES!');
    logger.info('='.repeat(60));
    logger.info('\n📋 Récapitulatif:');
    logger.info(`   Email: ${email}`);
    logger.info(`   Nouveau mot de passe: ${newPassword}`);
    logger.info(`   ID Admin: ${adminId}`);
    logger.info('\n🔧 Testez la connexion sur:');
    logger.info('   https://fintrace-admin.onrender.com');
    logger.info('\n' + '='.repeat(60) + '\n');

  } catch (error) {
    logger.error('\n❌ Erreur:', error.message);
    logger.error(error.stack);
    process.exit(1);
  }
}

resetAdminPassword();
