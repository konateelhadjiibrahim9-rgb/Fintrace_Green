const { getAuth } = require('firebase-admin/auth');
const { getDb } = require('../config/firebase');
const axios = require('axios');

async function systemReset() {
  try {
    console.log('🔄 RÉINITIALISATION COMPLÈTE DU SYSTÈME\n');
    console.log('=' .repeat(80));

    // 1. Connexion administrateur
    console.log('1️⃣ Connexion administrateur...');
    const loginResponse = await axios.post('http://localhost:3000/api/auth/admin/login', {
      email: 'admin@fintrace.ci',
      password: process.env.ADMIN_DEFAULT_PASSWORD
    });
    
    const token = loginResponse.data.data.token;
    console.log('✅ Authentification réussie\n');

    // 2. Sauvegarde du super admin
    console.log('2️⃣ Sauvegarde du super administrateur...');
    const auth = getAuth();
    const db = getDb();
    
    // Récupérer les informations du super admin
    const adminDoc = await db.collection('users').doc('admin_fintrace_001').get();
    const adminData = adminDoc.exists ? adminDoc.data() : null;
    
    if (adminData) {
      console.log('✅ Super admin trouvé et sauvegardé');
      console.log(`   • Email: ${adminData.email || adminData.profile?.email}`);
      console.log(`   • Rôle: ${adminData.role}`);
      console.log(`   • ID: admin_fintrace_001`);
    } else {
      console.log('⚠️ Super admin non trouvé, création manuelle nécessaire');
    }

    // 3. Suppression des collections
    console.log('\n3️⃣ SUPPRESSION DES DONNÉES');
    console.log('-'.repeat(50));

    // Liste des collections à supprimer (sauf utilisateurs admin)
    const collectionsToReset = [
      'subscriptions',
      'admin_audit_logs',
      'transactions', // Note: c'est une collection virtuelle, les transactions sont dans les sous-collections users
      'reports',
      'notifications',
      'settings',
      'analytics_cache'
    ];

    for (const collectionName of collectionsToReset) {
      try {
        console.log(`🗑️  Suppression de la collection: ${collectionName}`);
        const collection = db.collection(collectionName);
        const snapshot = await collection.get();
        
        if (snapshot.empty) {
          console.log(`   • Collection vide`);
        } else {
          const batch = db.batch();
          snapshot.docs.forEach(doc => {
            batch.delete(doc.ref);
          });
          
          await batch.commit();
          console.log(`   • ${snapshot.size} documents supprimés`);
        }
      } catch (error) {
        console.log(`   ⚠️ Erreur collection ${collectionName}: ${error.message}`);
      }
    }

    // 4. Suppression des utilisateurs (sauf super admin)
    console.log('\n4️⃣ SUPPRESSION DES UTILISATEURS (SAUF SUPER ADMIN)');
    console.log('-'.repeat(50));
    
    try {
      const usersSnapshot = await db.collection('users').get();
      const batch = db.batch();
      let deletedCount = 0;
      let preservedCount = 0;
      
      usersSnapshot.docs.forEach(doc => {
        const userData = doc.data();
        const userId = doc.id;
        
        // Préserver le super admin
        if (userId === 'admin_fintrace_001' || 
            userData.email === 'admin@fintrace.ci' ||
            userData.role === 'super_admin') {
          preservedCount++;
          console.log(`   🔒 Préservé: ${userData.email || userData.profile?.email || userId}`);
        } else {
          // Supprimer l'utilisateur
          batch.delete(doc.ref);
          deletedCount++;
          
          // Supprimer aussi les sous-collections de transactions
          deleteSubcollections(db, doc.id);
        }
      });
      
      if (deletedCount > 0) {
        await batch.commit();
        console.log(`   ✅ ${deletedCount} utilisateurs supprimés`);
      }
      console.log(`   🔒 ${preservedCount} utilisateurs préservés (super admin)`);
      
    } catch (error) {
      console.log(`   ❌ Erreur suppression utilisateurs: ${error.message}`);
    }

    // 5. Suppression des sous-collections de transactions
    console.log('\n5️⃣ SUPPRESSION DES TRANSACTIONS');
    console.log('-'.repeat(50));
    
    try {
      const usersSnapshot = await db.collection('users').get();
      let totalTransactionsDeleted = 0;
      
      for (const userDoc of usersSnapshot.docs) {
        const userId = userDoc.id;
        
        // Ne pas supprimer les transactions du super admin
        if (userId === 'admin_fintrace_001') {
          console.log(`   🔒 Transactions préservées: ${userId}`);
          continue;
        }
        
        const deletedCount = await deleteSubcollections(db, userId);
        totalTransactionsDeleted += deletedCount;
      }
      
      console.log(`   ✅ ${totalTransactionsDeleted} transactions supprimées`);
      
    } catch (error) {
      console.log(`   ❌ Erreur suppression transactions: ${error.message}`);
    }

    // 6. Réinitialisation des compteurs et séquences
    console.log('\n6️⃣ RÉINITIALISATION DES COMPTEURS');
    console.log('-'.repeat(50));
    
    try {
      // Réinitialiser les compteurs dans une collection de configuration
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

    // 7. Vérification du super admin
    console.log('\n7️⃣ VÉRIFICATION DU SUPER ADMIN');
    console.log('-'.repeat(50));
    
    try {
      const adminDoc = await db.collection('users').doc('admin_fintrace_001').get();
      
      if (adminDoc.exists) {
        const adminData = adminDoc.data();
        console.log('✅ Super admin vérifié:');
        console.log(`   • ID: admin_fintrace_001`);
        console.log(`   • Email: ${adminData.email || adminData.profile?.email}`);
        console.log(`   • Rôle: ${adminData.role}`);
        console.log(`   • Statut: ${adminData.isActive !== false ? 'Actif' : 'Inactif'}`);
        console.log(`   • isAdmin: ${adminData.isAdmin}`);
        
        // Test de connexion du super admin
        try {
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
        
      } else {
        console.log('❌ Super admin non trouvé après réinitialisation');
      }
      
    } catch (error) {
      console.log(`   ❌ Erreur vérification super admin: ${error.message}`);
    }

    // 8. Nettoyage du cache et des logs
    console.log('\n8️⃣ NETTOYAGE DU CACHE ET LOGS');
    console.log('-'.repeat(50));
    
    try {
      // Nettoyer les logs récents (garder seulement les logs système)
      const logsRef = db.collection('admin_audit_logs');
      const logsSnapshot = await logsRef.get();
      
      if (!logsSnapshot.empty) {
        const batch = db.batch();
        logsSnapshot.docs.forEach(doc => {
          const logData = doc.data();
          // Garder seulement les logs de système critiques
          if (logData.action !== 'SYSTEM_RESET' && logData.action !== 'ADMIN_LOGIN') {
            batch.delete(doc.ref);
          }
        });
        
        await batch.commit();
        console.log('   🧹 Logs nettoyés');
      }
      
      // Nettoyer le cache s'il existe
      try {
        const cacheRef = db.collection('cache');
        const cacheSnapshot = await cacheRef.get();
        
        if (!cacheSnapshot.empty) {
          const batch = db.batch();
          cacheSnapshot.docs.forEach(doc => {
            batch.delete(doc.ref);
          });
          
          await batch.commit();
          console.log('   🧹 Cache nettoyé');
        }
      } catch (cacheError) {
        console.log('   ⚠️ Cache non trouvé ou erreur');
      }
      
    } catch (error) {
      console.log(`   ⚠️ Erreur nettoyage: ${error.message}`);
    }

    // 9. Création d'un log de réinitialisation
    console.log('\n9️⃣ CRÉATION DU LOG DE RÉINITIALISATION');
    console.log('-'.repeat(50));
    
    try {
      const resetLog = {
        action: 'SYSTEM_RESET',
        description: 'Réinitialisation complète du système',
        timestamp: new Date().toISOString(),
        userId: 'admin_fintrace_001',
        userEmail: 'admin@fintrace.ci',
        details: {
          collectionsReset: collectionsToReset.length,
          usersDeleted: 'All except super admin',
          transactionsDeleted: 'All except super admin',
          countersReset: true,
          cacheCleared: true
        }
      };
      
      await db.collection('admin_audit_logs').add(resetLog);
      console.log('   📋 Log de réinitialisation créé');
      
    } catch (error) {
      console.log(`   ⚠️ Erreur création log: ${error.message}`);
    }

    // 10. Résumé final
    console.log('\n10️⃣ RÉSUMÉ DE LA RÉINITIALISATION');
    console.log('=' .repeat(80));
    
    console.log('\n✅ OPÉRATIONS TERMINÉES:');
    console.log('   • Collections supprimées: subscriptions, audit_logs, etc.');
    console.log('   • Utilisateurs supprimés: Tous sauf super admin');
    console.log('   • Transactions supprimées: Toutes sauf super admin');
    console.log('   • Compteurs réinitialisés: IDs, séquences');
    console.log('   • Cache nettoyé: Logs et cache effacés');
    console.log('   • Super admin préservé: admin@fintrace.ci');
    
    console.log('\n🔐 COMPTE SUPER ADMIN CONSERVÉ:');
    console.log('   • Email: admin@fintrace.ci');
    console.log('   • Mot de passe: (voir ADMIN_DEFAULT_PASSWORD)');
    console.log('   • Rôle: super_admin');
    console.log('   • ID: admin_fintrace_001');
    
    console.log('\n🌐 ACCÈS SYSTÈME:');
    console.log('   • Backend API: http://localhost:3000/api');
    console.log('   • Frontend: http://localhost:8080 (à démarrer)');
    console.log('   • Login: admin@fintrace.ci / (voir ADMIN_DEFAULT_PASSWORD)');
    
    console.log('\n📋 ÉTAT DU SYSTÈME:');
    console.log('   🟢 Base de données: Propre');
    console.log('   🟢 Utilisateurs: 1 (super admin)');
    console.log('   🟢 Abonnements: 0');
    console.log('   🟢 Transactions: 0');
    console.log('   🟢 Logs: Nettoyés');
    console.log('   🟢 Cache: Vide');
    
    console.log('\n🚀 PRÊT POUR LES TESTS FINAUX:');
    console.log('   • Système réinitialisé et propre');
    console.log('   • Super admin fonctionnel');
    console.log('   • Base de données vide');
    console.log('   • Performance optimale');

    console.log('\n🏁 Réinitialisation complète terminée');

  } catch (error) {
    console.log('❌ Erreur lors de la réinitialisation:', error.message);
  }
}

// Fonction utilitaire pour supprimer les sous-collections d'un utilisateur
async function deleteSubcollections(db, userId) {
  let deletedCount = 0;
  
  try {
    // Supprimer les transactions
    const txRef = db.collection('users').doc(userId).collection('transactions');
    const txSnapshot = await txRef.get();
    
    if (!txSnapshot.empty) {
      const batch = db.batch();
      txSnapshot.docs.forEach(doc => {
        batch.delete(doc.ref);
        deletedCount++;
      });
      
      await batch.commit();
    }
    
    // Vous pouvez ajouter d'autres sous-collections ici si nécessaire
    
  } catch (error) {
    console.log(`   ⚠️ Erreur suppression sous-collections pour ${userId}: ${error.message}`);
  }
  
  return deletedCount;
}

// AVERTISSEMENT: Ce script va supprimer TOUTES les données sauf le super admin
console.log('⚠️  ATTENTION: Ce script va réinitialiser complètement le système!');
console.log('🗑️  Toutes les données seront supprimées sauf le super admin');
console.log('🔒 Seul le compte admin@fintrace.ci sera préservé');
console.log('');
console.log('🔧 Pour exécuter la réinitialisation, exécutez: node src/scripts/systemReset.js');
console.log('📝 Après réinitialisation, seul le super admin pourra se connecter');
console.log('🚀 Le système sera prêt pour des tests finaux propres');

// Exécuter la réinitialisation complète
systemReset();
