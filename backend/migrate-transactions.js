const admin = require('firebase-admin');
const serviceAccount = require('./serviceAccountKey.json');

/**
 * Script de migration pour corriger la classification des transactions existantes
 * Applique la nouvelle logique de mappage aux données Firestore
 */

// Initialiser Firebase Admin
admin.initializeApp({
  credential: admin.credential.cert(serviceAccount),
  projectId: 'fintracegreen-e803a'
});

const db = admin.firestore();

async function migrateTransactions() {
  console.log('🚀 Début de la migration des transactions...\n');

  let totalProcessed = 0;
  let totalUpdated = 0;
  let totalErrors = 0;

  try {
    // Récupérer tous les utilisateurs
    console.log('📥 Récupération des utilisateurs...');
    const usersSnapshot = await db.collection('users').get();
    const totalUsers = usersSnapshot.size;
    console.log(`   - ${totalUsers} utilisateurs trouvés\n`);

    // Traiter chaque utilisateur
    for (const userDoc of usersSnapshot.docs) {
      const userId = userDoc.id;
      console.log(`👤 Traitement utilisateur ${userId}...`);

      // Migrer les transactions bancaires
      try {
        const bankTxSnapshot = await db.collection('users').doc(userId).collection('transactions').get();
        
        for (const txDoc of bankTxSnapshot.docs) {
          totalProcessed++;
          const data = txDoc.data();
          let needsUpdate = false;
          const updates = {};

          // Vérifier et corriger le champ type
          if (!data.type || data.type === 'undefined' || data.type === '') {
            updates.type = 'expense'; // Type par défaut
            needsUpdate = true;
          }

          // Vérifier et corriger le champ title
          if (!data.title || data.title === 'undefined' || data.title === '') {
            updates.title = data.description || 'Transaction bancaire';
            needsUpdate = true;
          }

          // Vérifier et corriger le champ category
          if (!data.category || data.category === 'undefined' || data.category === '') {
            updates.category = 'Autre';
            needsUpdate = true;
          }

          // Vérifier et corriger le champ source
          if (!data.source || data.source === 'undefined' || data.source === '') {
            updates.source = 'bank';
            needsUpdate = true;
          }

          // Appliquer les mises à jour si nécessaire
          if (needsUpdate) {
            await txDoc.ref.update(updates);
            totalUpdated++;
            console.log(`   ✅ Transaction bancaire ${txDoc.id} mise à jour`);
          }
        }

        console.log(`   - ${bankTxSnapshot.size} transactions bancaires traitées`);
      } catch (error) {
        console.error(`   ❌ Erreur transactions bancaires: ${error.message}`);
        totalErrors++;
      }

      // Migrer les transactions Mobile Money
      try {
        const mmTxSnapshot = await db.collection('users').doc(userId).collection('mobileMoneyTransactions').get();
        
        for (const mmDoc of mmTxSnapshot.docs) {
          totalProcessed++;
          const data = mmDoc.data();
          let needsUpdate = false;
          const updates = {};

          // Mapper transactionType vers type standardisé
          let txType = data.type;
          let needsTypeUpdate = false;

          // Si le type est manquant ou invalide, le recalculer
          if (!txType || txType === 'undefined' || txType === '' || 
              !['income', 'expense', 'transfer'].includes(txType)) {
            if (data.transactionType === 'deposit' || data.transactionType === 'income' || txType === 'deposit') {
              txType = 'income';
            } else if (data.transactionType === 'transfer' || txType === 'transfer') {
              txType = 'transfer';
            } else {
              txType = 'expense';
            }
            needsTypeUpdate = true;
          }

          if (needsTypeUpdate) {
            updates.type = txType;
            needsUpdate = true;
          }

          // Vérifier et corriger le champ title
          if (!data.title || data.title === 'undefined' || data.title === '') {
            updates.title = data.description || 'Transaction Mobile Money';
            needsUpdate = true;
          }

          // Vérifier et corriger le champ category
          if (!data.category || data.category === 'undefined' || data.category === '') {
            updates.category = 'Mobile Money';
            needsUpdate = true;
          }

          // Vérifier et corriger le champ source
          if (!data.source || data.source === 'undefined' || data.source === '') {
            updates.source = data.provider || 'mobile_money';
            needsUpdate = true;
          }

          // Appliquer les mises à jour si nécessaire
          if (needsUpdate) {
            await mmDoc.ref.update(updates);
            totalUpdated++;
            console.log(`   ✅ Transaction Mobile Money ${mmDoc.id} mise à jour`);
          }
        }

        console.log(`   - ${mmTxSnapshot.size} transactions Mobile Money traitées\n`);
      } catch (error) {
        console.error(`   ❌ Erreur transactions Mobile Money: ${error.message}`);
        totalErrors++;
      }
    }

    console.log('\n🎉 Migration terminée!');
    console.log('\n📊 Résumé:');
    console.log(`   - Utilisateurs traités: ${totalUsers}`);
    console.log(`   - Transactions traitées: ${totalProcessed}`);
    console.log(`   - Transactions mises à jour: ${totalUpdated}`);
    console.log(`   - Erreurs: ${totalErrors}`);

  } catch (error) {
    console.error('❌ Erreur lors de la migration:', error);
    process.exit(1);
  }
}

// Exécuter la migration
migrateTransactions()
  .then(() => process.exit(0))
  .catch((error) => {
    console.error('❌ Erreur:', error);
    process.exit(1);
  });
