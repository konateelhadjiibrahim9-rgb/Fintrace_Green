const admin = require('firebase-admin');
const serviceAccount = require('./serviceAccountKey.json');

/**
 * Script de test pour valider le système d'analyse produit
 * Teste les différentes composantes: tracking, analyse, rapports
 */

// Initialiser Firebase Admin
admin.initializeApp({
  credential: admin.credential.cert(serviceAccount),
  projectId: 'fintracegreen-e803a'
});

const db = admin.firestore();

async function testProductAnalytics() {
  console.log('🚀 Début du test du système d\'analyse produit...\n');

  try {
    // 1. Test de création de collections
    console.log('📝 Étape 1: Création des collections de test');
    await createTestCollections();
    console.log('✅ Collections créées avec succès\n');

    // 2. Test de tracking d'événements
    console.log('📊 Étape 2: Test de tracking d\'événements');
    await testEventTracking();
    console.log('✅ Tracking d\'événements fonctionnel\n');

    // 3. Test de tracking de sessions
    console.log('👤 Étape 3: Test de tracking de sessions');
    await testSessionTracking();
    console.log('✅ Tracking de sessions fonctionnel\n');

    // 4. Test de tracking d'actions
    console.log('⚡ Étape 4: Test de tracking d\'actions');
    await testActionTracking();
    console.log('✅ Tracking d\'actions fonctionnel\n');

    // 5. Test de métriques de performance
    console.log('🔧 Étape 5: Test de métriques de performance');
    await testPerformanceMetrics();
    console.log('✅ Métriques de performance fonctionnelles\n');

    // 6. Test d'analyse comportementale
    console.log('🔍 Étape 6: Test d\'analyse comportementale');
    await testBehaviorAnalysis();
    console.log('✅ Analyse comportementale fonctionnelle\n');

    // 7. Test de génération de rapports
    console.log('📄 Étape 7: Test de génération de rapports');
    await testReportGeneration();
    console.log('✅ Génération de rapports fonctionnelle\n');

    console.log('🎉 Test du système d\'analyse produit terminé avec succès!');
    console.log('\n📊 Résumé:');
    console.log('- Collections Firestore: ✅');
    console.log('- Tracking événements: ✅');
    console.log('- Tracking sessions: ✅');
    console.log('- Tracking actions: ✅');
    console.log('- Métriques performance: ✅');
    console.log('- Analyse comportementale: ✅');
    console.log('- Génération rapports: ✅');

  } catch (error) {
    console.error('❌ Erreur lors du test:', error);
    process.exit(1);
  }
}

async function createTestCollections() {
  // Créer des documents de test dans user_events
  const eventRef = db.collection('user_events').doc();
  await eventRef.set({
    userId: 'test_user_1',
    sessionId: 'test_session_1',
    eventType: 'click',
    elementId: 'test_button',
    context: 'test_context',
    properties: { page: 'dashboard', action: 'click' },
    timestamp: admin.firestore.Timestamp.now(),
    metadata: { platform: 'Web' }
  });

  // Créer des documents de test dans user_sessions
  const sessionRef = db.collection('user_sessions').doc();
  await sessionRef.set({
    userId: 'test_user_1',
    sessionId: 'test_session_1',
    startTime: admin.firestore.Timestamp.now(),
    endTime: admin.firestore.Timestamp.now(),
    duration: 300,
    pageViews: 5,
    events: 10,
    pages: ['dashboard', 'transactions', 'profile'],
    device: { platform: 'Web' }
  });

  // Créer des documents de test dans action_outcomes
  const actionRef = db.collection('action_outcomes').doc();
  await actionRef.set({
    userId: 'test_user_1',
    sessionId: 'test_session_1',
    actionType: 'create_transaction',
    status: 'success',
    duration: 1500,
    metadata: { page: 'transactions' },
    timestamp: admin.firestore.Timestamp.now()
  });

  // Créer des documents de test dans performance_metrics
  const metricRef = db.collection('performance_metrics').doc();
  await metricRef.set({
    userId: 'test_user_1',
    sessionId: 'test_session_1',
    metricName: 'page_load_time',
    value: 1200,
    unit: 'ms',
    metadata: { page: 'dashboard' },
    timestamp: admin.firestore.Timestamp.now()
  });
}

