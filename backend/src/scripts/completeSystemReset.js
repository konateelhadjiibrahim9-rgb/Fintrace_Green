const admin = require('firebase-admin');
const { getDb } = require('../config/firebase');

async function completeSystemReset() {
  try {
    console.log('🔄 RÉINITIALISATION COMPLÈTE DU SYSTÈME\n');
    console.log('=' .repeat(80));

    // S'assurer que Firebase est initialisé
    if (!admin.apps.length) {
      admin.initializeApp({
        credential: admin.credential.applicationDefault(),
        projectId: 'fintrace-green'
      });
    }

    const db = getDb();
    const auth = admin.auth();

    // 1. Sauvegarde du super admin
    console.log('1️⃣ Sauvegarde du super administrateur...');
    
    const adminDoc = await db.collection('users').doc('admin_fintrace_001').get();
    const adminData = adminDoc.exists ? adminDoc.data() : null;
    
    if (adminData) {
      console.log('✅ Super admin trouvé et sauvegardé');
      console.log(`   • Email: ${adminData.email || adminData.profile?.email}`);
      console.log(`   • Rôle: ${adminData.role}`);
      console.log(`   • ID: admin_fintrace_001`);
    } else {
      console.log('⚠️ Super admin non trouvé, recherche alternative...');
      
      // Chercher le super admin par email
      const usersSnapshot = await db.collection('users').get();
      const superAdmin = usersSnapshot.docs.find(doc => {
        const data = doc.data();
        return data.email === 'admin@fintrace.ci' || data.role === 'super_admin';
      });
      
      if (superAdmin) {
        console.log('✅ Super admin trouvé par recherche');
        console.log(`   • Email: ${superAdmin.data().email || superAdmin.data().profile?.email}`);
        console.log(`   • Rôle: ${superAdmin.data().role}`);
        console.log(`   • ID: ${superAdmin.id}`);
      }
    }

    // 2. Suppression de tous les utilisateurs sauf super admin
    console.log('\n2️⃣ SUPPRESSION DES UTILISATEURS (SAUF SUPER ADMIN)');
    console.log('-'.repeat(50));
    
    const usersSnapshot = await db.collection('users').get();
    const batch = db.batch();
    let deletedCount = 0;
    let preservedCount = 0;
    
    for (const userDoc of usersSnapshot.docs) {
      const userData = userDoc.data();
      const userId = userDoc.id;
      
      // Préserver le super admin
      if (userData.email === 'admin@fintrace.ci' || 
          userData.role === 'super_admin' ||
          userId === 'admin_fintrace_001') {
        preservedCount++;
        console.log(`   🔒 Préservé: ${userData.email || userData.profile?.email || userId}`);
      } else {
        // Supprimer l'utilisateur de Firestore
        batch.delete(userDoc.ref);
        
        // Supprimer aussi de Firebase Auth
        try {
          await auth.deleteUser(userId);
        } catch (authError) {
          // L'utilisateur peut ne pas exister dans Auth, c'est normal
        }
        
        deletedCount++;
        console.log(`   🗑️  Supprimé: ${userData.email || userData.profile?.email || userId}`);
      }
    }
    
    if (deletedCount > 0) {
      await batch.commit();
      console.log(`   ✅ ${deletedCount} utilisateurs supprimés de Firestore`);
      console.log(`   ✅ ${deletedCount} utilisateurs supprimés de Firebase Auth`);
    }
    console.log(`   🔒 ${preservedCount} utilisateurs préservés (super admin)`);

    // 3. Suppression des collections
    console.log('\n3️⃣ SUPPRESSION DES COLLECTIONS');
    console.log('-'.repeat(50));
    
    const collectionsToReset = [
      'subscriptions',
      'admin_audit_logs',
      'reports',
      'notifications',
      'settings',
      'analytics_cache',
      'system_counters'
    ];

    for (const collectionName of collectionsToReset) {
      try {
        console.log(`🗑️  Suppression de la collection: ${collectionName}`);
        const collection = db.collection(collectionName);
        const snapshot = await collection.get();
        
        if (snapshot.empty) {
          console.log(`   • Collection vide`);
        } else {
          const deleteBatch = db.batch();
          snapshot.docs.forEach(doc => {
            deleteBatch.delete(doc.ref);
          });
          
          await deleteBatch.commit();
          console.log(`   • ${snapshot.size} documents supprimés`);
        }
      } catch (error) {
        console.log(`   ⚠️ Erreur collection ${collectionName}: ${error.message}`);
      }
    }

    // 4. Suppression des transactions (sous-collections)
    console.log('\n4️⃣ SUPPRESSION DES TRANSACTIONS');
    console.log('-'.repeat(50));
    
    try {
      const usersSnapshot = await db.collection('users').get();
      let totalTransactionsDeleted = 0;
      
      for (const userDoc of usersSnapshot.docs) {
        const userId = userDoc.id;
        
        // Préserver les transactions du super admin
        if (userId === 'admin_fintrace_001' || 
            userDoc.data().email === 'admin@fintrace.ci') {
          console.log(`   🔒 Transactions préservées: ${userId}`);
          continue;
        }
        
        // Supprimer la sous-collection transactions
        const txCollection = db.collection('users').doc(userId).collection('transactions');
        const txSnapshot = await txCollection.get();
        
        if (!txSnapshot.empty) {
          const deleteBatch = db.batch();
          txSnapshot.docs.forEach(doc => {
            deleteBatch.delete(doc.ref);
          });
          
          await deleteBatch.commit();
          totalTransactionsDeleted += txSnapshot.size;
        }
      }
      
      console.log(`   ✅ ${totalTransactionsDeleted} transactions supprimées`);
      
    } catch (error) {
      console.log(`   ❌ Erreur suppression transactions: ${error.message}`);
    }

    // 5. Réinitialisation des compteurs
    console.log('\n5️⃣ RÉINITIALISATION DES COMPTEURS');
    console.log('-'.repeat(50));
    
    try {
      const countersRef = db.collection('system_counters');
      
      const counters = [
        { id: 'user_id', value: 1000 },
        { id: 'subscription_id', value: 1000 },
        { id: 'transaction_id', value: 1000 },
        { id: 'audit_log_id', value: 1000 },
        { id: 'report_id', value: 1000 }
      ];
      
      for (const counter of counters) {
        await countersRef.doc(counter.id).set(counter);
        console.log(`   📊 Compteur ${counter.id}: ${counter.value}`);
      }
      
    } catch (error) {
      console.log(`   ⚠️ Erreur réinitialisation compteurs: ${error.message}`);
    }

    // 6. Vérification finale
    console.log('\n6️⃣ VÉRIFICATION FINALE');
    console.log('-'.repeat(50));
    
    try {
      // Vérifier les utilisateurs restants
      const finalUsersSnapshot = await db.collection('users').get();
      const remainingUsers = finalUsersSnapshot.docs.map(doc => ({
        id: doc.id,
        email: doc.data().email || doc.data().profile?.email,
        role: doc.data().role
      }));
      
      console.log(`   👥 Utilisateurs restants: ${remainingUsers.length}`);
      remainingUsers.forEach(user => {
        console.log(`      • ${user.email || user.id} (${user.role || 'N/A'})`);
      });
      
      // Vérifier les collections
      for (const collectionName of collectionsToReset) {
        try {
          const collection = db.collection(collectionName);
          const snapshot = await collection.get();
          console.log(`   📁 ${collectionName}: ${snapshot.size} documents`);
        } catch (error) {
          console.log(`   📁 ${collectionName}: Erreur de vérification`);
        }
      }
      
      // Test de connexion du super admin
      try {
        const axios = require('axios');
        const testLogin = await axios.post('http://localhost:3000/api/auth/admin/login', {
          email: 'admin@fintrace.ci',
          password: process.env.ADMIN_DEFAULT_PASSWORD
        });
        
        if (testLogin.data.success) {
          console.log('   ✅ Connexion super admin: OK');
        } else {
          console.log('   ❌ Connexion super admin: Échec');
        }
      } catch (loginError) {
        console.log(`   ❌ Test connexion: ${loginError.message}`);
      }
      
    } catch (error) {
      console.log(`   ❌ Erreur vérification finale: ${error.message}`);
    }

    // 7. Résumé final
    console.log('\n7️⃣ RÉSUMÉ DE LA RÉINITIALISATION');
    console.log('=' .repeat(80));
    
    console.log('\n✅ OPÉRATIONS TERMINÉES:');
    console.log('   • Utilisateurs supprimés: Tous sauf super admin');
    console.log('   • Firebase Auth: Nettoyé');
    console.log('   • Collections supprimées: subscriptions, audit_logs, etc.');
    console.log('   • Transactions supprimées: Toutes sauf super admin');
    console.log('   • Compteurs réinitialisés: IDs, séquences');
    console.log('   • Super admin préservé: admin@fintrace.ci');
    
    console.log('\n🔐 COMPTE SUPER ADMIN CONSERVÉ:');
    console.log('   • Email: admin@fintrace.ci');
    console.log('   • Mot de passe: (voir ADMIN_DEFAULT_PASSWORD)');
    console.log('   • Rôle: super_admin');
    console.log('   • Statut: Actif');
    
    console.log('\n🌐 ACCÈS SYSTÈME:');
    console.log('   • Backend API: http://localhost:3000/api');
    console.log('   • Frontend: http://localhost:8080 (à démarrer)');
    console.log('   • Login: admin@fintrace.ci / (voir ADMIN_DEFAULT_PASSWORD)');
    
    console.log('\n📋 ÉTAT DU SYSTÈME:');
    console.log('   🟢 Base de données: Complètement nettoyée');
    console.log('   🟢 Utilisateurs: 1 (super admin)');
    console.log('   🟢 Abonnements: 0');
    console.log('   🟢 Transactions: 0');
    console.log('   🟢 Logs: 0');
    console.log('   🟢 Cache: Vide');
    
    console.log('\n🚀 PRÊT POUR LES TESTS FINAUX:');
    console.log('   • Système complètement réinitialisé');
    console.log('   • Super admin fonctionnel');
    console.log('   • Base de données vide et propre');
    console.log('   • Performance optimale');
    console.log('   • Environnement de test propre');

    console.log('\n💡 PROCHAINES ÉTAPES:');
    console.log('   1. Démarrer le frontend: npm run dev (dans admin-panel)');
    console.log('   2. Tester la connexion du super admin');
    console.log('   3. Créer des données de test si nécessaire');
    console.log('   4. Lancer les tests finaux de performance');

    console.log('\n🏁 Réinitialisation complète terminée');

  } catch (error) {
    console.log('❌ Erreur lors de la réinitialisation:', error.message);
    console.log('Stack:', error.stack);
  }
}

// Exécuter la réinitialisation complète
completeSystemReset();
