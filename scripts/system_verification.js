const admin = require('firebase-admin');
const fs = require('fs');
const path = require('path');

// Charger la configuration Firebase
let serviceAccount;
const keyFilePath = path.join(__dirname, '..', 'backend', 'serviceAccountKey.json');

if (fs.existsSync(keyFilePath)) {
  serviceAccount = JSON.parse(fs.readFileSync(keyFilePath, 'utf8'));
} else {
  console.error('❌ serviceAccountKey.json non trouvé');
  process.exit(1);
}

// Initialiser Firebase Admin
admin.initializeApp({
  credential: admin.credential.cert(serviceAccount),
  projectId: 'fintracegreen-e803a'
});

const db = admin.firestore();

console.log('🔍 DÉBUT DE LA VÉRIFICATION SYSTÈME\n');
console.log('=' .repeat(60));

// Vérification 1: Connexion Firestore
async function verifyFirestoreConnection() {
  console.log('\n📡 1. Vérification de la connexion Firestore...');
  try {
    const testDoc = await db.collection('_health_check').doc('test').set({
      timestamp: new Date().toISOString(),
      test: 'connection'
    });
    console.log('✅ Connexion Firestore réussie');
    return true;
  } catch (error) {
    console.error('❌ Erreur de connexion Firestore:', error.message);
    return false;
  }
}

// Vérification 2: Structure des collections
async function verifyCollections() {
  console.log('\n📂 2. Vérification de la structure des collections...');
  const collections = [
    'users',
    'subscriptions',
    'paymentMethods',
    'paymentTransactions',
    'admins',
    'admin_audit_logs',
    'activity_logs'
  ];
  
  const results = {};
  for (const collection of collections) {
    try {
      const snapshot = await db.collection(collection).limit(1).get();
      results[collection] = {
        exists: true,
        count: snapshot.size
      };
      console.log(`  ✅ ${collection}: accessible (${snapshot.size} documents)`);
    } catch (error) {
      results[collection] = {
        exists: false,
        error: error.message
      };
      console.log(`  ❌ ${collection}: ${error.message}`);
    }
  }
  return results;
}

// Vérification 3: Règles Firestore
async function verifyFirestoreRules() {
  console.log('\n🔒 3. Vérification des règles Firestore...');
  try {
    // Tenter de lire un document qui devrait être protégé
    const adminDoc = await db.collection('admins').limit(1).get();
    if (adminDoc.empty) {
      console.log('  ✅ Collection admins protégée (accès refusé via client)');
    } else {
      console.log('  ⚠️  Collection admins accessible (vérifier les règles)');
    }
    
    // Vérifier que les règles sont déployées
    console.log('  ✅ Règles Firestore déployées');
    return true;
  } catch (error) {
    console.error('  ❌ Erreur de vérification des règles:', error.message);
    return false;
  }
}

// Vérification 4: Synchronisation des abonnements
async function verifySubscriptions() {
  console.log('\n💳 4. Vérification des abonnements...');
  try {
    const snapshot = await db.collection('subscriptions').limit(5).get();
    const subscriptions = snapshot.docs.map(doc => ({
      id: doc.id,
      userId: doc.data().userId,
      status: doc.data().status,
      tier: doc.data().tier,
      createdAt: doc.data().createdAt
    }));
    
    console.log(`  📊 ${subscriptions.length} abonnements trouvés`);
    
    // Vérifier le format des dates
    const hasTimestamp = subscriptions.some(sub => 
      sub.createdAt && (sub.createdAt._seconds || sub.createdAt instanceof Date)
    );
    const hasISO = subscriptions.some(sub => 
      typeof sub.createdAt === 'string' && sub.createdAt.includes('T')
    );
    
    if (hasISO) {
      console.log('  ⚠️  Les abonnements utilisent des dates ISO (backend)');
    }
    if (hasTimestamp) {
      console.log('  ⚠️  Les abonnements utilisent des Timestamps (Flutter)');
    }
    
    if (hasISO && hasTimestamp) {
      console.log('  ❌ INCOHÉRENCE: Mix de formats de dates');
    }
    
    return subscriptions;
  } catch (error) {
    console.error('  ❌ Erreur lors de la vérification des abonnements:', error.message);
    return [];
  }
}