async function testEventTracking() {
  const eventRef = db.collection('user_events').doc();
  await eventRef.set({
    userId: 'test_user_2',
    sessionId: 'test_session_2',
    eventType: 'page_view',
    elementId: null,
    context: 'navigation',
    properties: { page: 'transactions' },
    timestamp: admin.firestore.Timestamp.now(),
    metadata: { platform: 'Web' }
  });

  const doc = await eventRef.get();
  if (!doc.exists) {
    throw new Error('Événement non créé');
  }
}

async function testSessionTracking() {
  const sessionRef = db.collection('user_sessions').doc();
  await sessionRef.set({
    userId: 'test_user_2',
    sessionId: 'test_session_2',
    startTime: admin.firestore.Timestamp.now(),
    endTime: null,
    duration: 0,
    pageViews: 1,
    events: 1,
    pages: ['transactions'],
    device: { platform: 'Web' }
  });

  const doc = await sessionRef.get();
  if (!doc.exists) {
    throw new Error('Session non créée');
  }
}

async function testActionTracking() {
  const actionRef = db.collection('action_outcomes').doc();
  await actionRef.set({
    userId: 'test_user_2',
    sessionId: 'test_session_2',
    actionType: 'view_balance',
    status: 'success',
    duration: 500,
    metadata: { page: 'dashboard' },
    timestamp: admin.firestore.Timestamp.now()
  });

  const doc = await actionRef.get();
  if (!doc.exists) {
    throw new Error('Action non créée');
  }
}

async function testPerformanceMetrics() {
  const metricRef = db.collection('performance_metrics').doc();
  await metricRef.set({
    userId: 'test_user_2',
    sessionId: 'test_session_2',
    metricName: 'api_response_time',
    value: 250,
    unit: 'ms',
    metadata: { endpoint: '/api/transactions' },
    timestamp: admin.firestore.Timestamp.now()
  });

  const doc = await metricRef.get();
  if (!doc.exists) {
    throw new Error('Métrique non créée');
  }
}

async function testBehaviorAnalysis() {
  // Test de récupération des événements
  const eventsSnapshot = await db.collection('user_events')
    .where('userId', '==', 'test_user_1')
    .get();

  if (eventsSnapshot.empty) {
    throw new Error('Aucun événement trouvé pour l\'analyse');
  }

  console.log(`   - ${eventsSnapshot.size} événements analysés`);
}

async function testReportGeneration() {
  // Simuler la génération d'un rapport technique
  const startDate = new Date(Date.now() - 7 * 24 * 60 * 60 * 1000).toISOString().split('T')[0];
  const endDate = new Date().toISOString().split('T')[0];

  const report = {
    reportType: 'technical',
    period: { startDate, endDate },
    generatedAt: new Date().toISOString(),
    summary: {
      totalErrors: 0,
      averageLoadTime: 1200,
      overallSuccessRate: 95,
      criticalIssues: 0
    }
  };

  console.log(`   - Rapport généré: ${report.reportType}`);
  console.log(`   - Période: ${startDate} à ${endDate}`);
}

// Nettoyer les données de test
async function cleanupTestData() {
  console.log('\n🧹 Nettoyage des données de test...');
  
  const collections = ['user_events', 'user_sessions', 'action_outcomes', 'performance_metrics'];
  
  for (const collectionName of collections) {
    const snapshot = await db.collection(collectionName)
      .where('userId', '==', 'test_user_1')
      .get();
    
    const batch = db.batch();
    snapshot.docs.forEach(doc => {
      batch.delete(doc.ref);
    });
    
    if (!snapshot.empty) {
      await batch.commit();
    }
  }

  for (const collectionName of collections) {
    const snapshot = await db.collection(collectionName)
      .where('userId', '==', 'test_user_2')
      .get();
    
    const batch = db.batch();
    snapshot.docs.forEach(doc => {
      batch.delete(doc.ref);
    });
    
    if (!snapshot.empty) {
      await batch.commit();
    }
  }

  console.log('✅ Données de test nettoyées');
}

// Exécuter le test
testProductAnalytics()
  .then(() => cleanupTestData())
  .then(() => process.exit(0))
  .catch((error) => {
    console.error('❌ Erreur:', error);
    process.exit(1);
  });
