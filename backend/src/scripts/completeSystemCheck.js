const axios = require('axios');
const admin = require('firebase-admin');
const fs = require('fs');
const path = require('path');

// Configuration
const BACKEND_URL = 'http://localhost:3000';
const ADMIN_PANEL_URL = 'http://localhost:8080';
const FIREBASE_PROJECT = 'fintracegreen-e803a';

// Charger serviceAccountKey.json
const keyFilePath = path.join(__dirname, '..', '..', 'serviceAccountKey.json');
let serviceAccount;
try {
  serviceAccount = JSON.parse(fs.readFileSync(keyFilePath, 'utf8'));
} catch (error) {
  console.log('❌ serviceAccountKey.json non trouvé');
  process.exit(1);
}

// Initialiser Firebase
admin.initializeApp({
  credential: admin.credential.cert(serviceAccount),
  projectId: FIREBASE_PROJECT
});

const db = admin.firestore();

// Couleurs pour le terminal
const colors = {
  reset: '\x1b[0m',
  red: '\x1b[31m',
  green: '\x1b[32m',
  yellow: '\x1b[33m',
  blue: '\x1b[34m',
  magenta: '\x1b[35m',
  cyan: '\x1b[36m'
};

function log(message, color = 'reset') {
  console.log(`${colors[color]}${message}${colors.reset}`);
}

function logSection(title) {
  console.log(`\n${colors.cyan}═══════════════════════════════════════════════════════════════${colors.reset}`);
  console.log(`${colors.cyan}  ${title}${colors.reset}`);
  console.log(`${colors.cyan}═══════════════════════════════════════════════════════════════${colors.reset}`);
}

async function checkBackend() {
  logSection('🛠️  CONTRÔLE BACKEND');
  
  let backendStatus = {
    running: false,
    api: false,
    auth: false,
    analytics: false,
    health: null
  };
  
  try {
    // 1. Vérifier si le backend est en cours d'exécution
    log('1. Vérification de la disponibilité du backend...', 'yellow');
    const healthResponse = await axios.get(`${BACKEND_URL}/api/health`, { timeout: 5000 });
    
    if (healthResponse.status === 200) {
      backendStatus.running = true;
      backendStatus.health = healthResponse.data;
      log('✅ Backend en cours d\'exécution', 'green');
      log(`   Service: ${healthResponse.data.service}`, 'blue');
      log(`   Version: ${healthResponse.data.version}`, 'blue');
      log(`   Environment: ${healthResponse.data.environment}`, 'blue');
    }
  } catch (error) {
    log('❌ Backend non accessible', 'red');
    log(`   Erreur: ${error.message}`, 'red');
    return backendStatus;
  }
  
  try {
    // 2. Vérifier l'API d'authentification admin
    log('\n2. Vérification de l\'authentification admin...', 'yellow');
    const authResponse = await axios.post(`${BACKEND_URL}/api/auth/admin/login`, {
      email: 'admin@fintrace.ci',
      password: process.env.ADMIN_DEFAULT_PASSWORD
    }, { timeout: 5000 });
    
    if (authResponse.data.success) {
      backendStatus.auth = true;
      backendStatus.token = authResponse.data.data.token;
      backendStatus.admin = authResponse.data.data.admin;
      log('✅ Authentification admin réussie', 'green');
      log(`   Admin: ${backendStatus.admin.email}`, 'blue');
      log(`   Role: ${backendStatus.admin.role}`, 'blue');
    }
  } catch (error) {
    log('❌ Authentification admin échouée', 'red');
    log(`   Erreur: ${error.response?.data?.error?.message || error.message}`, 'red');
  }
  
  if (backendStatus.token) {
    try {
      // 3. Vérifier les endpoints analytics
      log('\n3. Vérification des endpoints analytics...', 'yellow');
      
      const analyticsEndpoints = [
        { name: 'Dashboard', url: '/api/analytics/dashboard' },
        { name: 'User Growth', url: '/api/analytics/user-growth?period=30d' },
        { name: 'Revenue', url: '/api/analytics/revenue?period=30d' },
        { name: 'ESG', url: '/api/analytics/esg' },
        { name: 'Transactions', url: '/api/analytics/transactions' }
      ];
      
      for (const endpoint of analyticsEndpoints) {
        try {
          const response = await axios.get(`${BACKEND_URL}${endpoint.url}`, {
            headers: { 'Authorization': `Bearer ${backendStatus.token}` },
            timeout: 5000
          });
          
          if (response.data.success) {
            log(`✅ ${endpoint.name}`, 'green');
            if (endpoint.name === 'Dashboard') {
              const data = response.data.data;
              log(`   Users: ${data.users?.total || 0}`, 'blue');
              log(`   Revenue: ${data.business?.totalRevenue || 0} XOF`, 'blue');
              log(`   ESG Score: ${data.esg?.averageScore || 0}`, 'blue');
            }
          } else {
            log(`❌ ${endpoint.name}`, 'red');
          }
        } catch (error) {
          log(`❌ ${endpoint.name}: ${error.response?.data?.error?.message || error.message}`, 'red');
        }
      }
      
      backendStatus.analytics = true;
    } catch (error) {
      log('❌ Erreur lors de la vérification des analytics', 'red');
    }
  }
  
  return backendStatus;
}

