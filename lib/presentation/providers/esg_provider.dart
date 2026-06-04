import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../data/services/carbon_footprint_service.dart';
import '../../data/models/transaction_model.dart';
import '../../data/models/esg_score_model.dart';
import '../../data/models/carbon_footprint_model.dart';
import '../../data/repositories/firebase_transaction_repository.dart';
import '../providers/firebase_auth_provider.dart';
import '../providers/transaction_provider.dart';
import '../../core/utils/app_logger.dart';

/// État du provider ESG
class ESGState {
  final Map<String, double> categoryFootprints;
  final CarbonTrend? trend;
  final ESGScore? score;
  final List<String> recommendations;
  final Map<String, double> ecoGoals;
  final bool isLoading;
  final String? error;

  ESGState({
    this.categoryFootprints = const {},
    this.trend,
    this.score,
    this.recommendations = const [],
    this.ecoGoals = const {},
    this.isLoading = false,
    this.error,
  });

  ESGState copyWith({
    Map<String, double>? categoryFootprints,
    CarbonTrend? trend,
    ESGScore? score,
    List<String>? recommendations,
    Map<String, double>? ecoGoals,
    bool? isLoading,
    String? error,
  }) {
    return ESGState(
      categoryFootprints: categoryFootprints ?? this.categoryFootprints,
      trend: trend ?? this.trend,
      score: score ?? this.score,
      recommendations: recommendations ?? this.recommendations,
      ecoGoals: ecoGoals ?? this.ecoGoals,
      isLoading: isLoading ?? this.isLoading,
      error: error ?? this.error,
    );
  }
}

/// Provider pour les fonctionnalités ESG
class ESGProvider extends StateNotifier<ESGState> {
  final CarbonFootprintService _carbonService;
  final FirebaseTransactionRepository _transactionRepository;

  ESGProvider(this._carbonService, this._transactionRepository)
    : super(ESGState());

  /// Calculer l'empreinte carbone pour les transactions
  Future<void> calculateFootprints(List<TransactionModel> transactions) async {
    state = state.copyWith(isLoading: true, error: null);

    try {
      final footprints = _carbonService.getCategoryFootprints(transactions);

      state = state.copyWith(categoryFootprints: footprints, isLoading: false);

      AppLogger.info('Carbon footprints calculated successfully');
    } catch (e, stackTrace) {
      AppLogger.error('Error calculating footprints', e, stackTrace);
      state = state.copyWith(
        isLoading: false,
        error: 'Erreur lors du calcul de l\'empreinte carbone',
      );
    }
  }

  /// Calculer la tendance de l'empreinte
  Future<void> calculateTrend(
    List<TransactionModel> currentPeriod,
    List<TransactionModel> previousPeriod,
  ) async {
    try {
      final trend = _carbonService.getFootprintTrend(
        currentPeriod,
        DateTime.now().subtract(const Duration(days: 30)), // startDate
        DateTime.now(), // endDate
      );

      state = state.copyWith(trend: trend);

      AppLogger.info('Carbon trend calculated: ${trend.trendDescription}');
    } catch (e, stackTrace) {
      AppLogger.error('Error calculating trend', e, stackTrace);
      state = state.copyWith(error: 'Erreur lors du calcul de la tendance');
    }
  }

  /// Calculer le score ESG
  Future<void> calculateESGScore(String userId) async {
    try {
      final score = await _carbonService.calculateESGScore(userId);

      state = state.copyWith(score: score);

      AppLogger.info(
        'ESG score calculated: ${score.overallScore.toStringAsFixed(1)}/100',
      );
    } catch (e, stackTrace) {
      AppLogger.error('Error calculating ESG score', e, stackTrace);
      state = state.copyWith(error: 'Erreur lors du calcul du score ESG');
    }
  }

  /// Obtenir des recommandations écologiques
  Future<void> getRecommendations(String userId) async {
    try {
      final score = await _carbonService.calculateESGScore(userId);

      state = state.copyWith(recommendations: score.recommendations);

      AppLogger.info(
        'Eco recommendations generated: ${score.recommendations.length}',
      );
    } catch (e, stackTrace) {
      AppLogger.error('Error getting recommendations', e, stackTrace);
      state = state.copyWith(
        error: 'Erreur lors de la génération des recommandations',
      );
    }
  }

