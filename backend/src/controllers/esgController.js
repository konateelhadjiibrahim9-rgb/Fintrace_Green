const admin = require('firebase-admin');
const logger = require('../utils/logger');
const { getDb } = require('../config/firebase');

class ESGController {
  // Calculer l'empreinte carbone pour un utilisateur
  async calculateCarbonFootprint(req, res) {
    try {
      const { userId } = req.params;
      const { period = 'monthly' } = req.query;
      const db = getDb();
      
      // Récupérer les transactions de la période
      const now = new Date();
      let startDate;
      
      switch (period) {
        case 'daily':
          startDate = new Date(now.getFullYear(), now.getMonth(), now.getDate());
          break;
        case 'weekly':
          startDate = new Date(now.getTime() - 7 * 24 * 60 * 60 * 1000);
          break;
        case 'monthly':
          startDate = new Date(now.getFullYear(), now.getMonth(), 1);
          break;
        case 'yearly':
          startDate = new Date(now.getFullYear(), 0, 1);
          break;
        default:
          startDate = new Date(now.getFullYear(), now.getMonth(), 1);
      }
      
      const transactionsSnapshot = await db.collection('transactions')
        .where('userId', '==', userId)
        .where('date', '>=', startDate)
        .where('date', '<=', now)
        .get();
      
      // Facteurs d'émission (kg CO2 / 1000 FCFA)
      const emissionFactors = {
        'Nourriture': 0.15,
        'Transport': 2.8,
        'Divertissement': 0.8,
        'Services': 0.3,
        'Santé': 0.5,
        'Shopping': 1.2,
        'Autre': 0.6,
        'Salaire': -0.1,
        'Freelance': -0.1,
        'Investissement': -0.05,
        'Cadeaux': 0.4,
      };
      
      let totalCarbonKg = 0;
      let totalAmount = 0;
      const byCategory = {};
      
      transactionsSnapshot.forEach(doc => {
        const transaction = doc.data();
        const category = transaction.category || 'Autre';
        const amount = Math.abs(transaction.amount);
        const factor = emissionFactors[category] || 0.6;
        
        let carbonKg = (amount / 1000) * factor;
        
        if (transaction.type === 'income') {
          carbonKg = Math.abs(carbonKg) * -1;
        }
        
        totalCarbonKg += carbonKg;
        totalAmount += amount;
        
        if (!byCategory[category]) {
          byCategory[category] = {
            carbonKg: 0,
            amount: 0,
            transactionCount: 0,
          };
        }
        
        byCategory[category].carbonKg += carbonKg;
        byCategory[category].amount += amount;
        byCategory[category].transactionCount += 1;
      });
      
      // Calculer la moyenne par transaction
      Object.keys(byCategory).forEach(category => {
        byCategory[category].averageFootprint = 
          byCategory[category].carbonKg / byCategory[category].transactionCount;
      });
      
      // Sauvegarder le résultat
      const footprintId = `${userId}_${period}_${now.getTime()}`;
      await db.collection('carbon_footprints').doc(footprintId).set({
        userId,
        period: {
          type: period,
          startDate,
          endDate: now,
        },
        total: {
          carbonKg: totalCarbonKg,
          transactionsCount: transactionsSnapshot.size,
          averagePerTransaction: transactionsSnapshot.size > 0 ? totalCarbonKg / transactionsSnapshot.size : 0,
        },
        byCategory,
        calculatedAt: now,
        algorithm: 'v1.0-green',
        confidence: 0.85,
      });
      
      res.json({
        success: true,
        data: {
          footprintId,
          totalCarbonKg,
          totalAmount,
          transactionsCount: transactionsSnapshot.size,
          byCategory,
          period: {
            type: period,
            startDate,
            endDate: now,
          },
        },
      });
    } catch (error) {
      logger.error('Error calculating carbon footprint:', error);
      res.status(500).json({
        success: false,
        error: 'Erreur lors du calcul de l\'empreinte carbone',
      });
    }
  }