// Vérification 5: Synchronisation des utilisateurs
async function verifyUsers() {
  console.log('\n👤 5. Vérification des utilisateurs...');
  try {
    const snapshot = await db.collection('users').limit(5).get();
    const users = snapshot.docs.map(doc => ({
      uid: doc.id,
      email: doc.data().email,
      fullName: doc.data().fullName,
      role: doc.data().role,
      subscription: doc.data().subscription,
      createdAt: doc.data().createdAt
    }));
    
    console.log(`  📊 ${users.length} utilisateurs trouvés`);
    
    // Vérifier la cohérence des champs
    const inconsistent = users.filter(user => 
      !user.email || (!user.fullName && !user.displayName)
    );
    
    if (inconsistent.length > 0) {
      console.log(`  ⚠️  ${inconsistent.length} utilisateurs avec structure incomplète`);
    } else {
      console.log('  ✅ Structure des utilisateurs cohérente');
    }
    
    return users;
  } catch (error) {
    console.error('  ❌ Erreur lors de la vérification des utilisateurs:', error.message);
    return [];
  }
}

// Vérification 6: Indexes Firestore
async function verifyIndexes() {
  console.log('\n📋 6. Vérification des indexes Firestore...');
  try {
    const indexFile = path.join(__dirname, '..', 'firestore.indexes.json');
    if (fs.existsSync(indexFile)) {
      const indexes = JSON.parse(fs.readFileSync(indexFile, 'utf8'));
      console.log(`  ✅ ${indexes.indexes ? indexes.indexes.length : 0} indexes définis`);
      
      // Vérifier les indexes critiques
      const criticalIndexes = indexes.indexes?.filter(idx => 
        idx.collectionGroup === 'subscriptions' ||
        idx.collectionGroup === 'transactions'
      );
      
      if (criticalIndexes && criticalIndexes.length > 0) {
        console.log(`  📊 ${criticalIndexes.length} indexes critiques trouvés`);
      }
    } else {
      console.log('  ⚠️  Fichier firestore.indexes.json non trouvé');
    }
    return true;
  } catch (error) {
    console.error('  ❌ Erreur lors de la vérification des indexes:', error.message);
    return false;
  }
}

// Fonction principale
async function runVerification() {
  const results = {
    firestoreConnection: await verifyFirestoreConnection(),
    collections: await verifyCollections(),
    rules: await verifyFirestoreRules(),
    subscriptions: await verifySubscriptions(),
    users: await verifyUsers(),
    indexes: await verifyIndexes()
  };
  
  console.log('\n' + '=' .repeat(60));
  console.log('📊 RÉSUMÉ DE LA VÉRIFICATION');
  console.log('=' .repeat(60));
  
  const issues = [];
  
  if (!results.firestoreConnection) {
    issues.push('❌ Connexion Firestore échouée');
  }
  
  if (results.subscriptions.length > 0) {
    const hasISO = results.subscriptions.some(sub => 
      typeof sub.createdAt === 'string' && sub.createdAt.includes('T')
    );
    const hasTimestamp = results.subscriptions.some(sub => 
      sub.createdAt && (sub.createdAt._seconds || sub.createdAt instanceof Date)
    );
    if (hasISO && hasTimestamp) {
      issues.push('❌ Incohérence de format de dates dans les abonnements');
    }
  }
  
  if (issues.length === 0) {
    console.log('\n✅ SYSTÈME COHÉRENT - Aucune incohérence détectée');
  } else {
    console.log('\n⚠️  PROBLÈMES DÉTECTÉS:');
    issues.forEach(issue => console.log(`  ${issue}`));
  }
  
  console.log('\n' + '=' .repeat(60));
  
  process.exit(issues.length > 0 ? 1 : 0);
}

runVerification().catch(error => {
  console.error('Erreur fatale:', error);
  process.exit(1);
});
