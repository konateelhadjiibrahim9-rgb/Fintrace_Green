const admin = require('firebase-admin');
const serviceAccount = require('./serviceAccountKey.json');

/**
 * Script de vérification pour valider la cohérence des transactions après migration
 * Vérifie que toutes les transactions ont les champs requis correctement définis
 */

// Initialiser Firebase Admin
admin.initializeApp({
  credential: admin.credential.cert(serviceAccount),
  projectId: 'fintracegreen-e803a'
});

const db = admin.firestore();

async function verifyMigration() {
  console.log('🔍 Vérification de la cohérence des transactions après migration...\n');

  let totalTransactions = 0;
  let validTransactions = 0;
  let invalidTransactions = 0;
  const issues = [];

  try {
    // Récupérer tous les utilisateurs
    console.log('📥 Récupération des utilisateurs...');
    const usersSnapshot = await db.collection('users').get();
    const totalUsers = usersSnapshot.size;
    console.log(`   - ${totalUsers} utilisateurs trouvés\n`);

    // Traiter chaque utilisateur
    for (const userDoc of usersSnapshot.docs) {
      const userId = userDoc.id;

      // Vérifier les transactions bancaires
      try {
        const bankTxSnapshot = await db.collection('users').doc(userId).collection('transactions').get();
        
        for (const txDoc of bankTxSnapshot.docs) {
          totalTransactions++;
          const data = txDoc.data();
          const txIssues = [];

          // Vérifier le champ type
          if (!data.type || data.type === 'undefined' || data.type === '') {
            txIssues.push('type manquant ou invalide');
          } else if (!['income', 'expense', 'transfer'].includes(data.type)) {
            txIssues.push(`type invalide: ${data.type}`);
          }

          // Vérifier le champ title
          if (!data.title || data.title === 'undefined' || data.title === '') {
            txIssues.push('title manquant');
          }

          // Vérifier le champ category
          if (!data.category || data.category === 'undefined' || data.category === '') {
            txIssues.push('category manquante');
          }

          // Vérifier le champ source
          if (!data.source || data.source === 'undefined' || data.source === '') {
            txIssues.push('source manquante');
          }

          if (txIssues.length > 0) {
            invalidTransactions++;
            issues.push({
              userId,
              txId: txDoc.id,
              type: 'bank',
              issues: txIssues,
              data
            });
          } else {
            validTransactions++;
          }
        }
      } catch (error) {
        console.error(`   ❌ Erreur vérification transactions bancaires: ${error.message}`);
      }

      // Vérifier les transactions Mobile Money
      try {
        const mmTxSnapshot = await db.collection('users').doc(userId).collection('mobileMoneyTransactions').get();
        
        for (const mmDoc of mmTxSnapshot.docs) {
          totalTransactions++;
          const data = mmDoc.data();
          const txIssues = [];

          // Vérifier le champ type
          if (!data.type || data.type === 'undefined' || data.type === '') {
            txIssues.push('type manquant ou invalide');
          } else if (!['income', 'expense', 'transfer'].includes(data.type)) {
            txIssues.push(`type invalide: ${data.type}`);
          }

          // Vérifier le champ title
          if (!data.title || data.title === 'undefined' || data.title === '') {
            txIssues.push('title manquant');
          }

          // Vérifier le champ category
          if (!data.category || data.category === 'undefined' || data.category === '') {
            txIssues.push('category manquante');
          }

          // Vérifier le champ source
          if (!data.source || data.source === 'undefined' || data.source === '') {
            txIssues.push('source manquante');
          }

          if (txIssues.length > 0) {
            invalidTransactions++;
            issues.push({
              userId,
              txId: mmDoc.id,
              type: 'mobileMoney',
              issues: txIssues,
              data
            });
          } else {
            validTransactions++;
          }
        }
      } catch (error) {
        console.error(`   ❌ Erreur vérification transactions Mobile Money: ${error.message}`);
      }
    }

    console.log('\n🎉 Vérification terminée!');
    console.log('\n📊 Résumé:');
    console.log(`   - Utilisateurs vérifiés: ${totalUsers}`);
    console.log(`   - Transactions totales: ${totalTransactions}`);
    console.log(`   - Transactions valides: ${validTransactions}`);
    console.log(`   - Transactions invalides: ${invalidTransactions}`);
    console.log(`   - Taux de validité: ${((validTransactions / totalTransactions) * 100).toFixed(2)}%`);

    if (issues.length > 0) {
      console.log('\n⚠️ Problèmes détectés:');
      issues.slice(0, 10).forEach((issue, index) => {
        console.log(`\n   ${index + 1}. ${issue.type} - ${issue.txId}`);
        console.log(`      Utilisateur: ${issue.userId}`);
        console.log(`      Problèmes: ${issue.issues.join(', ')}`);
      });
      
      if (issues.length > 10) {
        console.log(`\n   ... et ${issues.length - 10} autres problèmes`);
      }
    } else {
      console.log('\n✅ Toutes les transactions sont correctement catégorisées!');
    }

  } catch (error) {
    console.error('❌ Erreur lors de la vérification:', error);
    process.exit(1);
  }
}

// Exécuter la vérification
verifyMigration()
  .then(() => process.exit(0))
  .catch((error) => {
    console.error('❌ Erreur:', error);
    process.exit(1);
  });
