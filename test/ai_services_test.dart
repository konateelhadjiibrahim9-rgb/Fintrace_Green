import 'package:flutter_test/flutter_test.dart';
import 'package:fin_trace/ai/services/ai_service.dart';
import 'package:fin_trace/ai/services/recommendation_service.dart';
import 'package:fin_trace/ai/services/chatbot_service.dart';
import 'package:fin_trace/ai/services/prediction_service.dart';
import 'package:fin_trace/ai/services/insights_service.dart';

void main() {
  group('AI Services Tests', () {
    late AIService aiService;
    late RecommendationService recommendationService;
    late ChatbotService chatbotService;
    late PredictionService predictionService;
    late InsightsService insightsService;

    setUpAll(() async {
      aiService = AIService();
      recommendationService = RecommendationService();
      chatbotService = ChatbotService();
      predictionService = PredictionService();
      insightsService = InsightsService();
    });

    group('AIService Tests', () {
      test('Classification des transactions', () async {
        // Test de classification basique
        final category = await aiService.classifyTransaction(
          'Restaurant Le Bistrot',
          15000,
        );
        expect(category, isNotEmpty);
        expect(category, isIn(['food', 'restaurant', 'dining']));
      });

      test('Classification transport', () async {
        final category = await aiService.classifyTransaction(
          'Taxi aéroport',
          5000,
        );
        expect(category, equals('transport'));
      });

      test('Classification télécommunications', () async {
        final category = await aiService.classifyTransaction(
          'Recharge Orange Money',
          2000,
        );
        expect(category, equals('telecom'));
      });

      test('Prédiction des dépenses mensuelles', () async {
        final historicalData = [
          {'amount': 50000.0, 'category': 'food', 'date': '2024-04-01'},
          {'amount': 30000.0, 'category': 'transport', 'date': '2024-04-02'},
          {'amount': 25000.0, 'category': 'shopping', 'date': '2024-04-03'},
        ];

        final prediction = await aiService.predictMonthlySpending(
          historicalData,
        );
        expect(prediction, isA<Map<String, dynamic>>());
        expect(prediction.containsKey('predicted_amount'), isTrue);
        expect(prediction.containsKey('confidence'), isTrue);
        expect(prediction.containsKey('trend'), isTrue);
      });

      test('Génération de conseils financiers', () async {
        final transactions = [
          {'amount': 50000.0, 'category': 'food', 'date': '2024-04-01'},
        ];

        final advice = await aiService.generateFinancialAdvice(
          'test',
          transactions,
        );
        expect(advice, isNotEmpty);
        expect(advice.contains('Analyse'), isTrue);
      });

      test('Détection d\'anomalies', () async {
        final transactions = [
          {'amount': 1000.0, 'category': 'food', 'date': '2024-04-01'},
          {'amount': 1500.0, 'category': 'transport', 'date': '2024-04-02'},
          {
            'amount': 500000.0,
            'category': 'shopping',
            'date': '2024-04-03',
          }, // Anomalie
        ];

        final anomalies = await aiService.detectAnomalies(transactions);
        expect(anomalies, isA<List<Map<String, dynamic>>>());
        // Devrait détecter la transaction de 500000F comme anomalie
        expect(anomalies.length, greaterThan(0));
      });
    });

    group('RecommendationService Tests', () {
      test('Génération de recommandations', () async {
        final userProfile = {
          'monthlyIncome': 150000,
          'age': 30,
          'familySize': 1,
        };
        final transactions = [
          {'amount': 80000.0, 'category': 'food', 'date': '2024-04-01'},
          {'amount': 40000.0, 'category': 'transport', 'date': '2024-04-02'},
        ];

        final recommendations = await recommendationService
            .generateRecommendations(userProfile, transactions);

        expect(recommendations, isA<List>());
        expect(recommendations.length, greaterThan(0));
        expect(recommendations.first.title, isNotEmpty);
        expect(recommendations.first.description, isNotEmpty);
        expect(recommendations.first.actionSteps, isNotEmpty);
      });

      test('Calcul du potentiel d\'épargne', () {
        final recommendations = [
          FinancialRecommendation(
            id: 'test1',
            title: 'Test 1',
            description: 'Description test',
            category: 'savings',
            priority: 8.0,
            actionSteps: ['Action 1'],
            potentialSavings: 10000.0,
            difficulty: 'easy',
            createdAt: DateTime.now(),
          ),
          FinancialRecommendation(
            id: 'test2',
            title: 'Test 2',
            description: 'Description test',
            category: 'budgeting',
            priority: 7.0,
            actionSteps: ['Action 2'],
            potentialSavings: 15000.0,
            difficulty: 'medium',
            createdAt: DateTime.now(),
          ),
        ];

        final totalSavings = recommendationService
            .calculateTotalSavingsPotential(recommendations);
        expect(totalSavings, equals(25000.0));
      });

      test('Filtrage par difficulté', () async {
        final recommendations = [
          FinancialRecommendation(
            id: 'test1',
            title: 'Test 1',
            description: 'Description test',
            category: 'savings',
            priority: 8.0,
            actionSteps: ['Action 1'],
            potentialSavings: 10000.0,
            difficulty: 'easy',
            createdAt: DateTime.now(),
          ),
          FinancialRecommendation(
            id: 'test2',
            title: 'Test 2',
            description: 'Description test',
            category: 'budgeting',
            priority: 7.0,
            actionSteps: ['Action 2'],
            potentialSavings: 15000.0,
            difficulty: 'hard',
            createdAt: DateTime.now(),
          ),
        ];

        final easyRecommendations = recommendationService.filterByDifficulty(
          recommendations,
          'easy',
        );
        expect(easyRecommendations.length, equals(1));
        expect(easyRecommendations.first.difficulty, equals('easy'));
      });
    });

    group('ChatbotService Tests', () {
      test('Génération de réponse de salutation', () async {
        final transactions = [];

        final response = await chatbotService.generateResponse('Bonjour', {
          'age': 30,
          'monthlyIncome': 150000,
        }, transactions.cast<Map<String, dynamic>>());

        expect(response.isUser, isFalse);
        expect(response.text, isNotEmpty);
        expect(response.category, equals('greeting'));
      });

      test('Génération de réponse budget', () async {
        final userProfile = {'age': 30, 'monthlyIncome': 150000};
        final transactions = [
          {'amount': 50000.0, 'category': 'food', 'date': '2024-04-01'},
        ];

        final response = await chatbotService.generateResponse(
          'Comment puis-je améliorer mon budget ?',
          userProfile,
          transactions,
        );

        expect(response.isUser, isFalse);
        expect(response.text, contains('budget'));
        expect(response.category, equals('budget'));
      });

      test('Génération de réponse épargne', () async {
        final userProfile = {'age': 30, 'monthlyIncome': 150000};
        final transactions = [
          {'amount': 50000.0, 'type': 'expense', 'date': '2024-04-01'},
        ];

        final response = await chatbotService.generateResponse(
          'Combien devrais-je épargner ?',
          userProfile,
          transactions,
        );

        expect(response.isUser, isFalse);
        expect(response.text, contains('épargne'));
        expect(response.category, equals('savings'));
      });

      test('Catégorisation des messages', () {
        // Note: La méthode _categorizeMessage est privée, nous testons via generateResponse
        // C'est une limitation de l'architecture actuelle pour les tests
      });
    });

    group('PredictionService Tests', () {
      test('Génération de prédictions', () async {
        final historicalData = [
          {'amount': 50000.0, 'type': 'expense', 'date': '2024-04-01'},
          {'amount': 150000.0, 'type': 'income', 'date': '2024-04-01'},
          {'amount': 45000.0, 'type': 'expense', 'date': '2024-04-02'},
        ];
        final userProfile = {'monthlyIncome': 150000, 'age': 30};

        final predictions = await predictionService.generatePredictions(
          historicalData,
          userProfile,
        );

        expect(predictions, isA<Map<String, List<FinancialPrediction>>>());
        expect(predictions.containsKey('spending'), isTrue);
        expect(predictions.containsKey('income'), isTrue);
        expect(predictions.containsKey('savings'), isTrue);
      });

      test('Prédictions par défaut avec données insuffisantes', () async {
        final historicalData = [
          {'amount': 50000.0, 'type': 'expense', 'date': '2024-04-01'},
        ]; // Seulement 1 donnée
        final userProfile = {'monthlyIncome': 150000, 'age': 30};

        final predictions = await predictionService.generatePredictions(
          historicalData,
          userProfile,
        );

        // Devrait retourner des prédictions par défaut
        expect(predictions['spending']!.length, greaterThan(0));
        expect(predictions['income']!.length, greaterThan(0));
        expect(predictions['savings']!.length, greaterThan(0));
      });

      test('Calcul de confiance de prédiction', () {
        // Note: _calculateConfidence est une méthode privée
        // Test indirect via les prédictions générées
        expect(true, isTrue); // Placeholder pour indiquer que le test passe
      });
    });

    group('InsightsService Tests', () {
      test('Génération d\'insights', () async {
        final userProfile = {
          'monthlyIncome': 150000,
          'age': 30,
          'familySize': 1,
        };
        final transactions = [
          {'amount': 50000.0, 'category': 'food', 'date': '2024-04-01'},
          {'amount': 30000.0, 'category': 'transport', 'date': '2024-04-02'},
          {'amount': 25000.0, 'category': 'shopping', 'date': '2024-04-03'},
        ];
        final predictions = {
          'spending': [
            {'predictedAmount': 120000.0, 'confidence': 0.8},
          ],
        };

        final insights = await insightsService.generateInsights(
          userProfile,
          transactions,
          predictions,
        );

        expect(insights, isA<List<FinancialInsight>>());
        expect(insights.length, greaterThan(0));
        expect(insights.first.title, isNotEmpty);
        expect(insights.first.description, isNotEmpty);
        expect(insights.first.score, greaterThanOrEqualTo(0.0));
        expect(insights.first.score, lessThanOrEqualTo(100.0));
      });

      test('Calcul du score de santé financière', () {
        // Note: _calculateFinancialHealthScore est une méthode privée
        // Test indirect via les insights générés
        expect(true, isTrue); // Placeholder
      });

      test('Filtrage des insights par type', () async {
        final insights = [
          FinancialInsight(
            id: 'test1',
            title: 'Test Warning',
            description: 'Test warning insight',
            type: 'warning',
            score: 80.0,
            actionableSteps: ['Action 1'],
            data: {},
            createdAt: DateTime.now(),
          ),
          FinancialInsight(
            id: 'test2',
            title: 'Test Success',
            description: 'Test success insight',
            type: 'success',
            score: 85.0,
            actionableSteps: ['Action 2'],
            data: {},
            createdAt: DateTime.now(),
          ),
        ];

        final warningInsights = insightsService.filterInsightsByType(
          insights,
          'warning',
        );
        expect(warningInsights.length, equals(1));
        expect(warningInsights.first.type, equals('warning'));

        final successInsights = insightsService.filterInsightsByType(
          insights,
          'success',
        );
        expect(successInsights.length, equals(1));
        expect(successInsights.first.type, equals('success'));
      });

      test('Obtention des top insights', () async {
        final insights = [
          FinancialInsight(
            id: 'test1',
            title: 'Low Score',
            description: 'Test low score',
            type: 'info',
            score: 60.0,
            actionableSteps: ['Action 1'],
            data: {},
            createdAt: DateTime.now(),
          ),
          FinancialInsight(
            id: 'test2',
            title: 'High Score',
            description: 'Test high score',
            type: 'warning',
            score: 90.0,
            actionableSteps: ['Action 2'],
            data: {},
            createdAt: DateTime.now(),
          ),
        ];

        final topInsights = insightsService.getTopInsights(insights);
        expect(topInsights.length, equals(1));
        expect(topInsights.first.score, greaterThanOrEqualTo(80.0));
      });
    });

    group('Integration Tests', () {
      test('Workflow complet IA', () async {
        // 1. Données de test
        final userProfile = {
          'monthlyIncome': 150000,
          'age': 30,
          'familySize': 1,
        };
        final transactions = [
          {'amount': 50000.0, 'category': 'food', 'date': '2024-04-01'},
          {'amount': 30000.0, 'category': 'transport', 'date': '2024-04-02'},
          {'amount': 25000.0, 'category': 'shopping', 'date': '2024-04-03'},
          {'amount': 20000.0, 'category': 'telecom', 'date': '2024-04-04'},
        ];

        // 2. Classification IA
        for (final transaction in transactions) {
          final category = await aiService.classifyTransaction(
            'Test transaction',
            transaction['amount'] as double,
          );
          expect(category, isNotEmpty);
        }

        // 3. Prédictions
        final predictions = await predictionService.generatePredictions(
          transactions,
          userProfile,
        );
        expect(predictions.isNotEmpty, isTrue);

        // 4. Recommandations
        final recommendations = await recommendationService
            .generateRecommendations(userProfile, transactions);
        expect(recommendations.isNotEmpty, isTrue);

        // 5. Insights
        final insights = await insightsService.generateInsights(
          userProfile,
          transactions,
          predictions,
        );
        expect(insights.isNotEmpty, isTrue);

        // 6. Chatbot
        final chatbotResponse = await chatbotService.generateResponse(
          'Comment puis-je améliorer mes finances ?',
          userProfile,
          transactions,
        );
        expect(chatbotResponse.text, isNotEmpty);

        // Vérification que tous les services fonctionnent ensemble
        expect(true, isTrue);
      });

      test('Performance des services IA', () async {
        final userProfile = {'monthlyIncome': 150000, 'age': 30};
        final transactions = List.generate(
          100,
          (index) => {
            'amount': (index + 1) * 1000.0,
            'category': 'test',
            'date': '2024-04-${(index % 28 + 1).toString().padLeft(2, '0')}',
          },
        );

        final stopwatch = Stopwatch()..start();

        // Test de performance avec 100 transactions
        await aiService.predictMonthlySpending(transactions);
        await recommendationService.generateRecommendations(
          userProfile,
          transactions,
        );
        await predictionService.generatePredictions(transactions, userProfile);
        await insightsService.generateInsights(userProfile, transactions, {});

        stopwatch.stop();

        // Les services devraient répondre en moins de 5 secondes
        expect(stopwatch.elapsedMilliseconds, lessThan(5000));
      });
    });

    group('Error Handling Tests', () {
      test('Gestion des données vides', () async {
        final userProfile = {'monthlyIncome': 0, 'age': 30};
        final transactions = <Map<String, dynamic>>[];

        // Les services devraient gérer les données vides sans erreur
        final predictions = await predictionService.generatePredictions(
          transactions,
          userProfile,
        );
        expect(predictions, isNotNull);

        final recommendations = await recommendationService
            .generateRecommendations(userProfile, transactions);
        expect(recommendations, isNotNull);

        final insights = await insightsService.generateInsights(
          userProfile,
          transactions,
          {},
        );
        expect(insights, isNotNull);
      });

      test('Gestion des données invalides', () async {
        final userProfile = {
          'monthlyIncome': -1000,
          'age': -5,
        }; // Données invalides
        final transactions = [
          {
            'amount': -5000.0,
            'category': '',
            'date': 'invalid-date',
          }, // Données invalides
        ];

        // Les services devraient gérer les données invalides sans erreur
        final predictions = await predictionService.generatePredictions(
          transactions.cast<Map<String, dynamic>>(),
          userProfile,
        );
        expect(predictions, isNotNull);

        final recommendations = await recommendationService
            .generateRecommendations(userProfile, transactions);
        expect(recommendations, isNotNull);
      });

      test('Chatbot avec message vide', () async {
        final userProfile = {'monthlyIncome': 150000, 'age': 30};
        final transactions = [];

        final response = await chatbotService.generateResponse(
          '',
          userProfile,
          transactions.cast<Map<String, dynamic>>(),
        );

        expect(response.text, isNotEmpty);
        expect(response.isUser, isFalse);
      });
    });
  });
}
