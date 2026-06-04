# 🌱 Base de Données ESG - FinTrace Green

**Version:** 1.0.0-green  
**Date:** 17 Mars 2026  
**Base de données:** Firebase Firestore (NoSQL)

---

## 🏗️ Architecture Générale

### 📊 **Structure Firestore**
```
fintrace-green/
├── users/                    # Utilisateurs
├── transactions/             # Transactions financières
├── carbon_footprints/        # Empreintes carbone
├── esg_scores/              # Scores ESG
├── eco_goals/               # Objectifs écologiques
├── mobile_money_accounts/   # Comptes Mobile Money
├── esg_recommendations/     # Recommandations ESG
├── analytics/              # Analytics et rapports
├── admin/                  # Administration
└── system/                 # Configuration système
```

---

## 👥 Collection: users

### 📋 **Structure Document**
```javascript
users/{userId}
{
  // Profil utilisateur
  profile: {
    firstName: string,
    lastName: string,
    email: string,
    phone: string,
    dateOfBirth: timestamp,
    avatar: string,
    createdAt: timestamp,
    updatedAt: timestamp,
  },
  
  // Préférences ESG
  esgPreferences: {
    enableCarbonTracking: boolean,
    enableESGScore: boolean,
    enableEcoRecommendations: boolean,
    carbonGoal: number, // kg CO2/mois
    notificationFrequency: string, // daily, weekly, monthly
    preferredCategories: array[string],
  },
  
  // Segmentation utilisateur
  segmentation: {
    segment: string, // 'young_professional', 'student', 'merchant', 'family_head'
    subSegment: string,
    verifiedAt: timestamp,
  },
  
  // Abonnement
  subscription: {
    plan: string, // 'freemium', 'premium', 'enterprise'
    status: string, // 'active', 'cancelled', 'expired'
    startDate: timestamp,
    endDate: timestamp,
    paymentMethod: string,
  },
  
  // Statistiques
  stats: {
    totalTransactions: number,
    totalSpent: number,
    carbonFootprint: number, // kg CO2 total
    esgScore: number, // 0-100
    lastActivityAt: timestamp,
  }
}
```

### 🔑 **Index**
```javascript
// Index utilisateurs
users_by_segment: ['segmentation.segment', 'subscription.status']
users_by_subscription: ['subscription.plan', 'subscription.status']
users_by_esg_enabled: ['esgPreferences.enableCarbonTracking']
```

---

## 💰 Collection: transactions

### 📋 **Structure Document**
```javascript
transactions/{transactionId}
{
  // Informations de base
  userId: string,
  accountId: string,
  type: string, // 'income', 'expense', 'transfer'
  amount: number,
  currency: string, // 'XOF', 'EUR', 'USD'
  
  // Catégorisation
  category: string, // 'Nourriture', 'Transport', etc.
  subcategory: string,
  tags: array[string],
  
  // Description
  title: string,
  description: string,
  merchant: {
    name: string,
    category: string,
    location: {
      latitude: number,
      longitude: number,
      address: string,
      city: string,
      country: string,
    }
  },
  
  // Temporel
  date: timestamp,
  createdAt: timestamp,
  updatedAt: timestamp,
  
  // ESG Data
  esg: {
    carbonFootprint: number, // kg CO2
    esgScore: number, // 0-100
    impact: string, // 'positive', 'negative', 'neutral'
    category: string, // 'green', 'yellow', 'red'
    factors: {
      transportMode: string, // 'car', 'public_transport', 'bike', 'walk'
      productOrigin: string, // 'local', 'regional', 'international'
      packaging: string, // 'minimal', 'standard', 'excessive'
    }
  },
  
  // Source
  source: {
    type: string, // 'manual', 'mobile_money', 'bank_api', 'ocr'
    provider: string, // 'orange_money', 'mtn', 'moov', 'biao', 'sgbci'
    reference: string,
    verified: boolean,
  },
  
  // Sync
  sync: {
    status: string, // 'pending', 'synced', 'failed'
    lastSyncAt: timestamp,
    retryCount: number,
  }
}
```

### 🔑 **Index**
```javascript
// Index transactions
transactions_by_user_date: ['userId', 'date']
transactions_by_category: ['category', 'date']
transactions_by_esg_impact: ['esg.impact', 'date']
transactions_by_source: ['source.type', 'source.provider']
```

---

## 🌱 Collection: carbon_footprints