  // Calculer le score ESG
  async calculateESGScore(req, res) {
    try {
      const { userId } = req.params;
      const { period = 'monthly' } = req.query;
      const db = getDb();
      
      // Récupérer les transactions récentes
      const now = new Date();
      const startDate = new Date(now.getFullYear(), now.getMonth(), 1);
      
      const transactionsSnapshot = await db.collection('transactions')
        .where('userId', '==', userId)
        .where('date', '>=', startDate)
        .where('date', '<=', now)
        .get();
      
      // Récupérer l'empreinte carbone
      const carbonSnapshot = await db.collection('carbon_footprints')
        .where('userId', '==', userId)
        .where('period.type', '==', period)
        .orderBy('calculatedAt', 'desc')
        .limit(1)
        .get();
      
      let totalCarbonKg = 0;
      if (!carbonSnapshot.empty) {
        totalCarbonKg = carbonSnapshot.docs[0].data().total?.carbonKg || 0;
      }
      
      // Score environnemental (0-100)
      let environmentalScore = 100;
      if (totalCarbonKg > 5) {
        environmentalScore = Math.max(20, 100 - ((totalCarbonKg - 5) / 45) * 80);
      }
      
      // Score social (basé sur la diversité des dépenses)
      const categories = new Set();
      let greenCategories = 0;
      transactionsSnapshot.forEach(doc => {
        const category = doc.data().category || 'Autre';
        categories.add(category);
        if (['Salaire', 'Freelance', 'Investissement'].includes(category)) {
          greenCategories++;
        }
      });
      
      const socialScore = Math.min(100, 50 + (greenCategories * 10) + (categories.size >= 5 ? 10 : 0));
      
      // Score de gouvernance (basé sur la régularité)
      const monthsDiff = (now.getFullYear() - startDate.getFullYear()) * 12 + 
                        (now.getMonth() - startDate.getMonth());
      const avgTransactionsPerMonth = monthsDiff > 0 ? transactionsSnapshot.size / monthsDiff : 0;
      
      let governanceScore = 60;
      if (avgTransactionsPerMonth >= 10 && avgTransactionsPerMonth <= 20) {
        governanceScore = 90;
      } else if (avgTransactionsPerMonth >= 5 && avgTransactionsPerMonth <= 30) {
        governanceScore = 75;
      }
      
      // Score global
      const overallScore = (environmentalScore + socialScore + governanceScore) / 3;
      
      // Déterminer la note
      let grade = 'C';
      if (overallScore >= 90) grade = 'A+';
      else if (overallScore >= 85) grade = 'A';
      else if (overallScore >= 80) grade = 'B+';
      else if (overallScore >= 75) grade = 'B';
      else if (overallScore >= 70) grade = 'C+';
      
      // Sauvegarder le score
      const scoreId = `${userId}_${period}_${now.getTime()}`;
      await db.collection('esg_scores').doc(scoreId).set({
        userId,
        calculatedAt: now,
        period: {
          type: period,
          startDate,
          endDate: now,
        },
        scores: {
          environmental: {
            score: environmentalScore,
            factors: {
              carbonFootprint: Math.max(0, 100 - (totalCarbonKg / 50) * 100),
              sustainableChoices: environmentalScore,
              localConsumption: environmentalScore * 0.8,
            },
            trend: 'stable',
          },
          social: {
            score: socialScore,
            factors: {
              localEconomy: socialScore,
              ethicalConsumption: socialScore * 0.9,
              communityImpact: socialScore * 0.7,
            },
            trend: 'stable',
          },
          governance: {
            score: governanceScore,
            factors: {
              financialPlanning: governanceScore,
              transparency: governanceScore * 0.95,
              compliance: governanceScore,
            },
            trend: 'stable',
          },
          overall: {
            score: overallScore,
            grade,
            percentile: Math.min(99, Math.max(1, overallScore)),
          }
        },
        algorithm: 'esg-v1.0-green',
        dataPoints: transactionsSnapshot.size,
        confidence: 0.8,
        version: '1.0',
      });
      
      res.json({
        success: true,
        data: {
          scoreId,
          scores: {
            environmental: environmentalScore,
            social: socialScore,
            governance: governanceScore,
            overall: overallScore,
            grade,
          },
          period: {
            type: period,
            startDate,
            endDate: now,
          },
          metrics: {
            totalCarbonKg,
            transactionCount: transactionsSnapshot.size,
            categoriesCount: categories.size,
            avgTransactionsPerMonth,
          },
        },
      });
    } catch (error) {
      logger.error('Error calculating ESG score:', error);
      res.status(500).json({
        success: false,
        error: 'Erreur lors du calcul du score ESG',
      });
    }
  }

