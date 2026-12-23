const admin = require('firebase-admin');
const logger = require('../utils/logger');

// Initialiser Firebase Admin SDK
const serviceAccount = require('../../serviceAccountKey.json');

if (!admin.apps.length) {
  admin.initializeApp({
    credential: admin.credential.cert(serviceAccount),
    projectId: serviceAccount.project_id
  });
}

const db = admin.firestore();

// Données de transactions variées
const testTransactions = [
  // Marie Konan - Freelance (transactions modestes)
  {
    uid: 'test_user_004',
    amount: 15000,
    type: 'payment',
    category: 'freelance',
    description: 'Projet web design',
    date: new Date('2024-03-10'),
    carbonFootprint: 2.3,
    esgScore: 65.2,
    status: 'completed'
  },
  {
    uid: 'test_user_004',
    amount: 8500,
    type: 'payment',
    category: 'freelance',
    description: 'Consultation UX',
    date: new Date('2024-03-05'),
    carbonFootprint: 1.1,
    esgScore: 65.2,
    status: 'completed'
  },
  {
    uid: 'test_user_004',
    amount: 22000,
    type: 'payment',
    category: 'freelance',
    description: 'Développement site vitrine',
    date: new Date('2024-02-28'),
    carbonFootprint: 3.4,
    esgScore: 65.2,
    status: 'completed'
  },
  {
    uid: 'test_user_004',
    amount: 5000,
    type: 'refund',
    category: 'freelance',
    description: 'Remboursement partiel',
    date: new Date('2024-02-20'),
    carbonFootprint: -0.5,
    esgScore: 65.2,
    status: 'completed'
  },
  {
    uid: 'test_user_004',
    amount: 18000,
    type: 'payment',
    category: 'freelance',
    description: 'Maintenance mensuelle',
    date: new Date('2024-03-15'),
    carbonFootprint: 2.8,
    esgScore: 65.2,
    status: 'pending'
  },

  // Yao Bamba - SME (transactions importantes)
  {
    uid: 'test_user_005',
    amount: 150000,
    type: 'payment',
    category: 'business',
    description: 'Fournitures bureau Q1',
    date: new Date('2024-03-01'),
    carbonFootprint: 12.5,
    esgScore: 78.9,
    status: 'completed'
  },
  {
    uid: 'test_user_005',
    amount: 250000,
    type: 'payment',
    category: 'business',
    description: 'Équipement informatique',
    date: new Date('2024-02-25'),
    carbonFootprint: 18.7,
    esgScore: 78.9,
    status: 'completed'
  },
  {
    uid: 'test_user_005',
    amount: 75000,
    type: 'payment',
    category: 'business',
    description: 'Services marketing',
    date: new Date('2024-03-08'),
    carbonFootprint: 5.2,
    esgScore: 78.9,
    status: 'completed'
  },
  {
    uid: 'test_user_005',
    amount: 320000,
    type: 'payment',
    category: 'business',
    description: 'Loyer bureau annuel',
    date: new Date('2024-03-12'),
    carbonFootprint: 25.3,
    esgScore: 78.9,
    status: 'completed'
  },
  {
    uid: 'test_user_005',
    amount: 180000,
    type: 'payment',
    category: 'business',
    description: 'Formation personnel',
    date: new Date('2024-03-14'),
    carbonFootprint: 8.9,
    esgScore: 78.9,
    status: 'pending'
  },

  // Aminata Touré - Senior (petites transactions)
  {
    uid: 'test_user_006',
    amount: 2500,
    type: 'payment',
    category: 'personal',
    description: 'Courses alimentaires',
    date: new Date('2024-03-12'),
    carbonFootprint: 0.8,
    esgScore: 42.1,
    status: 'completed'
  },
  {
    uid: 'test_user_006',
    amount: 1500,
    type: 'payment',
    category: 'personal',
    description: 'Pharmacie',
    date: new Date('2024-03-10'),
    carbonFootprint: 0.3,
    esgScore: 42.1,
    status: 'completed'
  },
  {
    uid: 'test_user_006',
    amount: 8000,
    type: 'payment',
    category: 'personal',
    description: 'Facture électricité',
    date: new Date('2024-03-05'),
    carbonFootprint: 2.1,
    esgScore: 42.1,
    status: 'completed'
  },

  // Kouadio Kouamé - Startup (transactions mixtes)
  {
    uid: 'test_user_007',
    amount: 45000,
    type: 'payment',
    category: 'startup',
    description: 'Hébergement serveurs',
    date: new Date('2024-03-11'),
    carbonFootprint: 3.2,
    esgScore: 55.5,
    status: 'completed'
  },
  {
    uid: 'test_user_007',
    amount: 25000,
    type: 'payment',
    category: 'startup',
    description: 'Licences logiciels',
    date: new Date('2024-03-08'),
    carbonFootprint: 1.8,
    esgScore: 55.5,
    status: 'completed'
  },
  {
    uid: 'test_user_007',
    amount: 120000,
    type: 'investment',
    category: 'startup',
    description: 'Levée de fonds seed',
    date: new Date('2024-03-01'),
    carbonFootprint: 0.5,
    esgScore: 55.5,
    status: 'completed'
  },

  // Fatoumata Diallo - Large Corp (grosses transactions)
  {
    uid: 'test_user_008',
    amount: 2500000,
    type: 'payment',
    category: 'corporate',
    description: 'Matières premières Q1',
    date: new Date('2024-03-05'),
    carbonFootprint: 45.7,
    esgScore: 85.3,
    status: 'completed'
  },
  {
    uid: 'test_user_008',
    amount: 1800000,
    type: 'payment',
    category: 'corporate',
    description: 'Salaires mois mars',
    date: new Date('2024-03-15'),
    carbonFootprint: 12.3,
    esgScore: 85.3,
    status: 'completed'
  },
  {
    uid: 'test_user_008',
    amount: 950000,
    type: 'payment',
    category: 'corporate',
    description: 'Logistique transport',
    date: new Date('2024-03-10'),
    carbonFootprint: 28.9,
    esgScore: 85.3,
    status: 'completed'
  },
  {
    uid: 'test_user_008',
    amount: 3200000,
    type: 'payment',
    category: 'corporate',
    description: 'Équipement industriel',
    date: new Date('2024-03-01'),
    carbonFootprint: 35.6,
    esgScore: 85.3,
    status: 'completed'
  },
  {
    uid: 'test_user_008',
    amount: 1500000,
    type: 'payment',
    category: 'corporate',
    description: 'Marketing campagne',
    date: new Date('2024-03-14'),
    carbonFootprint: 8.7,
    esgScore: 85.3,
    status: 'pending'
  },

  // Mohamed Sylla - Student (micro transactions)
  {
    uid: 'test_user_009',
    amount: 500,
    type: 'payment',
    category: 'personal',
    description: 'Transport bus',
    date: new Date('2024-03-15'),
    carbonFootprint: 0.1,
    esgScore: 38.7,
    status: 'completed'
  },
  {
    uid: 'test_user_009',
    amount: 1200,
    type: 'payment',
    category: 'personal',
    description: 'Restauration universitaire',
    date: new Date('2024-03-14'),
    carbonFootprint: 0.2,
    esgScore: 38.7,
    status: 'completed'
  },
  {
    uid: 'test_user_009',
    amount: 3500,
    type: 'payment',
    category: 'personal',
    description: 'Livres universitaires',
    date: new Date('2024-03-10'),
    carbonFootprint: 0.4,
    esgScore: 38.7,
    status: 'completed'
  },

  // Adama Konaté - Consultant (suspendu)
  {
    uid: 'test_user_010',
    amount: 45000,
    type: 'payment',
    category: 'consulting',
    description: 'Mission conseil stratégie',
    date: new Date('2024-02-15'),
    carbonFootprint: 2.8,
    esgScore: 59.8,
    status: 'completed'
  },
  {
    uid: 'test_user_010',
    amount: 67000,
    type: 'payment',
    category: 'consulting',
    description: 'Audit financier',
    date: new Date('2024-02-10'),
    carbonFootprint: 4.1,
    esgScore: 59.8,
    status: 'completed'
  },
  {
    uid: 'test_user_010',
    amount: 35000,
    type: 'payment',
    category: 'consulting',
    description: 'Formation équipe',
    date: new Date('2024-02-05'),
    carbonFootprint: 1.9,
    esgScore: 59.8,
    status: 'completed'
  },

  // Brahima Ouattara - Startup (expiré)
  {
    uid: 'test_user_011',
    amount: 85000,
    type: 'payment',
    category: 'startup',
    description: 'Développement application',
    date: new Date('2024-02-20'),
    carbonFootprint: 3.7,
    esgScore: 71.2,
    status: 'completed'
  },
  {
    uid: 'test_user_011',
    amount: 120000,
    type: 'investment',
    category: 'startup',
    description: 'Investissement angel',
    date: new Date('2024-02-15'),
    carbonFootprint: 0.8,
    esgScore: 71.2,
    status: 'completed'
  },
  {
    uid: 'test_user_011',
    amount: 55000,
    type: 'payment',
    category: 'startup',
    description: 'Marketing digital',
    date: new Date('2024-02-10'),
    carbonFootprint: 2.2,
    esgScore: 71.2,
    status: 'completed'
  },
  {
    uid: 'test_user_011',
    amount: 95000,
    type: 'payment',
    category: 'startup',
    description: 'Recherche développement',
    date: new Date('2024-02-05'),
    carbonFootprint: 3.1,
    esgScore: 71.2,
    status: 'completed'
  },

  // Awa Bamba - Family Manager
  {
    uid: 'test_user_012',
    amount: 15000,
    type: 'payment',
    category: 'family',
    description: 'Frais scolaires enfants',
    date: new Date('2024-03-10'),
    carbonFootprint: 1.2,
    esgScore: 68.9,
    status: 'completed'
  },
  {
    uid: 'test_user_012',
    amount: 25000,
    type: 'payment',
    category: 'family',
    description: 'Assurance santé famille',
    date: new Date('2024-03-05'),
    carbonFootprint: 0.8,
    esgScore: 68.9,
    status: 'completed'
  },
  {
    uid: 'test_user_012',
    amount: 35000,
    type: 'payment',
    category: 'family',
    description: 'Courses mensuelles',
    date: new Date('2024-03-12'),
    carbonFootprint: 2.5,
    esgScore: 68.9,
    status: 'completed'
  },
  {
    uid: 'test_user_012',
    amount: 18000,
    type: 'payment',
    category: 'family',
    description: 'Activités extrascolaires',
    date: new Date('2024-03-08'),
    carbonFootprint: 1.1,
    esgScore: 68.9,
    status: 'completed'
  },

  // Sékou Doumbia - Digital Nomad
  {
    uid: 'test_user_013',
    amount: 8500,
    type: 'payment',
    category: 'digital',
    description: 'Abonnement outils SaaS',
    date: new Date('2024-03-14'),
    carbonFootprint: 0.3,
    esgScore: 51.3,
    status: 'completed'
  },
  {
    uid: 'test_user_013',
    amount: 12000,
    type: 'payment',
    category: 'digital',
    description: 'Hébergement cloud',
    date: new Date('2024-03-10'),
    carbonFootprint: 0.7,
    esgScore: 51.3,
    status: 'completed'
  },
  {
    uid: 'test_user_013',
    amount: 15000,
    type: 'payment',
    category: 'digital',
    description: 'Marketing en ligne',
    date: new Date('2024-03-08'),
    carbonFootprint: 0.5,
    esgScore: 51.3,
    status: 'completed'
  },
  {
    uid: 'test_user_013',
    amount: 22000,
    type: 'payment',
    category: 'digital',
    description: 'Formation en ligne',
    date: new Date('2024-03-05'),
    carbonFootprint: 0.4,
    esgScore: 51.3,
    status: 'completed'
  }
];