### 📋 **Structure Document**
```javascript
carbon_footprints/{footprintId}
{
  userId: string,
  period: {
    type: string, // 'daily', 'weekly', 'monthly', 'yearly'
    startDate: timestamp,
    endDate: timestamp,
  },
  
  // Empreinte totale
  total: {
    carbonKg: number,
    transactionsCount: number,
    averagePerTransaction: number,
  },
  
  // Par catégorie
  byCategory: {
    'Nourriture': {
      carbonKg: number,
      amount: number,
      transactionCount: number,
      averageFootprint: number,
    },
    'Transport': {
      carbonKg: number,
      amount: number,
      transactionCount: number,
      averageFootprint: number,
    },
    // ... autres catégories
  },
  
  // Par source
  bySource: {
    'orange_money': {
      carbonKg: number,
      transactionCount: number,
    },
    'mtn_money': {
      carbonKg: number,
      transactionCount: number,
    },
    // ... autres sources
  },
  
  // Tendances
  trends: {
    previousPeriod: {
      carbonKg: number,
      percentageChange: number,
      trend: string, // 'increasing', 'decreasing', 'stable'
    },
    goalProgress: {
      targetCarbonKg: number,
      currentCarbonKg: number,
      percentageAchieved: number,
      status: string, // 'on_track', 'ahead', 'behind'
    }
  },
  
  // Métadonnées
  calculatedAt: timestamp,
  algorithm: string, // 'v1.0', 'v1.1', etc.
  confidence: number, // 0-1
}
```

### 🔑 **Index**
```javascript
// Index empreintes carbone
footprints_by_user_period: ['userId', 'period.type', 'period.startDate']
footprints_by_trend: ['trends.previousPeriod.trend', 'calculatedAt']
```

---

## 📊 Collection: esg_scores

### 📋 **Structure Document**
```javascript
esg_scores/{scoreId}
{
  userId: string,
  calculatedAt: timestamp,
  period: {
    type: string, // 'daily', 'weekly', 'monthly'
    startDate: timestamp,
    endDate: timestamp,
  },
  
  // Scores ESG
  scores: {
    environmental: {
      score: number, // 0-100
      factors: {
        carbonFootprint: number, // 0-100
        sustainableChoices: number, // 0-100
        localConsumption: number, // 0-100
      },
      trend: string, // 'improving', 'declining', 'stable'
    },
    social: {
      score: number, // 0-100
      factors: {
        localEconomy: number, // 0-100
        ethicalConsumption: number, // 0-100
        communityImpact: number, // 0-100
      },
      trend: string,
    },
    governance: {
      score: number, // 0-100
      factors: {
        financialPlanning: number, // 0-100
        transparency: number, // 0-100
        compliance: number, // 0-100
      },
      trend: string,
    },
    overall: {
      score: number, // 0-100
      grade: string, // 'A+', 'A', 'B+', 'B', 'C+', 'C', 'D'
      percentile: number, // 0-100
    }
  },
  
  // Comparaisons
  comparisons: {
    userAverage: number,
    segmentAverage: number,
    nationalAverage: number,
    ranking: {
      userRank: number,
      totalUsers: number,
      percentile: number,
    }
  },
  
  // Recommandations
  recommendations: {
    priority: array[string],
    actions: array[{
      type: string,
      description: string,
      potentialImpact: number,
      difficulty: string, // 'easy', 'medium', 'hard'
      category: string,
    }]
  },
  
  // Métadonnées
  algorithm: string,
  dataPoints: number,
  confidence: number,
  version: string,
}
```

---

## 🎯 Collection: eco_goals

### 📋 **Structure Document**
```javascript
eco_goals/{goalId}
{
  userId: string,
  type: string, // 'carbon_reduction', 'sustainable_spending', 'local_consumption'
  
  // Objectif
  target: {
    value: number,
    unit: string, // 'kg_co2', 'percentage', 'fcfa'
    period: string, // 'monthly', 'quarterly', 'yearly'
    deadline: timestamp,
  },
  
  // Progression
  progress: {
    currentValue: number,
    percentageAchieved: number,
    status: string, // 'not_started', 'in_progress', 'achieved', 'failed'
    lastUpdated: timestamp,
  },
  
  // Historique
  history: array[{
    date: timestamp,
    value: number,
    percentage: number,
    milestone: string,
  }],
  
  // Motivation
  motivation: {
    title: string,
    description: string,
    reward: string,
    reminders: {
      enabled: boolean,
      frequency: string,
      message: string,
    }
  },
  
  // Métadonnées
  createdAt: timestamp,
  updatedAt: timestamp,
  active: boolean,
  achievedAt: timestamp,
}
```

