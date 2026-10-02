import 'dart:math';
import '../../core/utils/app_logger.dart';

double _readFiniteDouble(Object? value, String field) {
  if (value is! num || !value.toDouble().isFinite) {
    throw FormatException('$field doit être un nombre fini');
  }
  return value.toDouble();
}

/// Modèle de tendance financière
class FinancialTrend {
  final String direction; // 'increasing', 'decreasing', 'stable'
  final double changeRate; // Taux de changement en %
  final double volatility; // Volatilité des données
  final List<double> values; // Valeurs historiques

  FinancialTrend({
    required this.direction,
    required this.changeRate,
    required this.volatility,
    required this.values,
  });
}

/// Modèle de prédiction financière
class FinancialPrediction {
  final String id;
  final String type; // 'spending', 'income', 'savings'
  final String period; // 'daily', 'weekly', 'monthly'
  final DateTime predictedDate;
  final double predictedAmount;
  final double confidence; // 0-1
  final List<String> factors;
  final Map<String, dynamic> metadata;

  FinancialPrediction({
    required this.id,
    required this.type,
    required this.period,
    required this.predictedDate,
    required this.predictedAmount,
    required this.confidence,
    required this.factors,
    required this.metadata,
  });

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'type': type,
      'period': period,
      'predictedDate': predictedDate.toIso8601String(),
      'predictedAmount': predictedAmount,
      'confidence': confidence,
      'factors': factors,
      'metadata': metadata,
    };
  }

  factory FinancialPrediction.fromJson(Map<String, dynamic> json) {
    return FinancialPrediction(
      id: json['id'],
      type: json['type'],
      period: json['period'],
      predictedDate: DateTime.parse(json['predictedDate']),
      predictedAmount: json['predictedAmount'].toDouble(),
      confidence: json['confidence'].toDouble(),
      factors: List<String>.from(json['factors']),
      metadata: json['metadata'],
    );
  }
}

/// Service de prédiction financière avancée
class PredictionService {
  static const int _minDataPoints = 7; // Minimum 7 jours de données

  /// Génère des prédictions financières complètes
  Future<Map<String, List<FinancialPrediction>>> generatePredictions(
    List<Map<String, dynamic>> historicalData,
    Map<String, dynamic> userProfile,
  ) async {
    try {
      AppLogger.info('🔮 Génération des prédictions financières...');

      final predictions = <String, List<FinancialPrediction>>{
        'spending': [],
        'income': [],
        'savings': [],
      };

      if (historicalData.length < _minDataPoints) {
        AppLogger.warning('⚠️ Données insuffisantes pour les prédictions');
        return _getDefaultPredictions(userProfile);
      }

      // Analyser les tendances de dépenses
      final spendingTrend = _analyzeSpendingTrend(historicalData);
      predictions['spending'] = _generateSpendingPredictions(spendingTrend);

      // Analyser les tendances de revenus
      final incomeData = historicalData
          .where((d) => d['type'] == 'income')
          .toList();

      if (incomeData.isNotEmpty) {
        final incomeTrend = _analyzeIncomeTrend(incomeData);

        for (int i = 1; i <= 3; i++) {
          final predictionDate = DateTime(
            DateTime.now().year,
            DateTime.now().month + i,
            1,
          );
          final predictedAmount = _predictMonthlyIncome(
            incomeTrend,
            predictionDate,
          );
          final confidence = _calculateConfidence(incomeTrend, i * 30);

          predictions['income']!.add(
            FinancialPrediction(
              id: 'income_monthly_${predictionDate.millisecondsSinceEpoch}',
              type: 'income',
              period: 'monthly',
              predictedDate: predictionDate,
              predictedAmount: predictedAmount,
              confidence: confidence,
              factors: _getIncomeFactors(incomeTrend),
              metadata: {
                'trend': incomeTrend.direction,
                'volatility': _calculateVolatility(incomeTrend.values),
                'dataPoints': incomeData.length,
              },
            ),
          );
        }
      }

      // Calculer l'épargne historique
      final savingsData = <Map<String, dynamic>>[];

      // Grouper par mois et calculer l'épargne
      final monthlyData = <String, Map<String, dynamic>>{};
      for (final entry in historicalData) {
        final month = entry['date'].toString().substring(0, 7);
        if (!monthlyData.containsKey(month)) {
          monthlyData[month] = {'income': 0.0, 'expense': 0.0};
        }

        if (entry['type'] == 'income') {
          monthlyData[month]!['income'] += _readFiniteDouble(
            entry['amount'],
            'amount',
          );
        } else {
          monthlyData[month]!['expense'] += _readFiniteDouble(
            entry['amount'],
            'amount',
          );
        }
      }

      for (final month in monthlyData.keys) {
        final data = monthlyData[month]!;
        final savings = data['income'] - data['expense'];
        if (savings > 0) {
          savingsData.add({
            'month': month,
            'savings': savings,
            'income': data['income'],
            'expense': data['expense'],
          });
        }
      }

      if (savingsData.isNotEmpty) {
        final savingsTrend = _analyzeSavingsTrend(savingsData);
        predictions['savings'] = _generateSavingsPredictions(savingsTrend);
      }

      AppLogger.info('✅ Prédictions générées avec succès');
      return predictions;
    } catch (e) {
      AppLogger.error('❌ Erreur génération prédictions', e, StackTrace.current);
      return _getDefaultPredictions(userProfile);
    }
  }

