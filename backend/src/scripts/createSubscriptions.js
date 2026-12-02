const admin = require('firebase-admin');

// Initialiser Firebase Admin SDK
const serviceAccount = require('../../serviceAccountKey.json');

if (!admin.apps.length) {
  admin.initializeApp({
    credential: admin.credential.cert(serviceAccount),
    projectId: serviceAccount.project_id
  });
}

const db = admin.firestore();

async function createSubscriptions() {
  try {
    console.log('🔧 Création des abonnements pour les utilisateurs...\n');

    // Récupérer tous les utilisateurs standards
    const usersSnapshot = await db.collection('users').get();
    const allUsers = usersSnapshot.docs.map(doc => ({ uid: doc.id, ...doc.data() }));
    
    // Filtrer les utilisateurs standards
    const standardUsers = allUsers.filter(user => 
      user.isAdmin !== true && 
      user.role !== 'admin' && 
      user.role !== 'super_admin' &&
      user.role !== 'superadmin' &&
      user.segmentation?.segment !== 'admin'
    );

    console.log(`📊 ${standardUsers.length} utilisateurs standards trouvés`);

    // Nettoyer les anciens abonnements
    console.log('1️⃣ Nettoyage des anciens abonnements...');
    const existingSubsSnapshot = await db.collection('subscriptions').get();
    const deletePromises = existingSubsSnapshot.docs.map(doc => doc.ref.delete());
    await Promise.all(deletePromises);
    console.log('✅ Anciens abonnements supprimés\n');

    // Créer les abonnements basés sur les données utilisateurs
    console.log('2️⃣ Création des nouveaux abonnements...');
    let createdCount = 0;
    let totalRevenue = 0;

    for (const user of standardUsers) {
      const subscriptionData = user.subscription || {};
      const plan = subscriptionData.plan || 'basic';
      const status = subscriptionData.status || 'active';
      const tier = plan === 'premium' ? 'Premium' : 'Basic';
      
      // Calculer le prix et la date de fin
      let price = 0;
      let endDate = null;
      
      if (plan === 'premium') {
        price = 3000; // 3000 XOF par mois
        // Calculer une date de fin dans 30 jours
        endDate = new Date();
        endDate.setDate(endDate.getDate() + 30);
      } else {
        price = 0;
        // Pas de date de fin pour les abonnements basic
        endDate = null;
      }

      const subscription = {
        userId: user.uid,
        tier: tier,
        status: status,
        price: price,
        currency: 'XOF',
        startDate: new Date().toISOString(),
        endDate: endDate ? endDate.toISOString() : null,
        trialEndDate: status === 'trial' ? 
          (endDate ? endDate.toISOString() : null) : null,
        paymentMethod: 'system',
        autoRenew: plan === 'premium',
        features: plan === 'premium' ? {
          aiAnalytics: true,
          advancedReports: true,
          unlimitedExport: true,
          prioritySupport: true,
          partnerOffers: true,
          customCategories: true,
          multiCurrency: true,
        } : {
          basicAnalytics: true,
          limitedExport: true,
          standardSupport: true,
        },
        createdBySystem: true,
        createdAt: new Date().toISOString(),
        updatedAt: new Date().toISOString(),
      };

      try {
        const docRef = await db.collection('subscriptions').add(subscription);
        console.log(`   ✅ Abonnement créé: ${user.profile?.firstName || user.email} - ${tier} (${status})`);
        createdCount++;
        
        if (status === 'active' && price > 0) {
          totalRevenue += price;
        }
      } catch (error) {
        console.log(`   ❌ Erreur création abonnement pour ${user.uid}: ${error.message}`);
      }
    }

    console.log(`\n📊 Résultat de la création:`);
    console.log(`   • Abonnements créés: ${createdCount}`);
    console.log(`   • Revenus mensuels: ${totalRevenue.toLocaleString('fr-FR')} XOF`);

    // Créer les statistiques
    console.log('\n3️⃣ Création des statistiques...');
    const statsSnapshot = await db.collection('subscriptions').get();
    const subscriptions = statsSnapshot.docs.map(doc => ({ id: doc.id, ...doc.data() }));

    const stats = {
      total: subscriptions.length,
      active: subscriptions.filter(s => s.status === 'active').length,
      trial: subscriptions.filter(s => s.status === 'trial').length,
      cancelled: subscriptions.filter(s => s.status === 'cancelled').length,
      expired: subscriptions.filter(s => s.status === 'expired').length,
      revenue: subscriptions.filter(s => s.status === 'active' && s.price > 0)
        .reduce((sum, s) => sum + s.price, 0)
    };

    console.log('   📈 Statistiques calculées:');
    console.log(`      • Total: ${stats.total}`);
    console.log(`      • Actifs: ${stats.active}`);
    console.log(`      • En essai: ${stats.trial}`);
    console.log(`      • Annulés: ${stats.cancelled}`);
    console.log(`      • Expirés: ${stats.expired}`);
    console.log(`      • Revenus: ${stats.revenue.toLocaleString('fr-FR')} XOF`);

    console.log('\n🌐 Test de l\'API...');
    
    // Tester l'API
    try {
      const axios = require('axios');
      
      // Login admin
      const loginResponse = await axios.post('http://localhost:3000/api/auth/admin/login', {
        email: 'admin@fintrace.ci',
        password: process.env.ADMIN_DEFAULT_PASSWORD
      });
      
      const token = loginResponse.data.data.token;
      
      // Tester les abonnements
      const subsResponse = await axios.get('http://localhost:3000/api/subscriptions', {
        headers: { 'Authorization': `Bearer ${token}` },
        params: { page: 1, limit: 20 }
      });
      
      const apiSubs = subsResponse.data.data.subscriptions || [];
      console.log(`   ✅ API retourne: ${apiSubs.length} abonnements`);
      
      // Tester les statistiques
      const statsResponse = await axios.get('http://localhost:3000/api/subscriptions/stats', {
        headers: { 'Authorization': `Bearer ${token}` }
      });
      
      const apiStats = statsResponse.data.data || {};
      console.log(`   ✅ Stats API: ${JSON.stringify(apiStats)}`);
      
      if (apiSubs.length > 0) {
        console.log('🎉 API Abonnements fonctionne parfaitement !');
        console.log(`   • URL: http://localhost:8080/subscriptions`);
        console.log(`   • Login: admin@fintrace.ci / (voir ADMIN_DEFAULT_PASSWORD)`);
      } else {
        console.log('❌ API Abonnements ne retourne aucune donnée');
      }
      
    } catch (apiError) {
      console.log(`   ❌ Erreur API: ${apiError.message}`);
    }

    console.log('\n🎉 Création des abonnements terminée !');

  } catch (error) {
    console.log('❌ Erreur générale:', error.message);
  }
}

createSubscriptions();