  // Générer des recommandations ESG
  async generateRecommendations(req, res) {
    try {
      const { userId } = req.params;
      const db = getDb();
      
      // Récupérer les transactions récentes
      const thirtyDaysAgo = new Date(Date.now() - 30 * 24 * 60 * 60 * 1000);
      const transactionsSnapshot = await db.collection('transactions')
        .where('userId', '==', userId)
        .where('date', '>=', thirtyDaysAgo)
        .get();
      
      // Récupérer l'empreinte carbone
      const carbonSnapshot = await db.collection('carbon_footprints')
        .where('userId', '==', userId)
        .where('period.type', '==', 'monthly')
        .orderBy('calculatedAt', 'desc')
        .limit(1)
        .get();
      
      const recommendations = [];
      
      // Analyser les catégories à fort impact
      const categoryFootprints = {};
      transactionsSnapshot.forEach(doc => {
        const transaction = doc.data();
        const category = transaction.category || 'Autre';
        
        if (!categoryFootprints[category]) {
          categoryFootprints[category] = 0;
        }
        
        // Calcul simple de l'empreinte
        const amount = Math.abs(transaction.amount);
        const factor = category === 'Transport' ? 2.8 : 
                       category === 'Shopping' ? 1.2 : 0.6;
        categoryFootprints[category] += (amount / 1000) * factor;
      });
      
      // Générer des recommandations basées sur les catégories
      Object.entries(categoryFootprints).forEach(([category, footprint]) => {
        if (footprint > 10) {
          switch (category) {
            case 'Transport':
              recommendations.push({
                type: 'behavior',
                title: 'Optimiser vos transports',
                description: 'Vos dépenses de transport génèrent beaucoup de CO2. Essayez le covoiturage ou les transports en commun.',
                category: 'transport',
                priority: 'high',
                impact: {
                  carbonReduction: footprint * 0.3,
                  costSavings: 5000,
                  difficulty: 'medium',
                  timeToImplement: '1_week',
                },
                alternatives: [
                  {
                    name: 'Transport en commun',
                    description: 'Bus SOTRA à Abidjan',
                    provider: 'SOTRA',
                    carbonFootprint: footprint * 0.4,
                    cost: 200,
                  },
                  {
                    name: 'Covoiturage',
                    description: 'Partagez vos trajets',
                    provider: 'Local',
                    carbonFootprint: footprint * 0.5,
                    cost: 1000,
                  },
                ],
              });
              break;
              
            case 'Shopping':
              recommendations.push({
                type: 'product',
                title: 'Achats plus durables',
                description: 'Privilégiez les produits locaux et les achats d\'occasion pour réduire votre impact.',
                category: 'shopping',
                priority: 'medium',
                impact: {
                  carbonReduction: footprint * 0.2,
                  costSavings: 10000,
                  difficulty: 'easy',
                  timeToImplement: 'immediate',
                },
                alternatives: [
                  {
                    name: 'Marchés locaux',
                    description: 'Produits frais et locaux',
                    provider: 'Marchés d\'Abidjan',
                    carbonFootprint: footprint * 0.6,
                    cost: 5000,
                  },
                  {
                    name: 'Vêtements d\'occasion',
                    description: 'Seconde main',
                    provider: 'Boutiques locales',
                    carbonFootprint: footprint * 0.3,
                    cost: 2000,
                  },
                ],
              });
              break;
          }
        }
      });
      
      // Ajouter des recommandations générales
      if (recommendations.length === 0) {
        recommendations.push({
          type: 'behavior',
          title: 'Continuez vos efforts !',
          description: 'Vos habitudes de consommation sont déjà assez écologiques. Continuez comme ça !',
          category: 'general',
          priority: 'low',
          impact: {
            carbonReduction: 1,
            costSavings: 0,
            difficulty: 'easy',
            timeToImplement: 'immediate',
          },
        });
      }
      
      // Sauvegarder les recommandations
      const recommendationPromises = recommendations.map((rec, index) => {
        const recommendationId = `${userId}_${Date.now()}_${index}`;
        return db.collection('esg_recommendations').doc(recommendationId).set({
          userId,
          type: rec.type,
          content: rec,
          personalization: {
            basedOn: ['recent_transactions', 'carbon_footprint'],
            relevanceScore: 0.8,
            contextualFactors: ['location_ci', 'spending_patterns'],
          },
          interaction: {
            viewed: false,
            accepted: false,
            dismissed: false,
          },
          generatedAt: new Date(),
          expiresAt: new Date(Date.now() + 30 * 24 * 60 * 60 * 1000), // 30 jours
          algorithm: 'esg-rec-v1.0',
          version: '1.0',
        });
      });
      
      await Promise.all(recommendationPromises);
      
      res.json({
        success: true,
        data: {
          recommendations,
          generatedCount: recommendations.length,
          period: {
            startDate: thirtyDaysAgo,
            endDate: new Date(),
          },
        },
      });
    } catch (error) {
      logger.error('Error generating recommendations:', error);
      res.status(500).json({
        success: false,
        error: 'Erreur lors de la génération des recommandations',
      });
    }
  }