---

## 📱 Collection: mobile_money_accounts

### 📋 **Structure Document**
```javascript
mobile_money_accounts/{accountId}
{
  userId: string,
  provider: string, // 'orange_money', 'mtn_money', 'moov_money'
  
  // Informations compte
  account: {
    phoneNumber: string,
    displayName: string,
    currency: string, // 'XOF'
    balance: number,
    lastSyncAt: timestamp,
  },
  
  // API Integration
  api: {
    enabled: boolean,
    apiKey: string, // encrypted
    apiSecret: string, // encrypted
    webhookUrl: string,
    lastSyncAt: timestamp,
    syncStatus: string, // 'active', 'inactive', 'error'
  },
  
  // Permissions
  permissions: {
    readTransactions: boolean,
    readBalance: boolean,
    sendNotifications: boolean,
  },
  
  // Statistiques
  stats: {
    totalTransactions: number,
    totalAmount: number,
    averageTransaction: number,
    lastTransactionAt: timestamp,
  },
  
  // Sécurité
  security: {
    verified: boolean,
    verificationMethod: string, // 'otp', 'biometric', 'manual'
    lastVerifiedAt: timestamp,
    deviceFingerprint: string,
  },
  
  // Métadonnées
  createdAt: timestamp,
  updatedAt: timestamp,
  status: string, // 'active', 'suspended', 'deleted'
}
```

---

## 🤖 Collection: esg_recommendations

### 📋 **Structure Document**
```javascript
esg_recommendations/{recommendationId}
{
  userId: string,
  type: string, // 'product', 'behavior', 'service', 'investment'
  
  // Contenu
  content: {
    title: string,
    description: string,
    category: string, // 'transport', 'food', 'shopping', 'energy'
    priority: string, // 'low', 'medium', 'high', 'urgent'
    
    // Impact
    impact: {
      carbonReduction: number, // kg CO2
      costSavings: number, // FCFA
      difficulty: string, // 'easy', 'medium', 'hard'
      timeToImplement: string, // 'immediate', '1_week', '1_month'
    },
    
    // Alternatives
    alternatives: array[{
      name: string,
      description: string,
      provider: string,
      location: string,
      carbonFootprint: number,
      cost: number,
    }]
  },
  
  // Personnalisation
  personalization: {
    basedOn: array[string], // ['recent_transactions', 'user_preferences', 'location']
    relevanceScore: number, // 0-1
    contextualFactors: array[string],
  },
  
  // Interaction
  interaction: {
    viewed: boolean,
    viewedAt: timestamp,
    accepted: boolean,
    acceptedAt: timestamp,
    dismissed: boolean,
    dismissedAt: timestamp,
    feedback: {
      rating: number, // 1-5
      comment: string,
    }
  },
  
  // Métadonnées
  generatedAt: timestamp,
  expiresAt: timestamp,
  algorithm: string,
  version: string,
}
```

---

## 📈 Collection: analytics

### 📋 **Structure Document**
```javascript
analytics/{analyticsId}
{
  type: string, // 'user_metrics', 'esg_trends', 'carbon_insights', 'market_data'
  period: {
    type: string, // 'hourly', 'daily', 'weekly', 'monthly'
    startDate: timestamp,
    endDate: timestamp,
  },
  
  // Données
  data: {
    // Métriques utilisateurs
    totalUsers: number,
    activeUsers: number,
    newUsers: number,
    retentionRate: number,
    
    // Métriques ESG
    averageCarbonFootprint: number,
    averageESGScore: number,
    greenAdoptionRate: number,
    carbonReductionRate: number,
    
    // Métriques business
    premiumUsers: number,
    revenue: number,
    conversionRate: number,
    
    // Métriques par segment
    segmentMetrics: {
      'young_professional': {
        userCount: number,
        avgCarbonFootprint: number,
        avgESGScore: number,
        conversionRate: number,
      },
      // ... autres segments
    }
  },
  
  // Tendances
  trends: {
    previousPeriod: {
      totalUsers: number,
      percentageChange: number,
    },
    growth: {
      userGrowth: number,
      revenueGrowth: number,
      esgImprovement: number,
    }
  },
  
  // Insights
  insights: array[{
    type: string, // 'trend', 'anomaly', 'opportunity', 'risk'
    title: string,
    description: string,
    confidence: number,
    recommendations: array[string],
  }],
  
  // Métadonnées
  generatedAt: timestamp,
  algorithm: string,
  dataPoints: number,
}
```

