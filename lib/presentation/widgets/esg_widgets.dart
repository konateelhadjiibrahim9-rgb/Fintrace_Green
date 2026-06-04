import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../providers/esg_provider.dart';

/// Widget pour afficher le score ESG
class ESGScoreWidget extends ConsumerWidget {
  const ESGScoreWidget({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final esgState = ref.watch(esgProvider);
    final score = esgState.score;

    if (score == null) {
      return const SizedBox.shrink();
    }

    return Card(
      margin: const EdgeInsets.all(16),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.eco, color: Colors.green[700], size: 28),
                const SizedBox(width: 12),
                Text(
                  'Score ESG',
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: Colors.green[700],
                  ),
                ),
                const Spacer(),
                Text(
                  '${score.overallScore.toStringAsFixed(1)}/100',
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: _getScoreColor(score.overallScore),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // Scores individuels
            _buildScoreRow(
              'Environnemental',
              score.environmentalScore,
              Colors.green,
            ),
            const SizedBox(height: 8),
            _buildScoreRow('Social', score.socialScore, Colors.blue),
            const SizedBox(height: 8),
            _buildScoreRow('Gouvernance', score.governanceScore, Colors.purple),
          ],
        ),
      ),
    );
  }

  Widget _buildScoreRow(String label, double score, Color color) {
    return Row(
      children: [
        SizedBox(
          width: 120,
          child: Text(label, style: const TextStyle(fontSize: 14)),
        ),
        Expanded(
          child: LinearProgressIndicator(
            value: score / 100,
            backgroundColor: Colors.grey[200],
            valueColor: AlwaysStoppedAnimation<Color>(color),
          ),
        ),
        const SizedBox(width: 8),
        SizedBox(
          width: 40,
          child: Text(
            score.toStringAsFixed(0),
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
        ),
      ],
    );
  }

  Color _getScoreColor(double score) {
    if (score >= 80) return Colors.green;
    if (score >= 60) return Colors.orange;
    return Colors.red;
  }
}

/// Widget pour afficher l'empreinte carbone par catégorie
class CarbonFootprintWidget extends ConsumerWidget {
  const CarbonFootprintWidget({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final esgState = ref.watch(esgProvider);
    final footprints = esgState.categoryFootprints;

    if (footprints.isEmpty) {
      return const SizedBox.shrink();
    }

    return Card(
      margin: const EdgeInsets.all(16),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.co2, color: Colors.brown[700], size: 28),
                const SizedBox(width: 12),
                Text(
                  'Empreinte Carbone',
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: Colors.brown[700],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // Liste des empreintes par catégorie
            ...footprints.entries.map((entry) {
              final category = entry.key;
              final footprint = entry.value;
              final isPositive = footprint >= 0;

              return Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Row(
                  children: [
                    Icon(
                      isPositive ? Icons.trending_up : Icons.trending_down,
                      color: isPositive ? Colors.red : Colors.green,
                      size: 16,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        category,
                        style: const TextStyle(fontSize: 14),
                      ),
                    ),
                    Text(
                      '${isPositive ? '+' : ''}${footprint.toStringAsFixed(1)} kg CO₂',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                        color: isPositive ? Colors.red : Colors.green,
                      ),
                    ),
                  ],
                ),
              );
            }),

            const SizedBox(height: 12),

