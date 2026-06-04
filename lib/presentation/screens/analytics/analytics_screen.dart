import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fl_chart/fl_chart.dart';

import 'package:fin_trace/presentation/providers/statistics_provider.dart';
import 'package:fin_trace/presentation/providers/currency_conversion_provider.dart';
import 'package:fin_trace/presentation/providers/user_preferences_provider.dart';

class AnalyticsScreen extends ConsumerWidget {
  const AnalyticsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final statisticsAsync = ref.watch(statisticsProvider);
    final amountConverter = ref.watch(amountConverterProvider);
    final currency = ref.watch(currencyProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('📊 Analyses'), centerTitle: true),
      body: statisticsAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, st) => Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.error_outline, size: 48, color: Colors.red),
              const SizedBox(height: 16),
              Text('Erreur: $error'),
            ],
          ),
        ),
        data: (statistics) {
          return SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Résumé des revenus/dépenses
                _buildSummaryCards(
                  context,
                  statistics,
                  amountConverter,
                  currency,
                ),
                const SizedBox(height: 24),

                // Dépenses par catégorie (Pie Chart)
                if (statistics.expensesByCategory.isNotEmpty) ...[
                  Text(
                    'Dépenses par catégorie',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 16),
                  _buildPieChart(
                    statistics.expensesByCategory,
                    amountConverter,
                  ),
                  const SizedBox(height: 24),
                ],

                // Revenus par source (Pie Chart)
                if (statistics.incomeBySource.isNotEmpty) ...[
                  Text(
                    'Revenus par source',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 16),
                  _buildPieChart(statistics.incomeBySource, amountConverter),
                  const SizedBox(height: 24),
                ],

                // Statistiques détaillées
                _buildDetailedStats(
                  context,
                  statistics,
                  amountConverter,
                  currency,
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildSummaryCards(
    BuildContext context,
    Statistics statistics,
    double Function(double) amountConverter,
    String currency,
  ) {
    final convertedIncome = amountConverter(statistics.totalIncome);
    final convertedExpense = amountConverter(statistics.totalExpense);

    return Row(
      children: [
        Expanded(
          child: Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Revenus',
                    style: Theme.of(
                      context,
                    ).textTheme.bodySmall?.copyWith(color: Colors.grey),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '${convertedIncome.toStringAsFixed(0)} $currency',
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      color: Colors.green,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Dépenses',
                    style: Theme.of(
                      context,
                    ).textTheme.bodySmall?.copyWith(color: Colors.grey),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '${convertedExpense.toStringAsFixed(0)} $currency',
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      color: Colors.red,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildPieChart(
    Map<String, double> data,
    double Function(double) amountConverter,
  ) {
    if (data.isEmpty) {
      return SizedBox(height: 200, child: Center(child: Text('Aucune donnée')));
    }

    final colors = [
      Colors.blue,
      Colors.red,
      Colors.green,
      Colors.orange,
      Colors.purple,
      Colors.pink,
      Colors.teal,
      Colors.amber,
    ];

    final sections = data.entries.toList().asMap().entries.map((entry) {
      final index = entry.key;
      final amount = entry.value.value;
      final total = data.values.reduce((a, b) => a + b);
      final percentage = (amount / total * 100).toStringAsFixed(1);

      return PieChartSectionData(
        color: colors[index % colors.length],
        value: amount,
        title: '$percentage%',
        radius: 80,
        titleStyle: const TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.bold,
          fontSize: 12,
        ),
      );
    }).toList();

    return Column(
      children: [
        SizedBox(
          height: 200,
          child: PieChart(
            PieChartData(
              sections: sections,
              centerSpaceRadius: 40,
              sectionsSpace: 2,
            ),
          ),
        ),
        const SizedBox(height: 16),
        // Légende
        Wrap(
          spacing: 12,
          runSpacing: 8,
          children: data.entries.toList().asMap().entries.map((entry) {
            final index = entry.key;
            final category = entry.value.key;
            final amount = entry.value.value;
            final convertedAmount = amountConverter(amount);

            return Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 12,
                  height: 12,
                  decoration: BoxDecoration(
                    color: colors[index % colors.length],
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 8),
                Consumer(
                  builder: (context, ref, child) {
                    final currency = ref.watch(currencyProvider);
                    return Text(
                      '$category: ${convertedAmount.toStringAsFixed(0)} $currency',
                    );
                  },
                ),
              ],
            );
          }).toList(),
        ),
      ],
    );
  }

  Widget _buildDetailedStats(
    BuildContext context,
    Statistics statistics,
    double Function(double) amountConverter,
    String currency,
  ) {
    final convertedBalance = amountConverter(statistics.balance);
    final convertedAverage = amountConverter(statistics.averageTransaction);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Statistiques détaillées',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 16),
            _buildStatRow(
              'Solde total',
              convertedBalance,
              Colors.blue,
              currency,
              false,
            ),
            const SizedBox(height: 12),
            _buildStatRow(
              'Moyenne par transaction',
              convertedAverage,
              Colors.purple,
              currency,
              false,
            ),
            const SizedBox(height: 12),
            _buildStatRow(
              'Ratio (Dépenses/Revenus)',
              statistics.totalIncome == 0
                  ? 0
                  : (statistics.totalExpense / statistics.totalIncome * 100),
              Colors.orange,
              '',
              true, // This is a ratio, not an amount
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatRow(
    String label,
    double value,
    Color color,
    String currency,
    bool isRatio,
  ) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.2),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Text(
            isRatio
                ? '${value.toStringAsFixed(1)}%'
                : '${value.toStringAsFixed(0)} $currency',
            style: TextStyle(fontWeight: FontWeight.bold, color: color),
          ),
        ),
      ],
    );
  }
}
