// ignore_for_file: use_build_context_synchronously

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:intl/intl.dart';

import 'package:fin_trace/data/services/export_service.dart';
import 'package:fin_trace/presentation/providers/statistics_provider.dart';
import 'package:fin_trace/presentation/providers/currency_conversion_provider.dart';
import 'package:fin_trace/presentation/providers/user_preferences_provider.dart';
import 'package:fin_trace/presentation/providers/transaction_provider.dart';
import 'package:fin_trace/presentation/providers/firebase_auth_provider.dart';
import 'package:fin_trace/presentation/widgets/insight_card.dart';
import 'package:fin_trace/presentation/widgets/stat_card.dart';
import 'package:fin_trace/core/utils/app_snackbar.dart';

import 'package:fin_trace/core/constants/app_colors.dart';

class SimplifiedAnalyticsScreen extends ConsumerStatefulWidget {
  const SimplifiedAnalyticsScreen({super.key});

  @override
  ConsumerState<SimplifiedAnalyticsScreen> createState() =>
      _SimplifiedAnalyticsScreenState();
}

class _SimplifiedAnalyticsScreenState
    extends ConsumerState<SimplifiedAnalyticsScreen>
    with TickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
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
      backgroundColor: Colors.grey[50],
      appBar: _buildModernAppBar(),
      body: authState.when(
        data: (user) {
          if (user == null) {
            return _buildNotConnectedState();
          }

          return TabBarView(
            controller: _tabController,
            children: [
              _buildAnalyticsTab(user.uid),
              _buildAdvancedTab(user.uid),
            ],
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, stack) => Center(child: Text('Erreur: $error')),
      ),
    );
  }

  PreferredSizeWidget _buildModernAppBar() {
    return AppBar(
      elevation: 0,
      backgroundColor: Colors.transparent,
      title: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [AppColors.primaryColor, AppColors.primaryDark],
              ),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(Icons.analytics, color: Colors.white, size: 24),
          ),
          const SizedBox(width: 12),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Analyses',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: Colors.grey[800],
                ),
              ),
              Text(
                'Statistiques & Rapports',
                style: TextStyle(fontSize: 12, color: Colors.grey[600]),
              ),
            ],
          ),
        ],
      ),
      bottom: TabBar(
        controller: _tabController,
        indicatorColor: AppColors.primaryColor,
        labelColor: AppColors.primaryColor,
        unselectedLabelColor: Colors.grey[600],
        tabs: const [
          Tab(icon: Icon(Icons.pie_chart), text: 'Vue d\'ensemble'),
          Tab(icon: Icon(Icons.table_chart), text: 'Avancé'),
        ],
      ),
    );
  }

  Widget _buildNotConnectedState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(32),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [Colors.orange[50]!, Colors.amber[50]!],
              ),
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: Colors.white, width: 2),
            ),
            child: Icon(
              Icons.person_off_outlined,
              size: 64,
              color: Colors.orange[700],
            ),
          ),
          const SizedBox(height: 24),
          Text(
            'Connectez-vous',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: Colors.grey[800],
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Accédez à vos analyses détaillées',
            style: TextStyle(color: Colors.grey[600]),
          ),
        ],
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

  // ============ ADVANCED TAB WITH EXPORTS ============
  Widget _buildAdvancedTab(String userId) {
    // Use the global recent transactions stream provider
    final transactionsAsync = ref.watch(recentTransactionsProvider);

    return transactionsAsync.when(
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
      data: (transactions) {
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
                    title: 'Total',
                    value: '${transactions.length}',
                    icon: Icons.assessment,
                    textColor: Colors.blue,
                  ),
                  StatCard(
                    title: 'Ce mois',
                    value: '${_getMonthTransactions(transactions).length}',
                    icon: Icons.calendar_today,
                    textColor: Colors.orange,
                  ),
                  StatCard(
                    title: 'Revenus',
                    value: '${_countByType(transactions, 'income')}',
                    icon: Icons.arrow_downward,
                    textColor: Colors.green,
                  ),
                  StatCard(
                    title: 'Dépenses',
                    value: '${_countByType(transactions, 'expense')}',
                    icon: Icons.arrow_upward,
                    textColor: Colors.red,
                  ),
                ],
              ),
              const SizedBox(height: 32),

              // Insights
              Text('Aperçu', style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 12),
              InsightCard(
                icon: '📊',
                title: 'Analyse disponible',
                message:
                    'Vous avez ${transactions.length} transactions enregistrées',
                type: 'INFO',
              ),
              const SizedBox(height: 24),

              // Export section
              Text(
                'Exporter les données',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 16),

              // PDF Export
              _buildExportButton(
                label: 'Exporter en PDF',
                icon: Icons.picture_as_pdf,
                color: Colors.red,
                onPressed: () => _exportToPDF(userId, transactions),
              ),
              const SizedBox(height: 12),

              // CSV Export
              _buildExportButton(
                label: 'Exporter en CSV',
                icon: Icons.table_chart,
                color: Colors.green,
                onPressed: () => _exportToCSV(userId, transactions),
              ),
              const SizedBox(height: 12),

              // JSON Export
              _buildExportButton(
                label: 'Backup JSON',
                icon: Icons.code,
                color: Colors.blue,
                onPressed: () => _exportToJSON(userId, transactions),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildExportButton({
    required String label,
    required IconData icon,
    required Color color,
    required VoidCallback onPressed,
  }) {
    return ElevatedButton.icon(
      onPressed: onPressed,
      icon: Icon(icon),
      label: Text(label),
      style: ElevatedButton.styleFrom(
        backgroundColor: color.withValues(alpha: 0.1),
        foregroundColor: color,
        padding: const EdgeInsets.symmetric(vertical: 16),
      ),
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
    final balance = convertedIncome - convertedExpense;

    return Column(
      children: [
        // Balance Card
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                AppColors.primaryColor,
                AppColors.primaryDark,
                Colors.purple[700]!,
              ],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(24),
            boxShadow: [
              BoxShadow(
                color: AppColors.primaryColor.withValues(alpha: 0.3),
                blurRadius: 20,
                offset: const Offset(0, 10),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(
                      Icons.account_balance_wallet,
                      color: Colors.white,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Text(
                    'Solde net',
                    style: TextStyle(
                      fontSize: 14,
                      color: Colors.white.withValues(alpha: 0.8),
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Text(
                '${balance >= 0 ? '+' : ''}${balance.toStringAsFixed(0)} $currency',
                style: const TextStyle(
                  fontSize: 32,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: balance >= 0
                      ? Colors.green.withValues(alpha: 0.2)
                      : Colors.red.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  balance >= 0 ? 'En excédent' : 'En déficit',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: balance >= 0 ? Colors.green[300] : Colors.red[300],
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        // Income & Expense Cards
        Row(
          children: [
            Expanded(
              child: _buildStatCard(
                'Revenus',
                convertedIncome,
                currency,
                Colors.green,
                Icons.arrow_downward,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _buildStatCard(
                'Dépenses',
                convertedExpense,
                currency,
                Colors.red,
                Icons.arrow_upward,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildStatCard(
    String title,
    double amount,
    String currency,
    Color color,
    IconData icon,
  ) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(icon, color: color, size: 16),
              ),
              const SizedBox(width: 8),
              Text(
                title,
                style: TextStyle(
                  fontSize: 12,
                  color: Colors.grey[600],
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            '${amount.toStringAsFixed(0)} $currency',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
        ],
      ),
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
              true,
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

  // ============ EXPORT HELPERS ============
  Future<void> _exportToPDF(String userId, dynamic transactions) async {
    try {
      AppSnackbar.showInfo(context, '📥 Préparation du PDF...');

      final authState = ref.read(firebaseAuthProvider);
      String userEmail = 'user@example.com';

      authState.whenData((user) {
        if (user != null) {
          userEmail = user.email ?? 'user@example.com';
        }
      });

      final exportService = ExportService();
      final month = DateFormat('yyyy-MM').format(DateTime.now());

      final file = await exportService.exportTransactionsToPDF(
        userEmail: userEmail,
        transactions: transactions,
        month: month,
      );

      if (!context.mounted) return;
      if (file != null) {
        // Ouvrir automatiquement le fichier
        await exportService.openExportedFile(file);

        if (!context.mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text('✅ PDF exporté et ouvert!'),
            duration: const Duration(seconds: 3),
          ),
        );

        if (!context.mounted) return;
        // Afficher aussi une info sur où trouver le fichier
        AppSnackbar.showSuccess(
          context,
          '📁 Fichier sauvegardé dans: Téléchargements/Downloads',
        );
      } else {
        if (!context.mounted) return;
        AppSnackbar.showError(context, '❌ Erreur lors de l\'export PDF');
      }
    } catch (e) {
      if (!context.mounted) return;
      AppSnackbar.showError(context, '❌ Erreur: $e');
    }
  }

  Future<void> _exportToCSV(String userId, dynamic transactions) async {
    try {
      AppSnackbar.showInfo(context, '📥 Préparation du CSV...');

      final authState = ref.read(firebaseAuthProvider);
      String userEmail = 'user@example.com';

      authState.whenData((user) {
        if (user != null) {
          userEmail = user.email ?? 'user@example.com';
        }
      });

      final exportService = ExportService();
      final month = DateFormat('yyyy-MM').format(DateTime.now());

      final file = await exportService.exportTransactionsToCSV(
        userEmail: userEmail,
        transactions: transactions,
        month: month,
      );

      if (!context.mounted) return;
      if (file != null) {
        // Ouvrir automatiquement le fichier
        await exportService.openExportedFile(file);

        if (!context.mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text('✅ CSV exporté et ouvert!'),
            duration: const Duration(seconds: 3),
          ),
        );

        if (!context.mounted) return;
        AppSnackbar.showSuccess(
          context,
          '📁 Fichier sauvegardé dans: Téléchargements/Downloads',
        );
      } else {
        if (!context.mounted) return;
        AppSnackbar.showError(context, '❌ Erreur lors de l\'export CSV');
      }
    } catch (e) {
      if (!context.mounted) return;
      AppSnackbar.showError(context, '❌ Erreur: $e');
    }
  }

  Future<void> _exportToJSON(String userId, dynamic transactions) async {
    try {
      AppSnackbar.showInfo(context, '📥 Préparation du JSON...');

      final authState = ref.read(firebaseAuthProvider);
      String userEmail = 'user@example.com';

      authState.whenData((user) {
        if (user != null) {
          userEmail = user.email ?? 'user@example.com';
        }
      });

      final exportService = ExportService();

      final file = await exportService.exportTransactionsToJSON(
        userEmail: userEmail,
        transactions: transactions,
      );

      if (!context.mounted) return;
      if (file != null) {
        // Ouvrir automatiquement le fichier
        await exportService.openExportedFile(file);

        if (!context.mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text('✅ JSON exporté et ouvert!'),
            duration: const Duration(seconds: 3),
          ),
        );

        if (!context.mounted) return;
        AppSnackbar.showSuccess(
          context,
          '📁 Fichier sauvegardé dans: Téléchargements/Downloads',
        );
      } else {
        if (!context.mounted) return;
        AppSnackbar.showError(context, '❌ Erreur lors de l\'export JSON');
      }
    } catch (e) {
      if (!context.mounted) return;
      AppSnackbar.showError(context, '❌ Erreur: $e');
    }
  }

  // ============ UTILITY HELPERS ============
  int _countByType(dynamic transactions, String type) {
    try {
      if (transactions is List) {
        return transactions.where((tx) => tx.type.name == type).length;
      }
    } catch (e) {
      // ignore
    }
    return 0;
  }

  List<dynamic> _getMonthTransactions(dynamic transactions) {
    try {
      if (transactions is List) {
        final now = DateTime.now();
        return transactions
            .where(
              (tx) => tx.date.month == now.month && tx.date.year == now.year,
            )
            .toList();
      }
    } catch (e) {
      // ignore
    }
    return [];
  }
}
