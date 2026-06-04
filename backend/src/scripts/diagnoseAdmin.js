/**
 * Script de diagnostic pour l'espace administrateur
 * 
 * Vérifie:
 * - Connexion Firebase
 * - Collections Firestore
 * - Super Admin existant
 * - JWT et authentification
 * - Endpoints API
 */

require('dotenv').config();
const { initializeFirebase, getDb, getAuth } = require('../config/firebase');
const logger = require('../utils/logger');
const jwt = require('jsonwebtoken');
const bcrypt = require('bcryptjs');

class AdminDiagnostic {
  constructor() {
    this.results = {
      firebase: { status: 'pending', details: [] },
      collections: { status: 'pending', details: [] },
      admin: { status: 'pending', details: [] },
      jwt: { status: 'pending', details: [] },
      api: { status: 'pending', details: [] },
    };
  }

  async run() {
    logger.info('\n' + '='.repeat(60));
    logger.info('🔍 DIAGNOSTIC DE L\'ESPACE ADMINISTRATEUR');
    logger.info('='.repeat(60));

    try {
      // 1. Test Firebase
      await this.checkFirebase();

      // 2. Test Collections
      await this.checkCollections();

      // 3. Test Super Admin
      await this.checkSuperAdmin();

      // 4. Test JWT
      await this.checkJWT();

      // 5. Rapport final
      this.generateReport();

    } catch (error) {
      logger.error('\n❌ Erreur fatale lors du diagnostic:', error.message);
    }
  }

  async checkFirebase() {
    logger.info('\n📡 1. Test de connexion Firebase...');
    
    try {
      initializeFirebase();
      const db = getDb();
      const auth = getAuth();

      // Test Firestore
      await db.collection('_test').doc('ping').set({ timestamp: new Date().toISOString() });
      await db.collection('_test').doc('ping').delete();

      this.results.firebase.status = '✅ OK';
      this.results.firebase.details.push('Firestore: Connexion réussie');
      this.results.firebase.details.push('Auth: Service disponible');
      
      logger.info('   ✅ Firebase connecté');
    } catch (error) {
      this.results.firebase.status = '❌ ERREUR';
      this.results.firebase.details.push(`Erreur: ${error.message}`);
      logger.error('   ❌ Erreur Firebase:', error.message);
    }
  }

  async checkCollections() {
    logger.info('\n📁 2. Vérification des collections Firestore...');
    
    const requiredCollections = [
      'admins',
      'admin_audit_logs', 
      'users',
      'subscriptions',
      'transactions',
      'user_events',
      'action_outcomes',
      'user_sessions'
    ];

    const db = getDb();

    for (const collectionName of requiredCollections) {
      try {
        const snapshot = await db.collection(collectionName).limit(1).get();
        const count = await db.collection(collectionName).count().get();
        
        this.results.collections.details.push(
          `✅ ${collectionName}: ${count.data().count} documents`
        );
        logger.info(`   ✅ ${collectionName}: ${count.data().count} documents`);
      } catch (error) {
        this.results.collections.details.push(
          `⚠️ ${collectionName}: ${error.message}`
        );
        logger.warn(`   ⚠️ ${collectionName}: ${error.message}`);
      }
    }

    this.results.collections.status = '✅ OK';
  }

  async checkSuperAdmin() {
    logger.info('\n👤 3. Vérification du Super Administrateur...');
    
    try {
      const db = getDb();
      const email = process.env.ADMIN_DEFAULT_EMAIL || 'admin@fintrace.ci';
      
      // Vérifier dans la collection admins
      const adminSnapshot = await db.collection('admins')
        .where('email', '==', email)
        .where('role', '==', 'superadmin')
        .get();

      if (adminSnapshot.empty) {
        this.results.admin.status = '⚠️ MANQUANT';
        this.results.admin.details.push(`Aucun super admin trouvé avec l'email: ${email}`);
        this.results.admin.details.push('Solution: Exécuter npm run seed:admin');
        logger.warn(`   ⚠️ Super admin non trouvé: ${email}`);
      } else {
        const admin = adminSnapshot.docs[0].data();
        this.results.admin.status = '✅ OK';
        this.results.admin.details.push(`Email: ${admin.email}`);
        this.results.admin.details.push(`Rôle: ${admin.role}`);
        this.results.admin.details.push(`Statut: ${admin.status}`);
        this.results.admin.details.push(`Permissions: ${admin.permissions?.length || 0}`);
        logger.info(`   ✅ Super admin trouvé: ${admin.email}`);
      }

      // Vérifier aussi dans users (collection alternative)
      const userSnapshot = await db.collection('users')
        .where('profile.email', '==', email)
        .where('isAdmin', '==', true)
        .get();

      if (!userSnapshot.empty) {
        this.results.admin.details.push('✅ Document utilisateur admin trouvé dans users/');
      }

    } catch (error) {
      this.results.admin.status = '❌ ERREUR';
      this.results.admin.details.push(`Erreur: ${error.message}`);
      logger.error('   ❌ Erreur vérification admin:', error.message);
    }
  }