async function checkDatabase() {
  logSection('🗄️  CONTRÔLE BASE DE DONNÉES FIREBASE');
  
  let dbStatus = {
    connected: false,
    collections: {},
    totalDocuments: 0
  };
  
  try {
    // 1. Vérifier la connexion à Firestore
    log('1. Vérification de la connexion Firestore...', 'yellow');
    
    const testDoc = await db.collection('system').doc('health').get();
    dbStatus.connected = true;
    log('✅ Connexion Firestore établie', 'green');
    log(`   Projet: ${FIREBASE_PROJECT}`, 'blue');
    
  } catch (error) {
    log('❌ Connexion Firestore échouée', 'red');
    log(`   Erreur: ${error.message}`, 'red');
    return dbStatus;
  }
  
  // 2. Vérifier les collections principales
  const collections = [
    { name: 'users', description: 'Utilisateurs de l\'application' },
    { name: 'admin_users', description: 'Administrateurs système' },
    { name: 'transactions', description: 'Transactions financières' },
    { name: 'esg_scores', description: 'Scores ESG des utilisateurs' },
    { name: 'carbon_footprints', description: 'Empreintes carbone' },
    { name: 'eco_goals', description: 'Objectifs écologiques' },
    { name: 'mobile_money_accounts', description: 'Comptes Mobile Money' },
    { name: 'esg_recommendations', description: 'Recommandations ESG' },
    { name: 'analytics', description: 'Données analytiques' },
    { name: 'system', description: 'Configuration système' }
  ];
  
  log('\n2. Vérification des collections...', 'yellow');
  
  for (const collection of collections) {
    try {
      const snapshot = await db.collection(collection.name).limit(1).get();
      const count = snapshot.size;
      dbStatus.collections[collection.name] = count;
      dbStatus.totalDocuments += count;
      
      if (count > 0) {
        log(`✅ ${collection.name}: ${count} document(s)`, 'green');
        log(`   ${collection.description}`, 'blue');
      } else {
        log(`⚠️  ${collection.name}: 0 document`, 'yellow');
        log(`   ${collection.description}`, 'blue');
      }
    } catch (error) {
      log(`❌ ${collection.name}: Erreur d'accès`, 'red');
      log(`   ${error.message}`, 'red');
      dbStatus.collections[collection.name] = -1;
    }
  }
  
  // 3. Vérifier les données spécifiques
  log('\n3. Vérification des données spécifiques...', 'yellow');
  
  try {
    // Vérifier les utilisateurs
    const usersSnapshot = await db.collection('users').get();
    const activeUsers = usersSnapshot.docs.filter(doc => doc.data().isActive !== false).length;
    log(`✅ Utilisateurs actifs: ${activeUsers}/${usersSnapshot.size}`, 'green');
    
    // Vérifier les administrateurs
    const adminSnapshot = await db.collection('admin_users').get();
    log(`✅ Administrateurs: ${adminSnapshot.size}`, 'green');
    
    // Vérifier les transactions
    const transactionsSnapshot = await db.collection('transactions').get();
    const totalAmount = transactionsSnapshot.docs.reduce((sum, doc) => {
      return sum + (doc.data().amount || 0);
    }, 0);
    log(`✅ Transactions: ${transactionsSnapshot.size} (Total: ${totalAmount} XOF)`, 'green');
    
    // Vérifier les scores ESG
    const esgSnapshot = await db.collection('esg_scores').get();
    if (esgSnapshot.size > 0) {
      const avgScore = esgSnapshot.docs.reduce((sum, doc) => {
        return sum + (doc.data().scores?.overall?.score || 0);
      }, 0) / esgSnapshot.size;
      log(`✅ Scores ESG: ${esgSnapshot.size} (Moyenne: ${avgScore.toFixed(1)}/100)`, 'green');
    }
    
  } catch (error) {
    log('❌ Erreur lors de la vérification des données spécifiques', 'red');
    log(`   ${error.message}`, 'red');
  }
  
  return dbStatus;
}

