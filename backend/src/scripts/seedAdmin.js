require('dotenv').config();
const bcrypt = require('bcryptjs');
const { initializeFirebase, getDb } = require('../config/firebase');
const logger = require('../utils/logger');

/**
 * Script amélioré pour créer le super administrateur et les admins de test
 * 
 * Fonctionnalités:
 * - Validation des variables d'environnement
 * - Création automatique des collections Firestore si absentes
 * - Génération de rapport détaillé
 * - Option pour créer plusieurs admins de test
 */

// Configuration
const CONFIG = {
  defaultAdmin: {
    email: process.env.ADMIN_DEFAULT_EMAIL || 'admin@fintrace.ci',
    password: process.env.ADMIN_DEFAULT_PASSWORD || 'FinTrace@SuperAdmin2026!',
    fullName: 'Super Administrateur',
    role: 'superadmin',
  },
  testAdmins: [
    { email: 'test.admin@fintrace.ci', password: 'TestAdmin123!', fullName: 'Test Administrateur', role: 'admin' },
    { email: 'support@fintrace.ci', password: 'Support2026!', fullName: 'Support Client', role: 'support' },
  ],
  permissions: {
    superadmin: [
      'users:read', 'users:write', 'users:delete',
      'admins:read', 'admins:write', 'admins:delete',
      'subscriptions:read', 'subscriptions:write', 'subscriptions:delete',
      'transactions:read', 'transactions:write',
      'analytics:read', 'analytics:write',
      'settings:read', 'settings:write',
      'audit:read', 'audit:write',
      'system:read', 'system:write',
    ],
    admin: [
      'users:read', 'users:write',
      'subscriptions:read', 'subscriptions:write',
      'transactions:read',
      'analytics:read',
      'settings:read',
      'audit:read',
    ],
    support: [
      'users:read',
      'subscriptions:read',
      'transactions:read',
      'analytics:read',
    ],
  },
};

/**
 * Valide les variables d'environnement requises
 */
function validateEnvironment() {
  const required = ['FIREBASE_PROJECT_ID', 'FIREBASE_CLIENT_EMAIL', 'FIREBASE_PRIVATE_KEY'];
  const missing = required.filter(key => !process.env[key]);

  if (missing.length > 0) {
    logger.error('❌ Variables d\'environnement manquantes:');
    missing.forEach(key => logger.error(`   - ${key}`));
    logger.info('\n💡 Vérifiez votre fichier .env ou les variables d\'environnement Firebase');
    return false;
  }

  logger.info('✅ Variables d\'environnement validées');
  return true;
}

/**
 * Vérifie et crée les collections Firestore si nécessaires
 */
async function ensureCollections(db) {
  const requiredCollections = ['admins', 'admin_audit_logs', 'users', 'subscriptions'];
  const report = { created: [], existing: [] };

  for (const collectionName of requiredCollections) {
    try {
      // Vérifier si la collection existe (récupérer un document)
      const snapshot = await db.collection(collectionName).limit(1).get();
      
      if (snapshot.empty) {
        // Créer un document placeholder pour initialiser la collection
        const placeholderRef = db.collection(collectionName).doc('_init');
        await placeholderRef.set({
          _initialized: true,
          _createdAt: new Date().toISOString(),
          _note: 'Collection initialisée par seedAdmin.js',
        });
        await placeholderRef.delete(); // Supprimer immédiatement
        
        report.created.push(collectionName);
        logger.info(`✅ Collection '${collectionName}' créée`);
      } else {
        report.existing.push(collectionName);
        logger.info(`✓ Collection '${collectionName}' existe déjà`);
      }
    } catch (error) {
      logger.error(`❌ Erreur vérification collection '${collectionName}':`, error.message);
    }
  }

  return report;
}

/**
 * Crée un administrateur
 */
async function createAdmin(db, adminConfig, createdBy = 'system') {
  const { email, password, fullName, role } = adminConfig;

  // Vérifier si l'admin existe déjà
  const existing = await db.collection('admins').where('email', '==', email).get();
  if (!existing.empty) {
    return { success: false, skipped: true, email, reason: 'existe déjà' };
  }

  const passwordHash = await bcrypt.hash(password, 12);
  const now = new Date().toISOString();

  const adminData = {
    email,
    fullName,
    passwordHash,
    role,
    status: 'active',
    avatar: null,
    loginCount: 0,
    lastLogin: null,
    permissions: CONFIG.permissions[role] || CONFIG.permissions.admin,
    createdAt: now,
    updatedAt: now,
    createdBy,
  };

  const docRef = await db.collection('admins').add(adminData);

  // Créer un audit log
  await db.collection('admin_audit_logs').add({
    action: 'ADMIN_CREATED',
    adminId: docRef.id,
    performedBy: createdBy,
    details: { email, role, source: 'seedAdmin.js' },
    timestamp: now,
  });

  return {
    success: true,
    id: docRef.id,
    email,
    role,
    createdAt: now,
  };
}

