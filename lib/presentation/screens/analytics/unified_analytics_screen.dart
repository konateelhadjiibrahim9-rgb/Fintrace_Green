import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:intl/intl.dart';

import 'package:fin_trace/data/models/report_model.dart';
import 'package:fin_trace/presentation/providers/statistics_provider.dart';
import 'package:fin_trace/presentation/providers/currency_conversion_provider.dart';
import 'package:fin_trace/presentation/providers/user_preferences_provider.dart';
import 'package:fin_trace/presentation/providers/firebase_auth_provider.dart';
import 'package:fin_trace/presentation/providers/report_provider.dart';
import 'package:fin_trace/presentation/widgets/insight_card.dart';
import 'package:fin_trace/presentation/widgets/stat_card.dart';

class UnifiedAnalyticsScreen extends ConsumerStatefulWidget {
  const UnifiedAnalyticsScreen({super.key});

  @override
  ConsumerState<UnifiedAnalyticsScreen> createState() =>
      _UnifiedAnalyticsScreenState();
}

class _UnifiedAnalyticsScreenState extends ConsumerState<UnifiedAnalyticsScreen>
    with TickerProviderStateMixin {
  late TabController _tabController;

  // Analytics state
  // Reports state
  ReportType _selectedType = ReportType.monthly;
  DateTime _startDate = DateTime.now().subtract(const Duration(days: 30));
  DateTime _endDate = DateTime.now();

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(firebaseAuthProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('📊 Analyses et Rapports'),
        centerTitle: true,
        elevation: 0,
        bottom: TabBar(
          controller: _tabController,
          tabs: const [
            Tab(text: 'Analyses'),
            Tab(text: 'Rapports'),
            Tab(text: 'Avancés'),
          ],
        ),
      ),
      body: authState.when(
        data: (user) {
          if (user == null) {
            return const Center(child: Text('Non connecté'));
          }

          return TabBarView(
            controller: _tabController,
            children: [
              // Tab 1: Analytics
              _buildAnalyticsTab(user.uid),
              // Tab 2: Reports
              _buildReportsTab(user.uid),
              // Tab 3: Advanced
              _buildAdvancedTab(),
            ],
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, stack) => Center(child: Text('Erreur: $error')),
      ),
    );
  }

  // ============ ANALYTICS TAB ============
  Widget _buildAnalyticsTab(String userId) {
    final statisticsAsync = ref.watch(statisticsProvider);
    final amountConverter = ref.watch(amountConverterProvider);
    final currency = ref.watch(currencyProvider);

    return statisticsAsync.when(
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
                _buildPieChart(statistics.expensesByCategory, amountConverter),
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
    );
  }

  // ============ REPORTS TAB ============
  Widget _buildReportsTab(String userId) {
    final reportsAsyncValue = ref.watch(reportsProvider(userId));

    return reportsAsyncValue.when(
      data: (reports) {
        return SingleChildScrollView(
          child: Column(
            children: [
              // Filter section
              _buildReportsFilterSection(context, userId),

              // Reports list
              if (reports.isEmpty)
                _buildReportsEmptyState(context)
              else
                _buildReportsList(context, reports),
            ],
          ),
        );
      },
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (error, stack) => Center(child: Text('Erreur: $error')),
    );
  }

  Widget _buildReportsFilterSection(BuildContext context, String userId) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.grey[50],
        border: Border(bottom: BorderSide(color: Colors.grey[300]!)),
      ),
      child: Column(
        children: [
          // Report type selector
          SegmentedButton<ReportType>(
            segments: const [
              ButtonSegment(value: ReportType.monthly, label: Text('Mensuel')),
              ButtonSegment(value: ReportType.quarterly, label: Text('Trim.')),
              ButtonSegment(value: ReportType.yearly, label: Text('Annuel')),
              ButtonSegment(value: ReportType.custom, label: Text('Custom')),
            ],
            selected: {_selectedType},
            onSelectionChanged: (newSelection) {
              setState(() => _selectedType = newSelection.first);
            },
          ),
          const SizedBox(height: 16),

          // Date range for custom
          if (_selectedType == ReportType.custom)
            Column(
              children: [
                Row(
                  children: [
                    Expanded(
                      child: ListTile(
                        title: const Text('Début'),
                        subtitle: Text(
                          DateFormat('dd/MM/yyyy').format(_startDate),
                        ),
                        onTap: () => _selectStartDate(context),
                      ),
                    ),
                    Expanded(
                      child: ListTile(
                        title: const Text('Fin'),
                        subtitle: Text(
                          DateFormat('dd/MM/yyyy').format(_endDate),
                        ),
                        onTap: () => _selectEndDate(context),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
              ],
            ),

          // Generate button
          ElevatedButton.icon(
            onPressed: () => _generateReport(context, userId),
            icon: const Icon(Icons.assessment),
            label: const Text('Générer rapport'),
          ),
        ],
      ),
    );
  }

  Widget _buildReportsEmptyState(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.assessment, size: 64, color: Colors.grey[400]),
            const SizedBox(height: 16),
            Text(
              'Aucun rapport',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 8),
            Text(
              'Générez votre premier rapport pour voir les analyses',
              style: Theme.of(
                context,
              ).textTheme.bodyMedium?.copyWith(color: Colors.grey[600]),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildReportsList(BuildContext context, List<ReportModel> reports) {
    return ListView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      padding: const EdgeInsets.all(16),
      itemCount: reports.length,
      itemBuilder: (context, index) {
        final report = reports[index];
        return _buildReportCard(context, report);
      },
    );
  }

  Widget _buildReportCard(BuildContext context, ReportModel report) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: InkWell(
        onTap: () => _viewReportDetail(context, report),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Title and type
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          report.title,
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${DateFormat('dd MMM').format(report.startDate)} - ${DateFormat('dd MMM yyyy').format(report.endDate)}',
                          style: Theme.of(context).textTheme.bodySmall
                              ?.copyWith(color: Colors.grey[600]),
                        ),
                      ],
                    ),
                  ),
                  PopupMenuButton(
                    itemBuilder: (context) => [
                      PopupMenuItem(
                        child: const Text('Supprimer'),
                        onTap: () => _deleteReport(context, report),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 12),

              // Totals row
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  _buildTotalWidget(
                    context,
                    'Revenus',
                    report.totalIncome,
                    Colors.green,
                  ),
                  _buildTotalWidget(
                    context,
                    'Dépenses',
                    report.totalExpense,
                    Colors.red,
                  ),
                  _buildTotalWidget(
                    context,
                    'Solde',
                    report.balance,
                    report.balance >= 0 ? Colors.green : Colors.red,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTotalWidget(
    BuildContext context,
    String label,
    double amount,
    Color color,
  ) {
    return Column(
      children: [
        Text(
          label,
          style: Theme.of(
            context,
          ).textTheme.bodySmall?.copyWith(color: Colors.grey[600]),
        ),
        const SizedBox(height: 4),
        Text(
          '${amount.toStringAsFixed(0)} FCFA',
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.bold,
            color: color,
          ),
        ),
      ],
    );
  }

  // ============ ADVANCED TAB ============
  Widget _buildAdvancedTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Summary section
          Text('Résumé', style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 12),
          GridView.count(
            crossAxisCount: 2,
            crossAxisSpacing: 12,
            mainAxisSpacing: 12,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            children: [
              StatCard(
                title: 'Revenus',
                value: '500 000 F',
                icon: Icons.arrow_downward,
                textColor: Colors.green,
              ),
              StatCard(
                title: 'Dépenses',
                value: '350 000 F',
                icon: Icons.arrow_upward,
                textColor: Colors.red,
              ),
              StatCard(
                title: 'Économies',
                value: '150 000 F',
                icon: Icons.savings,
                textColor: Colors.blue,
              ),
              StatCard(
                title: 'Taux épargne',
                value: '30%',
                icon: Icons.trending_up,
                textColor: Colors.orange,
              ),
            ],
          ),
          const SizedBox(height: 24),

          // Detailed breakdown
          Text(
            'Dépenses par catégorie',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 12),
          _buildDetailedBreakdown(),
          const SizedBox(height: 24),

          // Comparison
          Text(
            'Comparaison avec mois précédent',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 12),
          InsightCard(
            icon: '📈',
            title: 'Tendance haussière',
            message:
                'Vos dépenses ont augmenté de 15% par rapport à mois dernier',
            type: 'WARNING',
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: StatCard(
                  title: 'Ce mois',
                  value: '350 000 F',
                  textColor: Colors.blue,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: StatCard(
                  title: 'Mois passé',
                  value: '305 000 F',
                  textColor: Colors.grey,
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),

          // Export options
          Text(
            'Exporter le rapport',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: () {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Export PDF en cours...')),
                    );
                  },
                  icon: const Icon(Icons.picture_as_pdf),
                  label: const Text('PDF'),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: () {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Export CSV en cours...')),
                    );
                  },
                  icon: const Icon(Icons.table_chart),
                  label: const Text('CSV'),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: () {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Export JSON en cours...')),
                    );
                  },
                  icon: const Icon(Icons.code),
                  label: const Text('JSON'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildDetailedBreakdown() {
    return ListView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: 5,
      itemBuilder: (context, index) {
        final categories = [
          'Alimentation',
          'Transport',
          'Logement',
          'Utilitaires',
          'Loisir',
        ];
        final amounts = [85000, 45000, 120000, 50000, 50000];

        return Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(categories[index]),
                  Text('${amounts[index]} F'),
                ],
              ),
              const SizedBox(height: 4),
              ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: LinearProgressIndicator(
                  value: amounts[index] / 120000,
                  minHeight: 6,
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  // ============ ANALYTICS HELPERS ============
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

            return Consumer(
              builder: (context, ref, child) {
                final currency = ref.watch(currencyProvider);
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
                    Text(
                      '$category: ${convertedAmount.toStringAsFixed(0)} $currency',
                    ),
                  ],
                );
              },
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

  // ============ REPORTS HELPERS ============
  Future<void> _selectStartDate(BuildContext context) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _startDate,
      firstDate: DateTime(2020),
      lastDate: _endDate,
    );
    if (picked != null) {
      setState(() => _startDate = picked);
    }
  }

  Future<void> _selectEndDate(BuildContext context) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _endDate,
      firstDate: _startDate,
      lastDate: DateTime.now(),
    );
    if (picked != null) {
      setState(() => _endDate = picked);
    }
  }

  Future<void> _generateReport(BuildContext context, String userId) async {
    try {
      final startDate = _selectedType == ReportType.monthly
          ? DateTime.now().subtract(const Duration(days: 30))
          : _selectedType == ReportType.quarterly
          ? DateTime.now().subtract(const Duration(days: 90))
          : _selectedType == ReportType.yearly
          ? DateTime.now().subtract(const Duration(days: 365))
          : _startDate;

      final endDate = _selectedType == ReportType.custom
          ? _endDate
          : DateTime.now();

      await ref
          .read(reportNotifierProvider.notifier)
          .generateReport(userId, startDate, endDate, _selectedType);

      if (mounted && context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('✅ Rapport généré avec succès')),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('❌ Erreur: $e')));
      }
    }
  }

  void _viewReportDetail(BuildContext context, ReportModel report) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => ReportDetailScreen(report: report),
      ),
    );
  }

  Future<void> _deleteReport(BuildContext context, ReportModel report) async {
    try {
      await ref
          .read(reportNotifierProvider.notifier)
          .deleteReport(report.userId, report.id);
      if (context.mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('✅ Rapport supprimé')));
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('❌ Erreur: $e')));
      }
    }
  }
}