  /// Analyse les tendances de dépenses
  FinancialTrend _analyzeSpendingTrend(List<Map<String, dynamic>> data) {
    final spendingData = data.where((d) => d['type'] == 'expense').toList();
    if (spendingData.isEmpty) {
      return FinancialTrend(
        direction: 'stable',
        changeRate: 0.0,
        volatility: 0.0,
        values: [],
      );
    }

    final values = spendingData
        .map((d) => _readFiniteDouble(d['amount'], 'amount'))
        .toList();
    values.sort();

    if (values.length < 2) {
      return FinancialTrend(
        direction: 'stable',
        changeRate: 0.0,
        volatility: 0.0,
        values: values,
      );
    }

    final split = max(1, values.length ~/ 2);
    final recent = values.take(split).toList();
    final older = values.skip(split).toList();

    final recentAvg = recent.reduce((a, b) => a + b) / recent.length;
    final olderAvg = older.reduce((a, b) => a + b) / older.length;

    final changeRate = recentAvg > 0
        ? ((recentAvg - olderAvg) / olderAvg) * 100
        : 0.0;
    final direction = changeRate > 5
        ? 'increasing'
        : changeRate < -5
        ? 'decreasing'
        : 'stable';

    return FinancialTrend(
      direction: direction,
      changeRate: changeRate,
      volatility: _calculateVolatility(values),
      values: values,
    );
  }

  /// Analyse les tendances de revenus
  FinancialTrend _analyzeIncomeTrend(List<Map<String, dynamic>> data) {
    final values = data
        .map((d) => _readFiniteDouble(d['amount'], 'amount'))
        .toList();
    values.sort();

    if (values.length < 2) {
      return FinancialTrend(
        direction: 'stable',
        changeRate: 0.0,
        volatility: 0.0,
        values: values,
      );
    }

    final split = max(1, values.length ~/ 2);
    final recent = values.take(split).toList();
    final older = values.skip(split).toList();

    final recentAvg = recent.reduce((a, b) => a + b) / recent.length;
    final olderAvg = older.reduce((a, b) => a + b) / older.length;

    final changeRate = recentAvg > 0
        ? ((recentAvg - olderAvg) / olderAvg) * 100
        : 0.0;
    final direction = changeRate > 5
        ? 'increasing'
        : changeRate < -5
        ? 'decreasing'
        : 'stable';

    return FinancialTrend(
      direction: direction,
      changeRate: changeRate,
      volatility: _calculateVolatility(values),
      values: values,
    );
  }

  /// Analyse les tendances d'épargne
  FinancialTrend _analyzeSavingsTrend(List<Map<String, dynamic>> data) {
    final values = data
        .map((d) => _readFiniteDouble(d['savings'], 'savings'))
        .toList();
    values.sort();

    if (values.length < 2) {
      return FinancialTrend(
        direction: 'stable',
        changeRate: 0.0,
        volatility: 0.0,
        values: values,
      );
    }

    final split = max(1, values.length ~/ 2);
    final recent = values.take(split).toList();
    final older = values.skip(split).toList();

    final recentAvg = recent.reduce((a, b) => a + b) / recent.length;
    final olderAvg = older.reduce((a, b) => a + b) / older.length;

    final changeRate = recentAvg > 0
        ? ((recentAvg - olderAvg) / olderAvg) * 100
        : 0.0;
    final direction = changeRate > 5
        ? 'increasing'
        : changeRate < -5
        ? 'decreasing'
        : 'stable';

    return FinancialTrend(
      direction: direction,
      changeRate: changeRate,
      volatility: _calculateVolatility(values),
      values: values,
    );
  }