/**
 * Génère un rapport détaillé
 */
function generateReport(results, collectionsReport) {
  const totalCreated = results.filter(r => r.success).length;
  const totalSkipped = results.filter(r => r.skipped).length;
  const totalFailed = results.filter(r => r.failed).length;

  logger.info('\n' + '='.repeat(50));
  logger.info('📊 RAPPORT DE SEED ADMINISTRATEUR');
  logger.info('='.repeat(50));
  
  logger.info('\n🗂️  Collections Firestore:');
  if (collectionsReport.created.length > 0) {
    logger.info(`   Créées: ${collectionsReport.created.join(', ')}`);
  }
  if (collectionsReport.existing.length > 0) {
    logger.info(`   Existantes: ${collectionsReport.existing.length} collections`);
  }

  logger.info('\n👤 Administrateurs:');
  results.forEach(result => {
    if (result.success) {
      logger.info(`   ✅ ${result.email} (${result.role}) - ID: ${result.id}`);
    } else if (result.skipped) {
      logger.info(`   ⚠️  ${result.email} - ${result.reason}`);
    } else {
      logger.info(`   ❌ ${result.email} - Erreur: ${result.error}`);
    }
  });

  logger.info('\n📈 Statistiques:');
  logger.info(`   Créés: ${totalCreated}`);
  logger.info(`   Ignorés: ${totalSkipped}`);
  logger.info(`   Échecs: ${totalFailed}`);

  if (totalCreated > 0) {
    logger.info('\n🔐 Identifiants de connexion:');
    const superAdmin = results.find(r => r.success && r.role === 'superadmin');
    if (superAdmin) {
      logger.info(`   📧 Super Admin: ${CONFIG.defaultAdmin.email}`);
      logger.info(`   🔑 Mot de passe: ${CONFIG.defaultAdmin.password}`);
    }
  }

  logger.info('\n⚠️  IMPORTANT:');
  logger.info('   - Changez le mot de passe par défaut après la première connexion');
  logger.info('   - Conservez ces identifiants en lieu sûr');
  logger.info('   - Les logs d\'audit sont disponibles dans admin_audit_logs');
  logger.info('='.repeat(50) + '\n');
}

/**
 * Fonction principale
 */
async function seedAdmin() {
  const results = [];

  try {
    logger.info('🚀 Démarrage du script seedAdmin.js...\n');

    // 1. Valider l'environnement
    if (!validateEnvironment()) {
      process.exit(1);
    }

    // 2. Initialiser Firebase
    logger.info('🔌 Connexion à Firebase...');
    initializeFirebase();
    const db = getDb();
    logger.info('✅ Connecté à Firebase\n');

    // 3. Vérifier/créer les collections
    logger.info('📁 Vérification des collections Firestore...');
    const collectionsReport = await ensureCollections(db);
    logger.info('');

    // 4. Créer le super administrateur
    logger.info('👤 Création du Super Administrateur...');
    const superAdminResult = await createAdmin(db, CONFIG.defaultAdmin, 'system');
    results.push(superAdminResult);
    
    if (superAdminResult.success) {
      logger.info(`✅ Super Admin créé: ${superAdminResult.email}\n`);
    } else if (superAdminResult.skipped) {
      logger.info(`⚠️  Super Admin ignoré: ${superAdminResult.reason}\n`);
    }

    // 5. Créer les admins de test (optionnel - décommenter si besoin)
    const createTestAdmins = process.env.CREATE_TEST_ADMINS === 'true';
    if (createTestAdmins) {
      logger.info('👥 Création des administrateurs de test...');
      for (const testAdmin of CONFIG.testAdmins) {
        const result = await createAdmin(db, testAdmin, superAdminResult.id || 'system');
        results.push(result);
        
        if (result.success) {
          logger.info(`   ✅ ${result.email} (${result.role})`);
        } else if (result.skipped) {
          logger.info(`   ⚠️  ${result.email} - ${result.reason}`);
        }
      }
      logger.info('');
    }

    // 6. Générer le rapport final
    generateReport(results, collectionsReport);

    process.exit(0);
  } catch (error) {
    logger.error('\n❌ Erreur fatale lors du seed admin:', error.message);
    logger.error(error.stack);
    process.exit(1);
  }
}

// Exécuter le script
seedAdmin();