---

## 👨‍💼 Collection: admin

### 📋 **Structure Document**
```javascript
admin/{adminId}
{
  // Profil admin
  profile: {
    name: string,
    email: string,
    role: string, // 'super_admin', 'admin', 'support', 'analyst'
    permissions: array[string],
    createdAt: timestamp,
    lastLoginAt: timestamp,
  },
  
  // Préférences
  preferences: {
    dashboard: {
      defaultView: string,
      widgets: array[string],
      refreshInterval: number,
    },
    notifications: {
      email: boolean,
      push: boolean,
      alerts: array[string],
    }
  },
  
  // Activité
  activity: {
    lastActions: array[{
      action: string,
      resource: string,
      timestamp: timestamp,
      ip: string,
    }],
    sessionCount: number,
    totalActions: number,
  },
  
  // Sécurité
  security: {
    mfaEnabled: boolean,
    lastPasswordChange: timestamp,
    failedLoginAttempts: number,
    lockedUntil: timestamp,
  }
}
```

---

## ⚙️ Collection: system

### 📋 **Structure Document**
```javascript
system/{configId}
{
  type: string, // 'carbon_factors', 'esg_weights', 'api_limits', 'maintenance'
  
  // Configuration
  config: {
    // Facteurs d'émission carbone
    carbonFactors: {
      'Nourriture': 0.15, // kg CO2 / 1000 FCFA
      'Transport': 2.8,
      'Divertissement': 0.8,
      // ... autres catégories
    },
    
    // Poids ESG
    esgWeights: {
      environmental: 0.4,
      social: 0.3,
      governance: 0.3,
    },
    
    // Limites API
    apiLimits: {
      requestsPerMinute: number,
      dataRetentionDays: number,
      maxFileSize: number,
    }
  },
  
  // Version
  version: string,
  updatedAt: timestamp,
  updatedBy: string, // adminId
  
  // Statut
  status: string, // 'active', 'deprecated', 'testing'
}
```

---

## 🔗 Relations et Index

### 📊 **Relations Principales**
```
users (1:N) transactions
users (1:N) carbon_footprints  
users (1:N) esg_scores
users (1:N) eco_goals
users (1:N) mobile_money_accounts
users (1:N) esg_recommendations
```

### 🔑 **Index Stratégiques**
```javascript
// Performance queries
compound_index_1: ['userId', 'date']
compound_index_2: ['esg.impact', 'period.startDate']
compound_index_3: ['segmentation.segment', 'subscription.status']
compound_index_4: ['type', 'calculatedAt']

// Analytics queries
analytics_by_period: ['period.type', 'period.startDate']
esg_trends: ['userId', 'scores.overall.score', 'calculatedAt']
carbon_trends: ['userId', 'total.carbonKg', 'period.startDate']
```

---

## 📏 Scalability & Performance

### 🚀 **Scalability**
- **Sharding** par userId pour collections utilisateur
- **Replication** multi-régionale (Europe, Afrique)
- **CDN** pour assets et fichiers statiques
- **Cache** Redis pour données fréquemment accédées

### ⚡ **Performance**
- **Batch writes** pour transactions multiples
- **Lazy loading** pour gros datasets
- **Pagination** pour listes importantes
- **Compression** pour données textuelles

---

## 🔒 Sécurité & Conformité

### 🛡️ **Sécurité**
- **Encryption** au repos et en transit
- **Field-level security** pour données sensibles
- **Access control** par rôle et permission
- **Audit logs** pour toutes les modifications

### 📋 **Conformité**
- **RGPD** : Right to be forgotten, data portability
- **DSP2** : Secure payment data handling
- **Local regulations** : CI data protection laws

---

## 📊 Monitoring & Analytics

### 📈 **Monitoring**
- **Performance metrics** : query time, throughput
- **Error tracking** : failed operations, exceptions
- **Usage analytics** : feature adoption, user behavior
- **Cost monitoring** : Firestore usage, API calls

### 📊 **Analytics Pipeline**
- **Real-time** : User events, transactions
- **Batch** : Daily ESG calculations, reports
- **Streaming** : Live dashboard updates
- **Historical** : Long-term trend analysis

---

*Schéma base de données ESG - Version 1.0.0-green*  
*Créé le 17 Mars 2026*  
*Prochaine révision : Q2 2026*
