const admin = require('firebase-admin');
const fs = require('fs');
const path = require('path');
const logger = require('../utils/logger');

// Initialiser Firebase avec le nouveau projet
const serviceAccount = require('../../serviceAccountKey.json');

admin.initializeApp({
  credential: admin.credential.cert(serviceAccount),
  projectId: 'fintracegreen-e803a'
});

const db = admin.firestore();

// Collections ESG à créer
const esgCollections = [
  {
    name: 'users',
    sampleData: {
      profile: {
        firstName: 'Jean',
        lastName: 'Kouame',
        email: 'jean.kouame@example.com',
        phone: '+2250712345678'
      },
      esgPreferences: {
        enableCarbonTracking: true,
        carbonGoal: 50.0,
        esgNotifications: true
      },
      segmentation: {
        segment: 'jeunes_pro',
        subSegment: 'tech_entrepreneur'
      },
      subscription: {
        plan: 'premium',
        status: 'active',
        startDate: new Date('2026-01-01'),
        price: 3000
      },
      stats: {
        totalTransactions: 156,
        carbonFootprint: 45.2,
        esgScore: 72.5
      },
      isActive: true,
      isPremium: true,
      createdAt: new Date(),
      updatedAt: new Date()
    }
  },
  {
    name: 'transactions',
    sampleData: {
      userId: 'user_sample_001',
      accountId: 'mm_orange_001',
      type: 'expense',
      amount: 2500,
      currency: 'XOF',
      category: 'Transport',
      subcategory: 'Transport urbain',
      tags: ['bus', 'quotidien'],
      title: 'Transport Abidjan-Yopougon',
      description: 'Bus SOTRA pour aller au travail',
      date: new Date('2026-03-15'),
      esg: {
        carbonFootprint: 2.8,
        esgScore: 65.0,
        impact: 'negative',
        category: 'transport'
      },
      source: {
        type: 'mobile_money',
        provider: 'orange_money',
        reference: 'TX20260315001',
        verified: true
      },
      sync: {
        status: 'synced',
        lastSyncAt: new Date(),
        retryCount: 0
      },
      createdAt: new Date(),
      updatedAt: new Date()
    }
  },
  {
    name: 'carbon_footprints',
    sampleData: {
      userId: 'user_sample_001',
      period: {
        type: 'monthly',
        startDate: new Date('2026-03-01'),
        endDate: new Date('2026-03-31')
      },
      total: {
        carbonKg: 45.2,
        transactionsCount: 156,
        averagePerTransaction: 0.29
      },
      byCategory: {
        'Transport': { carbonKg: 25.6, amount: 45000, transactionCount: 45 },
        'Nourriture': { carbonKg: 12.3, amount: 78000, transactionCount: 67 },
        'Shopping': { carbonKg: 5.8, amount: 120000, transactionCount: 23 },
        'Services': { carbonKg: 1.5, amount: 15000, transactionCount: 21 }
      },
      bySource: {
        'orange_money': { carbonKg: 28.4, transactionCount: 89 },
        'mtn_money': { carbonKg: 12.1, transactionCount: 45 },
        'cash': { carbonKg: 4.7, transactionCount: 22 }
      },
      trends: {
        previousPeriod: 48.7,
        goalProgress: 0.91,
        reductionPercentage: 7.2
      },
      calculatedAt: new Date(),
      algorithm: 'v1.0-esg-ci',
      confidence: 0.87
    }
  },
  {
    name: 'esg_scores',
    sampleData: {
      userId: 'user_sample_001',
      calculatedAt: new Date(),
      period: 'march-2026',
      scores: {
        environmental: {
          score: 68.5,
          factors: ['carbon_footprint', 'sustainable_choices'],
          trend: 'improving'
        },
        social: {
          score: 75.2,
          factors: ['local_economy', 'ethical_purchases'],
          trend: 'stable'
        },
        governance: {
          score: 73.8,
          factors: ['financial_planning', 'transparency'],
          trend: 'improving'
        },
        overall: {
          score: 72.5,
          grade: 'B+',
          percentile: 68
        }
      },
      comparisons: {
        userAverage: 65.3,
        segmentAverage: 70.1,
        nationalAverage: 58.9
      },
      recommendations: {
        priority: 'medium',
        actions: ['reduce_transport_footprint', 'choose_local_products']
      },
      algorithm: 'esg-v2.1',
      dataPoints: 156,
      confidence: 0.91
    }
  },
  {
    name: 'eco_goals',
    sampleData: {
      userId: 'user_sample_001',
      type: 'carbon_reduction',
      target: {
        value: 50.0,
        unit: 'kg_CO2',
        period: 'monthly',
        deadline: new Date('2026-12-31')
      },
      progress: {
        currentValue: 45.2,
        percentageAchieved: 90.4,
        status: 'on_track'
      },
      history: [
        {
          date: new Date('2026-03-01'),
          value: 52.1,
          percentage: 104.2,
          milestone: 'goal_exceeded'
        },
        {
          date: new Date('2026-02-01'),
          value: 48.7,
          percentage: 97.4,
          milestone: 'close_to_goal'
        }
      ],
      motivation: {
        title: 'Réduire mon empreinte carbone',
        description: 'Atteindre 50kg CO2 ou moins par mois',
        reward: 'Badge "Éco-Citoyen"',
        reminders: {
          enabled: true,
          frequency: 'weekly',
          dayOfWeek: 'monday'
        }
      },
      createdAt: new Date('2026-01-01'),
      updatedAt: new Date(),
      active: true,
      achievedAt: null
    }
  },
  {
    name: 'mobile_money_accounts',
    sampleData: {
      userId: 'user_sample_001',
      provider: 'orange_money',
      account: {
        phoneNumber: '+2250712345678',
        displayName: 'Orange Money Principal',
        currency: 'XOF',
        balance: 125750
      },
      api: {
        enabled: true,
        apiKey: 'om_api_prod_****',
        apiSecret: '*****',
        webhookUrl: 'https://api.fintrace.ci/webhooks/orange-money'
      },
      permissions: {
        readTransactions: true,
        readBalance: true
      },
      stats: {
        totalTransactions: 89,
        totalAmount: 2450000,
        averageTransaction: 27528
      },
      security: {
        verified: true,
        verificationMethod: 'otp',
        deviceFingerprint: 'fp_abc123def456'
      },
      createdAt: new Date('2026-01-15'),
      updatedAt: new Date(),
      status: 'active'
    }
  },
  {
    name: 'esg_recommendations',
    sampleData: {
      userId: 'user_sample_001',
      category: 'transport',
      priority: 'high',
      title: 'Optimiser vos déplacements',
      description: 'Utiliser le covoiturage pour réduire votre empreinte carbone',
      action: 'Essayer les applications de covoiturage locales',
      impact: {
        carbonReduction: 5.2,
        costSavings: 15000,
        frequency: 'weekly'
      },
      alternatives: [
        {
          name: 'Covoiturage CI',
          description: 'Application locale de covoiturage',
          carbonSaving: 6.1,
          costSaving: 20000
        },
        {
          name: 'Transport en commun',
          description: 'Utiliser les bus SOTRA',
          carbonSaving: 4.8,
          costSaving: 10000
        }
      ],
      status: 'active',
      generatedAt: new Date(),
      expiresAt: new Date(Date.now() + 30 * 24 * 60 * 60 * 1000), // 30 jours
      userAction: {
        viewed: true,
        accepted: false,
        dismissed: false,
        feedback: null
      }
    }
  },
  {
    name: 'analytics',
    sampleData: {
      type: 'user_engagement',
      period: {
        startDate: new Date('2026-03-01'),
        endDate: new Date('2026-03-31')
      },
      metrics: {
        totalUsers: 1250,
        activeUsers: 890,
        newUsers: 156,
        retentionRate: 0.78,
        averageSessionDuration: 847,
        premiumUsers: 342
      },
      segments: {
        jeunes_pro: { users: 425, engagement: 0.82 },
        etudiants: { users: 234, engagement: 0.71 },
        commercants: { users: 312, engagement: 0.76 },
        femmes_chefs_famille: { users: 279, engagement: 0.84 }
      },
      esg: {
        carbonTrackingEnabled: 0.67,
        averageCarbonFootprint: 42.8,
        esgScoreAverage: 69.3,
        goalsCreated: 567,
        goalsAchieved: 234
      },
      generatedAt: new Date(),
      algorithm: 'analytics-v1.2'
    }
  },
  {
    name: 'admin',
    sampleData: {
      config: {
        maintenance: {
          enabled: false,
          message: null,
          scheduledAt: null
        },
        features: {
          esgAnalytics: true,
          mobileMoneySync: true,
          recommendations: true,
          goals: true
        },
        pricing: {
          premium: {
            monthly: 3000,
            yearly: 30000,
            discount: 0.17
          },
          b2b: {
            basic: 50000,
            pro: 150000,
            enterprise: 500000
          }
        },
        notifications: {
          push: true,
          email: true,
          sms: false
        }
      },
      stats: {
        totalUsers: 1250,
        totalTransactions: 45678,
        totalCarbonOffset: 234.5,
        revenue: {
          monthly: 1026000,
          yearly: 12312000
        }
      },
      lastUpdated: new Date(),
      updatedBy: 'admin@fintrace.ci'
    }
  },
  {
    name: 'system',
    sampleData: {
      version: '1.0.0-green',
      environment: 'production',
      deployment: {
        timestamp: new Date(),
        version: 'v1.0.0-green',
        commit: 'f7c4038'
      },
      health: {
        database: 'healthy',
        api: 'healthy',
        mobileMoney: {
          orange_money: 'healthy',
          mtn_money: 'healthy',
          moov_money: 'healthy'
        },
        storage: 'healthy'
      },
      limits: {
        maxTransactionsPerUser: 10000,
        maxFileSize: 10485760,
        maxApiCallsPerHour: 1000
      },
      features: {
        beta: ['ai_recommendations', 'social_impact_scoring'],
        experimental: ['blockchain_verification', 'carbon_offset_marketplace']
      },
      lastHealthCheck: new Date()
    }
  }
];