async function createTestTransactions() {
  try {
    console.log('🔧 Création de transactions de test variées...\n');

    let createdCount = 0;
    let errorCount = 0;
    let totalAmount = 0;
    let totalCarbon = 0;

    // Regrouper les transactions par utilisateur pour les statistiques
    const transactionsByUser = {};
    
    for (let i = 0; i < testTransactions.length; i++) {
      const transaction = testTransactions[i];
      const transactionId = `txn_${Date.now()}_${String(i).padStart(3, '0')}`;
      
      try {
        // Créer dans Firestore
        const transactionDoc = {
          id: transactionId,
          uid: transaction.uid,
          amount: transaction.amount,
          type: transaction.type,
          category: transaction.category,
          description: transaction.description,
          date: transaction.date,
          carbonFootprint: transaction.carbonFootprint,
          esgScore: transaction.esgScore,
          status: transaction.status,
          createdAt: new Date(),
          updatedAt: new Date()
        };

        await db.collection('users').doc(transaction.uid).collection('transactions').doc(transactionId).set(transactionDoc);
        
        // Statistiques par utilisateur
        if (!transactionsByUser[transaction.uid]) {
          transactionsByUser[transaction.uid] = {
            count: 0,
            totalAmount: 0,
            totalCarbon: 0,
            transactions: []
          };
        }
        
        transactionsByUser[transaction.uid].count++;
        transactionsByUser[transaction.uid].totalAmount += transaction.amount;
        transactionsByUser[transaction.uid].totalCarbon += transaction.carbonFootprint;
        transactionsByUser[transaction.uid].transactions.push(transaction);

        totalAmount += transaction.amount;
        totalCarbon += transaction.carbonFootprint;
        createdCount++;

      } catch (error) {
        console.log(`❌ Erreur création transaction ${i + 1}: ${error.message}`);
        errorCount++;
      }
    }

    console.log(`🎉 Création terminée !`);
    console.log(`✅ Transactions créées: ${createdCount}`);
    console.log(`❌ Erreurs: ${errorCount}`);
    console.log(`\n📊 Statistiques globales:`);
    console.log(`   • Total transactions: ${createdCount}`);
    console.log(`   • Montant total: ${totalAmount.toLocaleString('fr-FR')} XOF`);
    console.log(`   • Carbone total: ${totalCarbon.toFixed(1)} kg CO2`);
    console.log(`   • Montant moyen: ${Math.round(totalAmount / createdCount).toLocaleString('fr-FR')} XOF`);
    console.log(`\n📈 Répartition par utilisateur:`);

    // Afficher les statistiques par utilisateur
    const userNames = {
      'test_user_004': 'Marie Konan',
      'test_user_005': 'Yao Bamba',
      'test_user_006': 'Aminata Touré',
      'test_user_007': 'Kouadio Kouamé',
      'test_user_008': 'Fatoumata Diallo',
      'test_user_009': 'Mohamed Sylla',
      'test_user_010': 'Adama Konaté',
      'test_user_011': 'Brahima Ouattara',
      'test_user_012': 'Awa Bamba',
      'test_user_013': 'Sékou Doumbia'
    };

    for (const [uid, stats] of Object.entries(transactionsByUser)) {
      const userName = userNames[uid] || uid;
      console.log(`   • ${userName}:`);
      console.log(`     - Transactions: ${stats.count}`);
      console.log(`     - Montant: ${stats.totalAmount.toLocaleString('fr-FR')} XOF`);
      console.log(`     - Carbone: ${stats.totalCarbon.toFixed(1)} kg CO2`);
      console.log(`     - Moyenne/txn: ${Math.round(stats.totalAmount / stats.count).toLocaleString('fr-FR')} XOF`);
    }

    console.log(`\n🌐 Accès admin panel:`);
    console.log(`   • URL: http://localhost:8080/transactions`);
    console.log(`   • Login: admin@fintrace.ci / (voir ADMIN_DEFAULT_PASSWORD)`);
    console.log(`\n📊 Types de transactions créées:`);
    
    const typesCount = {};
    const categoriesCount = {};
    const statusCount = {};
    
    testTransactions.forEach(tx => {
      typesCount[tx.type] = (typesCount[tx.type] || 0) + 1;
      categoriesCount[tx.category] = (categoriesCount[tx.category] || 0) + 1;
      statusCount[tx.status] = (statusCount[tx.status] || 0) + 1;
    });
    
    console.log(`   • Par type: ${Object.entries(typesCount).map(([t, c]) => `${t} (${c})`).join(', ')}`);
    console.log(`   • Par catégorie: ${Object.entries(categoriesCount).map(([c, n]) => `${c} (${n})`).join(', ')}`);
    console.log(`   • Par statut: ${Object.entries(statusCount).map(([s, n]) => `${s} (${n})`).join(', ')}`);

  } catch (error) {
    console.log('❌ Erreur générale:', error.message);
  }
}

createTestTransactions();