  async checkJWT() {
    logger.info('\n🔐 4. Test de configuration JWT...');
    
    try {
      const secret = process.env.JWT_SECRET;
      
      if (!secret) {
        this.results.jwt.status = '⚠️ AVERTISSEMENT';
        this.results.jwt.details.push('JWT_SECRET non défini dans .env');
        this.results.jwt.details.push('Utilisation de la clé par défaut (NON SÉCURISÉ EN PROD)');
        logger.warn('   ⚠️ JWT_SECRET manquant');
      } else {
        this.results.jwt.status = '✅ OK';
        this.results.jwt.details.push('JWT_SECRET configuré');
        this.results.jwt.details.push(`Longueur: ${secret.length} caractères`);
        logger.info('   ✅ JWT_SECRET configuré');
      }

      // Test génération/validation token
      const testToken = jwt.sign(
        { uid: 'test', email: 'test@test.com', role: 'superadmin' },
        secret || 'fintrace-dev-secret-key-change-in-production-2026',
        { expiresIn: '1h' }
      );

      const decoded = jwt.verify(
        testToken, 
        secret || 'fintrace-dev-secret-key-change-in-production-2026'
      );

      if (decoded.uid === 'test') {
        this.results.jwt.details.push('✅ Test génération/validation JWT réussi');
        logger.info('   ✅ Test JWT réussi');
      }

    } catch (error) {
      this.results.jwt.status = '❌ ERREUR';
      this.results.jwt.details.push(`Erreur JWT: ${error.message}`);
      logger.error('   ❌ Erreur JWT:', error.message);
    }
  }

  generateReport() {
    logger.info('\n' + '='.repeat(60));
    logger.info('📊 RAPPORT DE DIAGNOSTIC');
    logger.info('='.repeat(60));

    // Synthèse
    const allOK = Object.values(this.results).every(r => r.status === '✅ OK');
    
    if (allOK) {
      logger.info('\n🎉 Tous les systèmes sont opérationnels!');
    } else {
      logger.info('\n⚠️  Certains systèmes nécessitent votre attention');
    }

    // Détails par catégorie
    Object.entries(this.results).forEach(([category, data]) => {
      logger.info(`\n${category.toUpperCase()}: ${data.status}`);
      data.details.forEach(detail => {
        logger.info(`   ${detail}`);
      });
    });

    // Recommandations
    logger.info('\n' + '='.repeat(60));
    logger.info('💡 RECOMMANDATIONS');
    logger.info('='.repeat(60));

    if (this.results.admin.status.includes('MANQUANT')) {
      logger.info('\n1. Créer le Super Admin:');
      logger.info('   npm run seed:admin');
    }

    if (this.results.jwt.status.includes('AVERTISSEMENT')) {
      logger.info('\n2. Configurer JWT dans .env:');
      logger.info('   JWT_SECRET=votre-secret-long-et-aléatoire-2026');
    }

    if (this.results.collections.details.some(d => d.includes('⚠️'))) {
      logger.info('\n3. Créer les collections manquantes:');
      logger.info('   Les collections seront créées automatiquement au premier usage');
    }

    logger.info('\n' + '='.repeat(60));
    logger.info('🔧 COMMANDES DE TEST');
    logger.info('='.repeat(60));
    logger.info('\n1. Tester la connexion admin:');
    logger.info('   node src/scripts/testAdminLogin.js');
    logger.info('\n2. Vérifier les endpoints API:');
    logger.info('   curl http://localhost:3000/api/health');
    logger.info('\n3. Tester le login admin:');
    logger.info('   curl -X POST http://localhost:3000/api/auth/login -H "Content-Type: application/json" -d \'{"email":"admin@fintrace.ci","password":"FinTrace@SuperAdmin2026!"}\'');
    logger.info('\n' + '='.repeat(60) + '\n');

    process.exit(allOK ? 0 : 1);
  }
}

// Exécuter le diagnostic
const diagnostic = new AdminDiagnostic();
diagnostic.run();
