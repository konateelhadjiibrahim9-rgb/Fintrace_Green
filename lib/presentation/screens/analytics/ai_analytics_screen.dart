import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fin_trace/core/constants/app_colors.dart';
import 'package:fin_trace/data/models/ai_insight_model.dart';
import 'package:fin_trace/presentation/providers/ai_provider.dart';
import 'package:fin_trace/presentation/providers/transaction_provider.dart';
import 'package:fin_trace/presentation/widgets/ai_error_state.dart';
import 'package:fin_trace/presentation/providers/subscription_provider.dart';
import 'package:fin_trace/presentation/widgets/main_layout.dart';
import 'package:fin_trace/presentation/widgets/premium_aware_widget.dart';
import 'package:intl/intl.dart';

class AIAnalyticsScreen extends ConsumerStatefulWidget {
  const AIAnalyticsScreen({super.key});

  @override
  ConsumerState<AIAnalyticsScreen> createState() => _AIAnalyticsScreenState();
}

class _AIAnalyticsScreenState extends ConsumerState<AIAnalyticsScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!ref.watch(isPremiumUserProvider)) {
      return const PremiumOnlyFeature(
        featureName: 'Analyses IA',
        child: SizedBox.shrink(),
      );
    }
    return MainLayout(
      title: 'Analyses IA',
      selectedIndex: 3,
      child: Column(
        children: [
          Container(
            color: AppColors.primaryColor,
            child: TabBar(
              controller: _tabController,
              indicatorColor: Colors.white,
              labelColor: Colors.white,
              unselectedLabelColor: Colors.white70,
              isScrollable: true,
              tabs: const [
                Tab(text: 'Insights'),
                Tab(text: 'Prédictions'),
                Tab(text: 'Tendances'),
                Tab(text: 'Conseils'),
              ],
            ),
          ),
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: [
                _buildInsightsTab(),
                _buildPredictionsTab(),
                _buildPatternsTab(),
                _buildRecommendationsTab(),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInsightsTab() {
    final insightsAsync = ref.watch(aiInsightsProvider);

    return insightsAsync.when(
      data: (insights) {
        if (insights.isEmpty) {
          return _buildEmptyAnalysisState(
            icon: Icons.lightbulb_outline,
            title: 'Aucun insight généré',
            subtitle:
                'Les données disponibles ne font ressortir aucun signal particulier pour le moment.',
          );
        }

        return RefreshIndicator(
          onRefresh: () async {
            ref.invalidate(aiInsightsProvider);
          },
          child: ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: insights.length,
            itemBuilder: (context, index) {
              final insight = insights[index];
              return _buildInsightCard(insight);
            },
          ),
        );
      },
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (error, stack) => AIErrorState(
        error: error,
        onRetry: () => ref.invalidate(aiInsightsProvider),
      ),
    );
  }

  Widget _buildInsightCard(AIInsightModel insight) {
    Color priorityColor;
    IconData priorityIcon;

    switch (insight.priority) {
      case InsightPriority.critical:
        priorityColor = Colors.red;
        priorityIcon = Icons.error;
        break;
      case InsightPriority.high:
        priorityColor = Colors.orange;
        priorityIcon = Icons.warning;
        break;
      case InsightPriority.medium:
        priorityColor = Colors.blue;
        priorityIcon = Icons.info;
        break;
      case InsightPriority.low:
        priorityColor = Colors.green;
        priorityIcon = Icons.check_circle;
        break;
    }

    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(priorityIcon, color: priorityColor, size: 24),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    insight.title,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              insight.description,
              style: TextStyle(fontSize: 14, color: Colors.grey[700]),
            ),
            if (insight.potentialSavings != null) ...[
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.green[50],
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.green),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.savings, color: Colors.green, size: 20),
                    const SizedBox(width: 8),
                    Text(
                      'Économies potentielles: ${NumberFormat.currency(locale: 'fr_FR', symbol: 'FCFA', decimalDigits: 0).format(insight.potentialSavings)}',
                      style: const TextStyle(
                        color: Colors.green,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
            ],
            if (insight.actionableSteps.isNotEmpty) ...[
              const SizedBox(height: 12),
              const Text(
                'Actions recommandées:',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
              ),
              const SizedBox(height: 8),
              ...insight.actionableSteps.map(
                (step) => Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('• ', style: TextStyle(fontSize: 16)),
                      Expanded(
                        child: Text(
                          step,
                          style: TextStyle(
                            fontSize: 13,
                            color: Colors.grey[700],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildPredictionsTab() {
    final predictionAsync = ref.watch(financialPredictionProvider);

    return predictionAsync.when(
      data: (prediction) {
        if (prediction == null || prediction.confidence == 0) {
          return _buildEmptyAnalysisState(
            icon: Icons.trending_up,
            title: 'Historique insuffisant pour une prévision',
            subtitle:
                'Ajoutez des transactions récentes pour obtenir une estimation.',
          );
        }

        final currencyFormat = NumberFormat.currency(
          locale: 'fr_FR',
          symbol: 'FCFA',
          decimalDigits: 0,
        );

        return SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Icon(Icons.calendar_today, size: 20),
                          const SizedBox(width: 8),
                          Text(
                            'Prévisions pour ${DateFormat('MMMM yyyy', 'fr_FR').format(prediction.predictionDate)}',
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 20),
                      _buildPredictionRow(
                        'Revenus prévus',
                        prediction.predictedIncome,
                        Colors.green,
                        Icons.arrow_upward,
                      ),
                      const SizedBox(height: 12),
                      _buildPredictionRow(
                        'Dépenses prévues',
                        prediction.predictedExpenses,
                        Colors.red,
                        Icons.arrow_downward,
                      ),
                      const Divider(height: 32),
                      _buildPredictionRow(
                        'Solde prévu',
                        prediction.predictedBalance,
                        prediction.predictedBalance >= 0
                            ? Colors.green
                            : Colors.red,
                        prediction.predictedBalance >= 0
                            ? Icons.trending_up
                            : Icons.trending_down,
                      ),
                      const SizedBox(height: 20),
                      LinearProgressIndicator(
                        value: prediction.confidence,
                        backgroundColor: Colors.grey[200],
                        valueColor: AlwaysStoppedAnimation<Color>(
                          prediction.confidence > 0.7
                              ? Colors.green
                              : Colors.orange,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Confiance: ${(prediction.confidence * 100).round()}%',
                        style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              if (prediction.categoryPredictions.isNotEmpty) ...[
                const Text(
                  'Prévisions par catégorie',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 12),
                ...prediction.categoryPredictions.entries.map((entry) {
                  return Card(
                    margin: const EdgeInsets.only(bottom: 8),
                    child: ListTile(
                      leading: const Icon(Icons.category),
                      title: Text(entry.key),
                      trailing: Text(
                        currencyFormat.format(entry.value),
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                    ),
                  );
                }),
              ],
              const SizedBox(height: 16),
              Card(
                color: Colors.blue[50],
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Row(
                        children: [
                          Icon(Icons.info_outline, color: Colors.blue),
                          SizedBox(width: 8),
                          Text(
                            'Hypothèses',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              color: Colors.blue,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      ...prediction.assumptions.map(
                        (assumption) => Padding(
                          padding: const EdgeInsets.only(bottom: 4),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text('• '),
                              Expanded(child: Text(assumption)),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (error, stack) => AIErrorState(
        error: error,
        onRetry: () => ref.invalidate(financialPredictionProvider),
      ),
    );
  }

  Widget _buildPredictionRow(
    String label,
    double amount,
    Color color,
    IconData icon,
  ) {
    final currencyFormat = NumberFormat.currency(
      locale: 'fr_FR',
      symbol: 'FCFA',
      decimalDigits: 0,
    );

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Row(
          children: [
            Icon(icon, size: 20, color: color),
            const SizedBox(width: 8),
            Text(label, style: const TextStyle(fontSize: 16)),
          ],
        ),
        Text(
          currencyFormat.format(amount),
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: color,
          ),
        ),
      ],
    );
  }

  Widget _buildPatternsTab() {
    final patternsAsync = ref.watch(spendingPatternsProvider);

    return patternsAsync.when(
      data: (patterns) {
        if (patterns.isEmpty) {
          return _buildEmptyAnalysisState(
            icon: Icons.show_chart,
            title: 'Aucune tendance détectée',
            subtitle:
                'Les données disponibles ne font ressortir aucune tendance pour le moment.',
          );
        }

        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: patterns.length,
          itemBuilder: (context, index) {
            final pattern = patterns[index];
            return _buildPatternCard(pattern);
          },
        );
      },
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (error, stack) => AIErrorState(
        error: error,
        onRetry: () => ref.invalidate(spendingPatternsProvider),
      ),
    );
  }

  Widget _buildPatternCard(SpendingPattern pattern) {
    Color trendColor;
    IconData trendIcon;
    String trendText;

    switch (pattern.trend) {
      case 'increasing':
        trendColor = Colors.red;
        trendIcon = Icons.trending_up;
        trendText = 'En hausse';
        break;
      case 'decreasing':
        trendColor = Colors.green;
        trendIcon = Icons.trending_down;
        trendText = 'En baisse';
        break;
      default:
        trendColor = Colors.blue;
        trendIcon = Icons.trending_flat;
        trendText = 'Stable';
    }

    final currencyFormat = NumberFormat.currency(
      locale: 'fr_FR',
      symbol: 'FCFA',
      decimalDigits: 0,
    );

    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    pattern.category,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: trendColor.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: trendColor),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(trendIcon, size: 16, color: trendColor),
                      const SizedBox(width: 4),
                      Text(
                        trendText,
                        style: TextStyle(
                          color: trendColor,
                          fontWeight: FontWeight.bold,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Montant moyen',
                      style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      currencyFormat.format(pattern.averageAmount),
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      'Fréquence',
                      style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${pattern.frequency} transactions',
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRecommendationsTab() {
    final recommendationsAsync = ref.watch(aiRecommendationsProvider);

    return recommendationsAsync.when(
      data: (recommendations) {
        if (recommendations.isEmpty) {
          return _buildEmptyAnalysisState(
            icon: Icons.thumb_up_outlined,
            title: 'Aucun conseil disponible',
            subtitle:
                'Les données disponibles ne nécessitent pas de recommandation particulière.',
          );
        }

        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: recommendations.length,
          itemBuilder: (context, index) {
            final recommendation = recommendations[index];
            return _buildRecommendationCard(recommendation);
          },
        );
      },
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (error, stack) => AIErrorState(
        error: error,
        onRetry: () => ref.invalidate(aiRecommendationsProvider),
      ),
    );
  }

  Widget _buildRecommendationCard(AIRecommendation recommendation) {
    final currencyFormat = NumberFormat.currency(
      locale: 'fr_FR',
      symbol: 'FCFA',
      decimalDigits: 0,
    );

    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: AppColors.primaryColor.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(Icons.lightbulb, color: AppColors.primaryColor),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    recommendation.title,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              recommendation.description,
              style: TextStyle(fontSize: 14, color: Colors.grey[700]),
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.green[50],
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                children: [
                  const Icon(Icons.savings, color: Colors.green, size: 20),
                  const SizedBox(width: 8),
                  Text(
                    'Économies: ${currencyFormat.format(recommendation.potentialSavings)}',
                    style: const TextStyle(
                      color: Colors.green,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            const Text(
              'Plan d\'action:',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
            ),
            const SizedBox(height: 8),
            ...recommendation.steps.asMap().entries.map((entry) {
              return Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 24,
                      height: 24,
                      decoration: BoxDecoration(
                        color: AppColors.primaryColor,
                        shape: BoxShape.circle,
                      ),
                      child: Center(
                        child: Text(
                          '${entry.key + 1}',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        entry.value,
                        style: TextStyle(fontSize: 13, color: Colors.grey[700]),
                      ),
                    ),
                  ],
                ),
              );
            }),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState({
    required IconData icon,
    required String title,
    required String subtitle,
  }) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 80, color: Colors.grey[300]),
            const SizedBox(height: 16),
            Text(
              title,
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: Colors.grey[600],
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              subtitle,
              style: TextStyle(fontSize: 14, color: Colors.grey[500]),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyAnalysisState({
    required IconData icon,
    required String title,
    required String subtitle,
  }) {
    final transactionsAsync = ref.watch(recentTransactionsProvider);
    return transactionsAsync.when(
      data: (transactions) => _buildEmptyState(
        icon: icon,
        title: transactions.isEmpty
            ? 'Pas encore de données financières'
            : title,
        subtitle: transactions.isEmpty
            ? 'Ajoutez une transaction pour commencer vos analyses locales.'
            : subtitle,
      ),
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (error, stack) => AIErrorState(
        error: error,
        onRetry: () => ref.invalidate(recentTransactionsProvider),
      ),
    );
  }
}