  // Obtenir les tendances ESG
  async getESGTrends(req, res) {
    try {
      const { userId } = req.params;
      const { period = 'monthly' } = req.query;
      const db = getDb();
      
      // Récupérer les scores ESG historiques
      const scoresSnapshot = await db.collection('esg_scores')
        .where('userId', '==', userId)
        .where('period.type', '==', period)
        .orderBy('calculatedAt', 'desc')
        .limit(12)
        .get();
      
      // Récupérer les empreintes carbone historiques
      const footprintsSnapshot = await db.collection('carbon_footprints')
        .where('userId', '==', userId)
        .where('period.type', '==', period)
        .orderBy('calculatedAt', 'desc')
        .limit(12)
        .get();
      
      const scores = scoresSnapshot.docs.map(doc => ({
        id: doc.id,
        ...doc.data(),
      }));
      
      const footprints = footprintsSnapshot.docs.map(doc => ({
        id: doc.id,
        ...doc.data(),
      }));
      
      // Calculer les tendances
      let trend = 'stable';
      let percentageChange = 0;
      
      if (scores.length >= 2) {
        const current = scores[0].scores.overall.score;
        const previous = scores[1].scores.overall.score;
        percentageChange = ((current - previous) / previous) * 100;
        
        if (percentageChange > 5) {
          trend = 'improving';
        } else if (percentageChange < -5) {
          trend = 'declining';
        }
      }
      
      res.json({
        success: true,
        data: {
          scores,
          footprints,
          trend: {
            direction: trend,
            percentageChange: percentageChange.toFixed(1),
            description: this.getTrendDescription(trend, percentageChange),
          },
        },
      });
    } catch (error) {
      logger.error('Error getting ESG trends:', error);
      res.status(500).json({
        success: false,
        error: 'Erreur lors de la récupération des tendances ESG',
      });
    }
  }

  // Helper method
  getTrendDescription(trend, percentageChange) {
    switch (trend) {
      case 'improving':
        return `Votre score ESG s'est amélioré de ${Math.abs(percentageChange).toFixed(1)}%`;
      case 'declining':
        return `Votre score ESG a baissé de ${Math.abs(percentageChange).toFixed(1)}%`;
      default:
        return 'Votre score ESG est stable';
    }
  }
}

module.exports = new ESGController();