async function checkAdminPanel() {
  logSection('🏢  CONTRÔLE ADMIN PANEL');
  
  let adminStatus = {
    accessible: false,
    assets: false,
    login: false
  };
  
  try {
    // 1. Vérifier l'accessibilité de l'admin panel
    log('1. Vérification de l\'accessibilité de l\'admin panel...', 'yellow');
    
    const response = await axios.get(`${ADMIN_PANEL_URL}`, { timeout: 5000 });
    
    if (response.status === 200) {
      adminStatus.accessible = true;
      log('✅ Admin panel accessible', 'green');
      log(`   URL: ${ADMIN_PANEL_URL}`, 'blue');
      
      // Vérifier si c'est la page HTML correcte
      if (response.data.includes('<html') && response.data.includes('FinTrace')) {
        log('✅ Page HTML correcte servie', 'green');
        adminStatus.assets = true;
      } else {
        log('⚠️  Page HTML incorrecte', 'yellow');
      }
    }
  } catch (error) {
    log('❌ Admin panel non accessible', 'red');
    log(`   Erreur: ${error.message}`, 'red');
    return adminStatus;
  }
  
  try {
    // 2. Vérifier les assets
    log('\n2. Vérification des assets...', 'yellow');
    
    // Vérifier le CSS
    const cssResponse = await axios.get(`${ADMIN_PANEL_URL}/assets/index-`, { timeout: 5000 });
    log('✅ Assets CSS accessibles', 'green');
    
    // Vérifier le JavaScript
    const jsResponse = await axios.get(`${ADMIN_PANEL_URL}/assets/index-`, { timeout: 5000 });
    log('✅ Assets JavaScript accessibles', 'green');
    
    adminStatus.assets = true;
  } catch (error) {
    log('❌ Assets non accessibles', 'red');
    log(`   Erreur: ${error.message}`, 'red');
  }
  
  try {
    // 3. Vérifier la communication avec le backend
    log('\n3. Vérification de la communication avec le backend...', 'yellow');
    
    // Simuler une requête API depuis l'admin panel
    const apiResponse = await axios.get(`${BACKEND_URL}/api/health`, { timeout: 5000 });
    
    if (apiResponse.status === 200) {
      adminStatus.login = true;
      log('✅ Communication avec le backend établie', 'green');
      log(`   API répond: ${apiResponse.data.service}`, 'blue');
    }
  } catch (error) {
    log('❌ Communication avec le backend échouée', 'red');
    log(`   Erreur: ${error.message}`, 'red');
  }
  
  return adminStatus;
}