class ReportDetailScreen extends ConsumerWidget {
  final ReportModel report;

  const ReportDetailScreen({required this.report, super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      appBar: AppBar(title: const Text('Détail rapport'), elevation: 0),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Report info
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      report.title,
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Période: ${DateFormat('dd/MM/yyyy').format(report.startDate)} - ${DateFormat('dd/MM/yyyy').format(report.endDate)}',
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),

            // Summary
            Row(
              children: [
                Expanded(
                  child: Card(
                    color: Colors.green[50],
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Column(
                        children: [
                          Text(
                            'Total Revenus',
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '${report.totalIncome.toStringAsFixed(0)} FCFA',
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: Colors.green,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Card(
                    color: Colors.red[50],
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Column(
                        children: [
                          Text(
                            'Total Dépenses',
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '${report.totalExpense.toStringAsFixed(0)} FCFA',
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: Colors.red,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // Balance
            Card(
              color: report.balance >= 0 ? Colors.green[50] : Colors.red[50],
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Solde net',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    Text(
                      '${report.balance.toStringAsFixed(0)} FCFA',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: report.balance >= 0 ? Colors.green : Colors.red,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),

            // Expenses by category
            Text(
              'Dépenses par catégorie',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 12),
            if (report.expenseByCategory.isEmpty)
              Text(
                'Aucune dépense',
                style: Theme.of(
                  context,
                ).textTheme.bodyMedium?.copyWith(color: Colors.grey[600]),
              )
            else
              Column(
                children: report.expenseByCategory.entries
                    .map((e) => _buildCategoryRow(context, e.key, e.value))
                    .toList(),
              ),

            const SizedBox(height: 24),

            // Income by category
            Text(
              'Revenus par catégorie',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 12),
            if (report.incomeByCategory.isEmpty)
              Text(
                'Aucun revenu',
                style: Theme.of(
                  context,
                ).textTheme.bodyMedium?.copyWith(color: Colors.grey[600]),
              )
            else
              Column(
                children: report.incomeByCategory.entries
                    .map((e) => _buildCategoryRow(context, e.key, e.value))
                    .toList(),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildCategoryRow(
    BuildContext context,
    String category,
    double amount,
  ) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(category),
          Text(
            '${amount.toStringAsFixed(0)} FCFA',
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );
  }
}