async function migrateDatabase() {
  logger.info('🚀 Début de la migration de la base de données ESG...');
  
  try {
    // Créer chaque collection avec des données d'exemple
    for (const collection of esgCollections) {
      logger.info(`📁 Création de la collection: ${collection.name}`);
      
      // Ajouter quelques documents d'exemple
      const docRef = await db.collection(collection.name).add(collection.sampleData);
      logger.info(`✅ Document créé: ${collection.name}/${docRef.id}`);
      
      // Créer un index simple si nécessaire
      await createCollectionIndex(collection.name);
    }
    
    logger.info('🎉 Migration terminée avec succès !');
    logger.info('📊 Collections créées:');
    esgCollections.forEach(col => {
      logger.info(`  - ${col.name}`);
    });
    
  } catch (error) {
    logger.error('❌ Erreur lors de la migration:', error);
    throw error;
  }
}

async function createCollectionIndex(collectionName) {
  try {
    // Les indexes seront créés via firestore.indexes.json
    logger.info(`📋 Index planifié pour: ${collectionName}`);
  } catch (error) {
    logger.warn(`⚠️ Impossible de créer l'index pour ${collectionName}:`, error.message);
  }
}

async function verifyMigration() {
  logger.info('🔍 Vérification de la migration...');
  
  for (const collection of esgCollections) {
    const snapshot = await db.collection(collection.name).limit(1).get();
    if (!snapshot.empty) {
      logger.info(`✅ Collection ${collection.name}: OK`);
    } else {
      logger.warn(`⚠️ Collection ${collection.name}: Vide`);
    }
  }
}

