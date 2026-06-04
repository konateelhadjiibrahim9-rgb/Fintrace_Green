import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fin_trace/data/models/report_model.dart';
import 'package:fin_trace/presentation/providers/report_provider.dart';
import 'package:fin_trace/presentation/providers/firebase_auth_provider.dart';
import 'package:intl/intl.dart';

class ReportsScreen extends ConsumerStatefulWidget {
  const ReportsScreen({super.key});

  @override
  ConsumerState<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends ConsumerState<ReportsScreen> {
  ReportType _selectedType = ReportType.monthly;
  DateTime _startDate = DateTime.now().subtract(const Duration(days: 30));
  DateTime _endDate = DateTime.now();

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(firebaseAuthProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Rapports'),
        centerTitle: true,
        elevation: 0,
      ),
      body: authState.when(
        data: (user) {
          if (user == null) return const Center(child: Text('Non connecté'));

          final reportsAsyncValue = ref.watch(reportsProvider(user.uid));

          return reportsAsyncValue.when(
            data: (reports) {
              return SingleChildScrollView(
                child: Column(
                  children: [
                    // Filter section
                    _buildFilterSection(context, user.uid),

                    // Reports list
                    if (reports.isEmpty)
                      _buildEmptyState(context)
                    else
                      _buildReportsList(context, reports),
                  ],
                ),
              );
            },
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (error, stack) => Center(child: Text('Erreur: $error')),
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, stack) => Center(child: Text('Erreur: $error')),
      ),
    );
  }

  Widget _buildFilterSection(BuildContext context, String userId) {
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

  Widget _buildEmptyState(BuildContext context) {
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
      if (mounted && context.mounted) {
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
      if (mounted && context.mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('✅ Rapport supprimé')));
      }
    } catch (e) {
      if (mounted && context.mounted) {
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