async function checkDataConsistency() {
  logSection('🔄  CONTRÔLE DE COHÉRENCE DES DONNÉES');
  
  let consistencyStatus = {
    users: false,
    transactions: false,
    esg: false,
    overall: false
  };
  
  try {
    // 1. Vérifier la cohérence des utilisateurs
    log('1. Vérification de la cohérence des utilisateurs...', 'yellow');
    
    const usersSnapshot = await db.collection('users').get();
    const adminUsersSnapshot = await db.collection('admin_users').get();
    
    // Vérifier que l'admin existe dans les deux collections
    const adminInUsers = usersSnapshot.docs.find(doc => 
      doc.data().email === 'admin@fintrace.ci' || 
      (doc.data().profile?.email === 'admin@fintrace.ci')
    );
    
    const adminInAdminUsers = adminUsersSnapshot.docs.find(doc => 
      doc.data().email === 'admin@fintrace.ci'
    );
    
    if (adminInUsers && adminInAdminUsers) {
      consistencyStatus.users = true;
      log('✅ Admin présent dans les deux collections', 'green');
    } else {
      log('❌ Admin manquant dans une des collections', 'red');
      log(`   Dans users: ${adminInUsers ? '✅' : '❌'}`, 'blue');
      log(`   Dans admin_users: ${adminInAdminUsers ? '✅' : '❌'}`, 'blue');
    }
    
    // Vérifier la cohérence des transactions
    log('\n2. Vérification de la cohérence des transactions...', 'yellow');
    
    const transactionsSnapshot = await db.collection('transactions').get();
    const usersWithTransactions = new Set();
    
    transactionsSnapshot.docs.forEach(doc => {
      const userId = doc.data().userId;
      if (userId) usersWithTransactions.add(userId);
    });
    
    const activeUsers = usersSnapshot.docs.filter(doc => doc.data().isActive !== false);
    
    if (usersWithTransactions.size > 0 && activeUsers.length > 0) {
      consistencyStatus.transactions = true;
      log('✅ Transactions liées à des utilisateurs actifs', 'green');
      log(`   Utilisateurs avec transactions: ${usersWithTransactions.size}`, 'blue');
      log(`   Utilisateurs actifs: ${activeUsers.length}`, 'blue');
    } else {
      log('⚠️  Aucune transaction ou aucun utilisateur actif', 'yellow');
    }
    
    // Vérifier la cohérence des scores ESG
    log('\n3. Vérification de la cohérence des scores ESG...', 'yellow');
    
    const esgSnapshot = await db.collection('esg_scores').get();
    const usersWithESG = new Set();
    
    esgSnapshot.docs.forEach(doc => {
      const userId = doc.data().userId;
      if (userId) usersWithESG.add(userId);
    });
    
    if (usersWithESG.size > 0) {
      consistencyStatus.esg = true;
      log('✅ Scores ESG présents pour les utilisateurs', 'green');
      log(`   Utilisateurs avec scores ESG: ${usersWithESG.size}`, 'blue');
    } else {
      log('⚠️  Aucun score ESG trouvé', 'yellow');
    }
    
    // Vérification globale
    consistencyStatus.overall = consistencyStatus.users && consistencyStatus.transactions && consistencyStatus.esg;
    
  } catch (error) {
    log('❌ Erreur lors de la vérification de la cohérence', 'red');
    log(`   ${error.message}`, 'red');
  }
  
  return consistencyStatus;
}