async function cleanupOldData() {
  logger.info('🧹 Nettoyage des anciennes données...');
  
  // Collections à supprimer si elles existent
  const oldCollections = [
    'old_transactions',
    'legacy_users',
    'temp_data'
  ];
  
  for (const collectionName of oldCollections) {
    try {
      const snapshot = await db.collection(collectionName).get();
      if (!snapshot.empty) {
        const batch = db.batch();
        snapshot.docs.forEach(doc => {
          batch.delete(doc.ref);
        });
        await batch.commit();
        logger.info(`🗑️ Collection ${collectionName} supprimée (${snapshot.size} documents)`);
      }
    } catch (error) {
      logger.info(`ℹ️ Collection ${collectionName} n'existe pas`);
    }
  }
}

// Fonction principale
async function main() {
  try {
    await cleanupOldData();
    await migrateDatabase();
    await verifyMigration();
    
    logger.info('🌱 Migration FinTrace Green terminée avec succès !');
    logger.info('🔗 Firebase Console: https://console.firebase.google.com/project/fintracegreen-e803a/overview');
    
    process.exit(0);
  } catch (error) {
    logger.error('💥 Erreur critique lors de la migration:', error);
    process.exit(1);
  }
}

// Exécuter si appelé directement
if (require.main === module) {
  main();
}

module.exports = {
  migrateDatabase,
  verifyMigration,
  cleanupOldData,
  main
};
