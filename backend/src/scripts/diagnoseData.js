const admin = require('firebase-admin');
const { getDb } = require('../config/firebase');

async function diagnoseData() {
  try {
    console.log('🔍 DIAGNOSTIC DES DONNÉES FINTRACE\n');
    console.log('=' .repeat(70));
    
    const db = getDb();
    
    // 1. Récupérer tous les utilisateurs
    console.log('\n📊 1. ANALYSE DES UTILISATEURS\n');
    const usersSnapshot = await db.collection('users').get();
    const allUsers = usersSnapshot.docs.map(doc => ({ uid: doc.id, ...doc.data() }));
    
    console.log(`   Total brut dans Firestore: ${allUsers.length}`);
    
    // Filtrer les admins
    const standardUsers = allUsers.filter(user => 
      user.isAdmin !== true && 
      user.role !== 'admin' && 
      user.role !== 'super_admin' &&
      user.role !== 'superadmin' &&
      user.segmentation?.segment !== 'admin'
    );
    
    const adminUsers = allUsers.filter(user => 
      user.isAdmin === true || 
      user.role === 'admin' || 
      user.role === 'super_admin' ||
      user.role === 'superadmin' ||
      user.segmentation?.segment === 'admin'
    );
    
    console.log(`   Utilisateurs standards (non-admin): ${standardUsers.length}`);
    console.log(`   Administrateurs: ${adminUsers.length}`);
    
    // Détails des utilisateurs standards
    console.log('\n   📋 Liste des utilisateurs standards:');
    standardUsers.forEach((user, index) => {
      console.log(`   ${index + 1}. ${user.displayName || user.email || user.uid}`);
      console.log(`      - UID: ${user.uid}`);
      console.log(`      - Email: ${user.email || 'N/A'}`);
      console.log(`      - isActive: ${user.isActive}`);
      console.log(`      - Role: ${user.role || 'N/A'}`);
      console.log(`      - Created: ${user.createdAt ? new Date(user.createdAt.toDate ? user.createdAt.toDate() : user.createdAt).toLocaleDateString() : 'N/A'}`);
    });
    
    // Détails des admins
    console.log('\n   👑 Liste des administrateurs:');
    adminUsers.forEach((user, index) => {
      console.log(`   ${index + 1}. ${user.displayName || user.email || user.uid}`);
      console.log(`      - UID: ${user.uid}`);
      console.log(`      - Email: ${user.email || 'N/A'}`);
      console.log(`      - Role: ${user.role || 'N/A'}`);
    });
    
    // 2. Récupérer tous les abonnements
    console.log('\n\n📊 2. ANALYSE DES ABONNEMENTS\n');
    const subsSnapshot = await db.collection('subscriptions').get();
    const subscriptions = subsSnapshot.docs.map(doc => ({ id: doc.id, ...doc.data() }));
    
    console.log(`   Total abonnements dans Firestore: ${subscriptions.length}`);
    
    // Compter par statut
    const statusCounts = {};
    const tierCounts = {};
    const orphanSubs = [];
    const validSubs = [];
    
    for (const sub of subscriptions) {
      // Compter par statut
      statusCounts[sub.status] = (statusCounts[sub.status] || 0) + 1;
      
      // Compter par tier
      tierCounts[sub.tier] = (tierCounts[sub.tier] || 0) + 1;
      
      // Vérifier si l'utilisateur existe
      const userExists = allUsers.some(u => u.uid === sub.userId);
      if (!userExists) {
        orphanSubs.push(sub);
      } else {
        validSubs.push(sub);
      }
    }
    
    console.log('\n   📊 Par statut:');
    Object.entries(statusCounts).forEach(([status, count]) => {
      console.log(`      - ${status}: ${count}`);
    });
    
    console.log('\n   📊 Par tier:');
    Object.entries(tierCounts).forEach(([tier, count]) => {
      console.log(`      - ${tier}: ${count}`);
    });
    
    console.log(`\n   ⚠️ Abonnements orphelins (sans utilisateur): ${orphanSubs.length}`);
    if (orphanSubs.length > 0) {
      console.log('   Liste des abonnements orphelins:');
      orphanSubs.forEach((sub, index) => {
        console.log(`      ${index + 1}. ID: ${sub.id}, UserID: ${sub.userId}, Status: ${sub.status}`);
      });
    }
    
    console.log(`\n   ✅ Abonnements valides (avec utilisateur): ${validSubs.length}`);
    
    // 3. Récupérer les compteurs actuels
    console.log('\n\n📊 3. ANALYSE DES COMPTEURS CACHÉS\n');
    const countersDoc = await db.collection('counters').doc('current').get();
    
    if (countersDoc.exists) {
      const counters = countersDoc.data();
      console.log('   Compteurs trouvés:');
      console.log(`      - Users total: ${counters.users?.total || 0}`);
      console.log(`      - Users active: ${counters.users?.active || 0}`);
      console.log(`      - Subscriptions total: ${counters.subscriptions?.total || 0}`);
      console.log(`      - Subscriptions active: ${counters.subscriptions?.active || 0}`);
      console.log(`      - Last updated: ${counters.system?.lastRecalculation || 'N/A'}`);
      console.log(`      - Calculation method: ${counters.users?.calculationMethod || 'N/A'}`);
    } else {
      console.log('   ⚠️ Aucun compteur trouvé dans la collection counters');
    }
    
    // 4. Vérifier les transactions
    console.log('\n\n📊 4. ANALYSE DES TRANSACTIONS\n');
    let totalTransactions = 0;
    let usersWithTransactions = 0;
    
    for (const user of standardUsers) {
      try {
        const txSnapshot = await db.collection('users').doc(user.uid).collection('transactions').get();
        const count = txSnapshot.docs.length;
        if (count > 0) {
          totalTransactions += count;
          usersWithTransactions++;
          console.log(`   ${user.displayName || user.email}: ${count} transactions`);
        }
      } catch (error) {
        console.log(`   ⚠️ Erreur pour ${user.uid}: ${error.message}`);
      }
    }
    
    console.log(`\n   Total transactions: ${totalTransactions}`);
    console.log(`   Utilisateurs avec transactions: ${usersWithTransactions}`);
    
    // 5. Résumé des incohérences
    console.log('\n\n⚠️ 5. RÉSUMÉ DES INCOHÉRENCES\n');
    
    if (countersDoc.exists) {
      const counters = countersDoc.data();
      
      if (counters.users?.total !== standardUsers.length) {
        console.log(`   ❌ Utilisateurs: Compteurs=${counters.users?.total}, Réel=${standardUsers.length}`);
      } else {
        console.log(`   ✅ Utilisateurs: ${standardUsers.length} (cohérent)`);
      }
      
      if (counters.subscriptions?.total !== subscriptions.length) {
        console.log(`   ❌ Abonnements: Compteurs=${counters.subscriptions?.total}, Réel=${subscriptions.length}`);
      } else {
        console.log(`   ✅ Abonnements: ${subscriptions.length} (cohérent)`);
      }
    }
    
    console.log('\n' + '=' .repeat(70));
    console.log('\n💡 RECOMMANDATIONS:\n');
    console.log('   1. Réinitialiser les compteurs à zéro');
    console.log('   2. Recalculer automatiquement les compteurs');
    console.log('   3. Nettoyer les abonnements orphelins si nécessaire');
    console.log('\n   Commandes API disponibles:');
    console.log('   - POST /api/counters/reset    (réinitialiser à zéro)');
    console.log('   - POST /api/counters/recalculate (recalculer)');
    console.log('   - GET  /api/counters/status   (vérifier l\'état)');
    
  } catch (error) {
    console.error('\n❌ Erreur lors du diagnostic:', error.message);
    console.error(error.stack);
  }
}

// Exécuter le diagnostic
diagnoseData();