  /// Calculer les objectifs écologiques
  Future<void> calculateEcoGoals(String userId) async {
    try {
      // Objectifs écologiques par défaut
      final goals = <String, double>{
        'transport': 50.0, // Réduire l'empreinte transport de 50%
        'alimentation': 30.0, // Réduire l'empreinte alimentation de 30%
        'shopping': 25.0, // Réduire l'empreinte shopping de 25%
        'energy': 20.0, // Réduire l'empreinte énergie de 20%
      };

      state = state.copyWith(ecoGoals: goals);

      AppLogger.info('Eco goals calculated: ${goals.length} objectives');
    } catch (e, stackTrace) {
      AppLogger.error('Error calculating eco goals', e, stackTrace);
      state = state.copyWith(
        error: 'Erreur lors du calcul des objectifs écologiques',
      );
    }
  }

  /// Rafraîchir toutes les données ESG
  Future<void> refreshAllData(String userId) async {
    state = state.copyWith(isLoading: true);

    try {
      // Récupérer les transactions de l'utilisateur
      final transactions = await _transactionRepository.getTransactions(
        userId: userId,
        limit: 100,
      );

      // Calculer les empreintes par catégorie
      await calculateFootprints(transactions);

      await Future.wait([
        calculateESGScore(userId),
        getRecommendations(userId),
        calculateEcoGoals(userId),
      ]);

      state = state.copyWith(isLoading: false);
      AppLogger.info('All ESG data refreshed successfully');
    } catch (e, stackTrace) {
      AppLogger.error('Error refreshing ESG data', e, stackTrace);
      state = state.copyWith(
        isLoading: false,
        error: 'Erreur lors du rafraîchissement des données ESG',
      );
    }
  }

  /// Réinitialiser l'état
  void reset() {
    state = ESGState();
    AppLogger.info('ESG provider state reset');
  }

  /// Effacer les erreurs
  void clearError() {
    if (state.error != null) {
      state = state.copyWith(error: null);
    }
  }
}

/// Provider pour le service ESG
final esgServiceProvider = Provider<CarbonFootprintService>((ref) {
  return CarbonFootprintService();
});

/// Provider pour l'état ESG
final esgProvider = StateNotifierProvider<ESGProvider, ESGState>((ref) {
  final carbonService = ref.watch(esgServiceProvider);
  final transactionRepository = ref.watch(
    firebaseTransactionRepositoryProvider,
  );
  return ESGProvider(carbonService, transactionRepository);
});

/// Provider pour les données ESG combinées
class ESGData {
  final Map<String, double> footprints;
  final ESGScore score;
  final List<String> recommendations;
  final Map<String, double> goals;

  ESGData({
    required this.footprints,
    required this.score,
    required this.recommendations,
    required this.goals,
  });
}

/// Provider qui combine toutes les données ESG
final esgDataProvider = Provider<ESGData?>((ref) {
  final esgState = ref.watch(esgProvider);

  if (esgState.categoryFootprints.isEmpty ||
      esgState.score == null ||
      esgState.recommendations.isEmpty) {
    return null;
  }

  return ESGData(
    footprints: esgState.categoryFootprints,
    score: esgState.score!,
    recommendations: esgState.recommendations,
    goals: esgState.ecoGoals,
  );
});

/// Provider pour les transactions avec analyse ESG
final esgTransactionsProvider = Provider<Future<void>>((ref) async {
  final authState = ref.watch(firebaseAuthProvider);
  final user = authState.maybeWhen(data: (u) => u, orElse: () => null);

  if (user == null) return;

  final esgNotifier = ref.read(esgProvider.notifier);

  // Calculer toutes les données ESG
  final currentUser = ref.read(firebaseAuthProvider).value;
  if (currentUser != null) {
    await esgNotifier.refreshAllData(currentUser.uid);
  }
});