  /// Génère les prédictions de dépenses
  List<FinancialPrediction> _generateSpendingPredictions(FinancialTrend trend) {
    final predictions = <FinancialPrediction>[];

    for (int i = 1; i <= 3; i++) {
      final predictionDate = DateTime(
        DateTime.now().year,
        DateTime.now().month + i,
        1,
      );

      double predictedAmount;
      if (trend.values.isNotEmpty) {
        final avg = trend.values.reduce((a, b) => a + b) / trend.values.length;
        final adjustment = trend.direction == 'increasing'
            ? avg * 0.02
            : trend.direction == 'decreasing'
            ? -avg * 0.02
            : 0;
        predictedAmount =
            avg + adjustment + (Random().nextDouble() - 0.5) * avg * 0.1;
      } else {
        predictedAmount = 50000.0 + (Random().nextDouble() - 0.5) * 10000.0;
      }

      predictions.add(
        FinancialPrediction(
          id: 'spending_monthly_${predictionDate.millisecondsSinceEpoch}',
          type: 'spending',
          period: 'monthly',
          predictedDate: predictionDate,
          predictedAmount: predictedAmount,
          confidence: _calculateConfidence(trend, i * 30),
          factors: _getSpendingFactors(trend),
          metadata: {
            'trend': trend.direction,
            'volatility': trend.volatility,
            'dataPoints': trend.values.length,
          },
        ),
      );
    }

    return predictions;
  }

  /// Génère les prédictions d'épargne
  List<FinancialPrediction> _generateSavingsPredictions(FinancialTrend trend) {
    final predictions = <FinancialPrediction>[];

    for (int i = 1; i <= 3; i++) {
      final predictionDate = DateTime(
        DateTime.now().year,
        DateTime.now().month + i,
        1,
      );

      double predictedAmount;
      if (trend.values.isNotEmpty) {
        final avg = trend.values.reduce((a, b) => a + b) / trend.values.length;
        final adjustment = trend.direction == 'increasing'
            ? avg * 0.03
            : trend.direction == 'decreasing'
            ? -avg * 0.02
            : 0;
        predictedAmount =
            avg + adjustment + (Random().nextDouble() - 0.5) * avg * 0.05;
      } else {
        predictedAmount = 10000.0 + (Random().nextDouble() - 0.5) * 5000.0;
      }

      predictions.add(
        FinancialPrediction(
          id: 'savings_monthly_${predictionDate.millisecondsSinceEpoch}',
          type: 'savings',
          period: 'monthly',
          predictedDate: predictionDate,
          predictedAmount: predictedAmount,
          confidence: _calculateConfidence(trend, i * 30),
          factors: _getSavingsFactors(trend),
          metadata: {
            'trend': trend.direction,
            'volatility': trend.volatility,
            'dataPoints': trend.values.length,
          },
        ),
      );
    }

    return predictions;
  }

  /// Prédit le revenu mensuel
  double _predictMonthlyIncome(FinancialTrend trend, DateTime date) {
    if (trend.values.isEmpty) return 150000.0;

    final baseIncome =
        trend.values.reduce((a, b) => a + b) / trend.values.length;
    final seasonalFactor = _getSeasonalFactor(date);
    final growthFactor = trend.direction == 'increasing'
        ? 1.02
        : trend.direction == 'decreasing'
        ? 0.98
        : 1.0;

    return baseIncome * seasonalFactor * growthFactor;
  }

  /// Calcule la confiance de la prédiction
  double _calculateConfidence(FinancialTrend trend, int daysAhead) {
    double baseConfidence = 0.8;

    // Réduire la confiance avec le temps
    baseConfidence -= (daysAhead / 90.0) * 0.3;

    // Ajuster selon la volatilité
    baseConfidence -= trend.volatility * 0.2;

    // Ajuster selon le nombre de points de données
    final dataPoints = trend.values.length;
    if (dataPoints < 10) baseConfidence -= 0.2;
    if (dataPoints < 20) baseConfidence -= 0.1;

    return baseConfidence.clamp(0.3, 0.95);
  }

  /// Calcule la volatilité
  double _calculateVolatility(List<double> values) {
    if (values.length < 2) return 0.0;

    final mean = values.reduce((a, b) => a + b) / values.length;
    final variance =
        values.map((x) => (x - mean) * (x - mean)).reduce((a, b) => a + b) /
        values.length;
    return variance > 0 ? sqrt(variance) : 0;
  }