            // Total
            Row(
              children: [
                const Spacer(),
                Builder(
                  builder: (context) {
                    final total = footprints.values.fold(
                      0.0,
                      (sum, val) => sum + val,
                    );
                    return Text(
                      'Total: ${total.toStringAsFixed(1)} kg CO₂/mois',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                        color: total > 0 ? Colors.red : Colors.green,
                      ),
                    );
                  },
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Widget pour les recommandations écologiques
class EcoRecommendationsWidget extends ConsumerWidget {
  const EcoRecommendationsWidget({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final esgState = ref.watch(esgProvider);
    final recommendations = esgState.recommendations;

    if (recommendations.isEmpty) {
      return const SizedBox.shrink();
    }

    return Card(
      margin: const EdgeInsets.all(16),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.lightbulb, color: Colors.amber[700], size: 28),
                const SizedBox(width: 12),
                Text(
                  'Recommandations Écologiques',
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: Colors.amber[700],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),

            ...recommendations.map((recommendation) {
              return Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(Icons.eco, color: Colors.green[600], size: 20),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        recommendation,
                        style: const TextStyle(fontSize: 14),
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
}

/// Widget pour les objectifs écologiques
class EcoGoalsWidget extends ConsumerWidget {
  const EcoGoalsWidget({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final esgState = ref.watch(esgProvider);
    final goals = esgState.ecoGoals;

    if (goals.isEmpty) {
      return const SizedBox.shrink();
    }

    return Card(
      margin: const EdgeInsets.all(16),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.flag, color: Colors.purple[700], size: 28),
                const SizedBox(width: 12),
                Text(
                  'Objectifs Écologiques',
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: Colors.purple[700],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),

            ...goals.entries.map((entry) {
              final category = entry.key;
              final goal = entry.value;

              return Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Row(
                  children: [
                    Icon(Icons.flag, color: Colors.purple[600], size: 20),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        category == 'global' ? 'Empreinte globale' : category,
                        style: const TextStyle(fontSize: 14),
                      ),
                    ),
                    Text(
                      '${goal.toStringAsFixed(1)} kg CO₂',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                        color: Colors.purple[600],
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
}

/// Widget pour la tendance de l'empreinte
class CarbonTrendWidget extends ConsumerWidget {
  const CarbonTrendWidget({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final esgState = ref.watch(esgProvider);
    final trend = esgState.trend;

    if (trend == null) {
      return const SizedBox.shrink();
    }

    Color trendColor = Colors.grey;
    IconData trendIcon = Icons.help;
    String trendText = 'Inconnu';

    // Déterminer la tendance en fonction du pourcentage
    if (trend.trendPercentage > 5) {
      trendColor = Colors.red;
      trendIcon = Icons.trending_up;
      trendText = 'En augmentation';
    } else if (trend.trendPercentage < -5) {
      trendColor = Colors.green;
      trendIcon = Icons.trending_down;
      trendText = 'En diminution';
    } else {
      trendColor = Colors.blue;
      trendIcon = Icons.trending_flat;
      trendText = 'Stable';
    }

    return Card(
      margin: const EdgeInsets.all(16),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Icon(trendIcon, color: trendColor, size: 32),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    trendText,
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: trendColor,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${trend.trendPercentage.toStringAsFixed(1)}% ce mois',
                    style: const TextStyle(fontSize: 14),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Widget complet pour le tableau de bord ESG
class ESGBashboardWidget extends ConsumerWidget {
  const ESGBashboardWidget({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final esgState = ref.watch(esgProvider);

    if (esgState.isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (esgState.error != null) {
      return Card(
        margin: const EdgeInsets.all(16),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Icon(Icons.error, color: Colors.red),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  esgState.error!,
                  style: const TextStyle(color: Colors.red),
                ),
              ),
              IconButton(
                onPressed: () {
                  ref.read(esgProvider.notifier).clearError();
                },
                icon: const Icon(Icons.close),
              ),
            ],
          ),
        ),
      );
    }

    return SingleChildScrollView(
      child: Column(
        children: [
          const ESGScoreWidget(),
          const CarbonTrendWidget(),
          const CarbonFootprintWidget(),
          const EcoGoalsWidget(),
          const EcoRecommendationsWidget(),
          const SizedBox(height: 80), // Padding pour le FAB
        ],
      ),
    );
  }
}

/// Bouton flottant pour rafraîchir les données ESG
class ESGRefreshFab extends ConsumerWidget {
  const ESGRefreshFab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final esgState = ref.watch(esgProvider);

    return FloatingActionButton(
      onPressed: esgState.isLoading
          ? null
          : () {
              ref.read(esgProvider.notifier).reset();
              // Re-déclencher le calcul
              ref.invalidate(esgTransactionsProvider);
            },
      backgroundColor: esgState.isLoading ? Colors.grey : Colors.green,
      child: esgState.isLoading
          ? const SizedBox(
              width: 24,
              height: 24,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                valueColor: AlwaysStoppedAnimation(Colors.white),
              ),
            )
          : const Icon(Icons.refresh),
    );
  }
}