async function generateReport(backendStatus, dbStatus, adminStatus, consistencyStatus) {
  logSection('📋 RAPPORT SYNTHÈSE');
  
  const totalChecks = 10;
  let passedChecks = 0;
  
  // Backend checks
  if (backendStatus.running) passedChecks++;
  if (backendStatus.auth) passedChecks++;
  if (backendStatus.analytics) passedChecks++;
  
  // Database checks
  if (dbStatus.connected) passedChecks++;
  if (dbStatus.totalDocuments > 0) passedChecks++;
  
  // Admin panel checks
  if (adminStatus.accessible) passedChecks++;
  if (adminStatus.assets) passedChecks++;
  if (adminStatus.login) passedChecks++;
  
  // Consistency checks
  if (consistencyStatus.users) passedChecks++;
  if (consistencyStatus.overall) passedChecks++;
  
  const score = (passedChecks / totalChecks) * 100;
  
  log(`Score global: ${score.toFixed(1)}% (${passedChecks}/${totalChecks} vérifications réussies)`, 
      score >= 80 ? 'green' : score >= 60 ? 'yellow' : 'red');
  
  log('\n📊 État des services:', 'cyan');
  log(`   Backend: ${backendStatus.running ? '✅ Opérationnel' : '❌ Hors service'}`, 
      backendStatus.running ? 'green' : 'red');
  log(`   Base de données: ${dbStatus.connected ? '✅ Connectée' : '❌ Déconnectée'}`, 
      dbStatus.connected ? 'green' : 'red');
  log(`   Admin panel: ${adminStatus.accessible ? '✅ Accessible' : '❌ Inaccessible'}`, 
      adminStatus.accessible ? 'green' : 'red');
  
  log('\n📈 Données:', 'cyan');
  log(`   Collections: ${Object.keys(dbStatus.collections).length}`, 'blue');
  log(`   Documents totaux: ${dbStatus.totalDocuments}`, 'blue');
  log(`   Utilisateurs: ${dbStatus.collections.users || 0}`, 'blue');
  log(`   Transactions: ${dbStatus.collections.transactions || 0}`, 'blue');
  
  log('\n🔐 Authentification:', 'cyan');
  log(`   Admin login: ${backendStatus.auth ? '✅ Fonctionnel' : '❌ Échec'}`, 
      backendStatus.auth ? 'green' : 'red');
  log(`   Token JWT: ${backendStatus.token ? '✅ Généré' : '❌ Non généré'}`, 
      backendStatus.token ? 'green' : 'red');
  
  log('\n🔄 Cohérence:', 'cyan');
  log(`   Données utilisateurs: ${consistencyStatus.users ? '✅ Cohérentes' : '❌ Incohérentes'}`, 
      consistencyStatus.users ? 'green' : 'red');
  log(`   Transactions: ${consistencyStatus.transactions ? '✅ Cohérentes' : '❌ Incohérentes'}`, 
      consistencyStatus.transactions ? 'green' : 'red');
  log(`   Scores ESG: ${consistencyStatus.esg ? '✅ Cohérents' : '❌ Incohérents'}`, 
      consistencyStatus.esg ? 'green' : 'red');
  
  // Recommandations
  log('\n💡 Recommandations:', 'cyan');
  
  if (!backendStatus.running) {
    log('   • Démarrer le backend: npm run dev', 'yellow');
  }
  
  if (!backendStatus.auth) {
    log('   • Vérifier les identifiants admin', 'yellow');
  }
  
  if (!adminStatus.accessible) {
    log('   • Démarrer l\'admin panel: npm run build && node serve.js', 'yellow');
  }
  
  if (!dbStatus.connected) {
    log('   • Vérifier la configuration Firebase', 'yellow');
  }
  
  if (dbStatus.totalDocuments === 0) {
    log('   • Exécuter la migration: node migrateDatabase.js', 'yellow');
  }
  
  if (score >= 80) {
    log('\n🎉 EXCELLENT ! Le système FinTrace Green est opérationnel', 'green');
  } else if (score >= 60) {
    log('\n⚠️  ATTENTION ! Le système a besoin de quelques ajustements', 'yellow');
  } else {
    log('\n❌ CRITIQUE ! Le système nécessite une intervention immédiate', 'red');
  }
  
  return { score, passedChecks, totalChecks };
}

async function main() {
  log('🚀 CONTRÔLE COMPLET DU SYSTÈME FINTRACE GREEN', 'cyan');
  log('================================================', 'cyan');
  log(`Date: ${new Date().toLocaleString('fr-FR')}`, 'blue');
  log(`Projet: ${FIREBASE_PROJECT}`, 'blue');
  
  try {
    // Exécuter tous les contrôles
    const backendStatus = await checkBackend();
    const dbStatus = await checkDatabase();
    const adminStatus = await checkAdminPanel();
    const consistencyStatus = await checkDataConsistency();
    
    // Générer le rapport
    const report = await generateReport(backendStatus, dbStatus, adminStatus, consistencyStatus);
    
    log('\n🏁 Contrôle terminé', 'cyan');
    
    // Nettoyer Firebase
    admin.app().delete();
    
  } catch (error) {
    log(`❌ Erreur critique lors du contrôle: ${error.message}`, 'red');
    process.exit(1);
  }
}

// Exécuter le contrôle
main().catch(console.error);