  /// Facteur saisonnier
  double _getSeasonalFactor(DateTime date) {
    final month = date.month;
    if (month >= 11 || month <= 2) return 1.1; // Bonus de fin d'année
    if (month >= 6 && month <= 8) return 0.95; // Vacances d'été
    return 1.0;
  }

  /// Facteurs pour les dépenses
  List<String> _getSpendingFactors(FinancialTrend trend) {
    final factors = <String>[];

    if (trend.direction == 'increasing') {
      factors.addAll([
        'Tendance à la hausse détectée',
        'Révision budgétaire recommandée',
        'Surveillance des dépenses',
      ]);
    } else if (trend.direction == 'decreasing') {
      factors.addAll([
        'Bonne maîtrise des dépenses',
        'Maintien des habitudes positives',
        'Objectifs d\'épargne atteints',
      ]);
    }

    if (trend.volatility > 0.2) {
      factors.add('Volatilité élevée - besoin de stabilisation');
    }

    return factors;
  }

  /// Facteurs pour les revenus
  List<String> _getIncomeFactors(FinancialTrend trend) {
    final factors = <String>[];

    if (trend.direction == 'increasing') {
      factors.addAll([
        'Croissance de revenus détectée',
        'Opportunités d\'investissement',
        'Amélioration de carrière',
      ]);
    } else if (trend.direction == 'decreasing') {
      factors.addAll([
        'Baisse de revenus détectée',
        'Diversification recommandée',
        'Formation professionnelle',
      ]);
    }

    return factors;
  }

  /// Facteurs pour l'épargne
  List<String> _getSavingsFactors(FinancialTrend trend) {
    final factors = <String>[];

    if (trend.direction == 'increasing') {
      factors.addAll([
        'Capacité d\'épargne croissante',
        'Objectifs financiers atteignables',
        'Projets d\'investissement viables',
      ]);
    } else if (trend.direction == 'decreasing') {
      factors.addAll([
        'Baisse d\'épargne détectée',
        'Revue des objectifs nécessaire',
        'Consolidation des dettes recommandée',
      ]);
    }

    return factors;
  }

  /// Prédictions par défaut
  Map<String, List<FinancialPrediction>> _getDefaultPredictions(
    Map<String, dynamic> userProfile,
  ) {
    final monthlyIncomeValue = userProfile['monthlyIncome'];
    final monthlyIncome = monthlyIncomeValue is num
        ? monthlyIncomeValue.toDouble()
        : double.tryParse('$monthlyIncomeValue') ?? 150000.0;

    return {
      'spending': [
        FinancialPrediction(
          id: 'spending_default_1',
          type: 'spending',
          period: 'monthly',
          predictedDate: DateTime.now().add(const Duration(days: 30)),
          predictedAmount: monthlyIncome * 0.7,
          confidence: 0.6,
          factors: ['Basé sur le revenu par défaut'],
          metadata: {'default': true},
        ),
      ],
      'income': [
        FinancialPrediction(
          id: 'income_default_1',
          type: 'income',
          period: 'monthly',
          predictedDate: DateTime.now().add(const Duration(days: 30)),
          predictedAmount: monthlyIncome,
          confidence: 0.9,
          factors: ['Revenu mensuel fixe'],
          metadata: {'default': true},
        ),
      ],
      'savings': [
        FinancialPrediction(
          id: 'savings_default_1',
          type: 'savings',
          period: 'monthly',
          predictedDate: DateTime.now().add(const Duration(days: 30)),
          predictedAmount: monthlyIncome * 0.2,
          confidence: 0.7,
          factors: ['Objectif d\'épargne recommandé'],
          metadata: {'default': true},
        ),
      ],
    };
  }

  /// Sauvegarde les prédictions
  Future<void> savePredictions(
    String userId,
    Map<String, List<FinancialPrediction>> predictions,
  ) async {
    throw UnsupportedError(
      'Les prédictions Premium sont générées et persistées exclusivement par le backend.',
    );
  }

  /// Charge les prédictions sauvegardées
  Future<Map<String, List<FinancialPrediction>>> loadPredictions(
    String userId,
  ) async {
    try {
      AppLogger.info('📂 Chargement des prédictions pour: $userId');

      // Implémenter le chargement depuis Firestore
      return {};
    } catch (e) {
      AppLogger.error('❌ Erreur chargement prédictions', e, StackTrace.current);
      return {};
    }
  }
}
