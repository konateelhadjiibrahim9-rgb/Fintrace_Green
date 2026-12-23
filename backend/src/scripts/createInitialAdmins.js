/**
 * Script pour créer les admins initiaux dans Firestore
 * Usage: node backend/src/scripts/createInitialAdmins.js
 */

const { initializeFirebase, getDb } = require('../config/firebase');

async function createInitialAdmins() {
  try {
    console.log('🔧 Initialisation Firebase...');
    initializeFirebase();
    const db = getDb();

    console.log('\n📥 Création des admins initiaux...\n');

    const admins = [
      {
        email: 'fintracegreen@gmail.com',
        password: process.env.ADMIN_DEFAULT_PASSWORD,
        fullName: 'FinTrace Admin',
        role: 'superadmin',
        status: 'active',
        isActive: true,
      },
      {
        email: 'admin@fintrace.ci',
        password: process.env.ADMIN_DEFAULT_PASSWORD,
        fullName: 'FinTrace CI Admin',
        role: 'admin',
        status: 'active',
        isActive: true,
      },
    ];

    const now = new Date().toISOString();

    for (const admin of admins) {
      console.log(`🔄 Création de l'admin: ${admin.email}`);

      try {
        // Vérifier si l'admin existe déjà
        const existingAdmin = await db.collection('admins')
          .where('email', '==', admin.email)
          .limit(1)
          .get();

        if (!existingAdmin.empty) {
          console.log(`   ℹ️  Admin existe déjà, mise à jour...\n`);
          continue;
        }

        // Créer l'admin dans la collection admins
        const adminDoc = await db.collection('admins').add({
          email: admin.email,
          password: admin.password,
          fullName: admin.fullName,
          role: admin.role,
          status: admin.status,
          isActive: admin.isActive,
          createdAt: now,
          updatedAt: now,
          lastLoginAt: null,
          loginCount: 0,
        });

        console.log(`   ✅ Admin créé (ID: ${adminDoc.id})\n`);
      } catch (error) {
        console.error(`   ❌ Erreur lors de la création de ${admin.email}:`, error.message);
        console.log('');
      }
    }

    console.log('✅ Création des admins terminée.');
    process.exit(0);
  } catch (error) {
    console.error('❌ Erreur:', error.message);
    process.exit(1);
  }
}

createInitialAdmins();
