import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fin_trace/presentation/providers/firebase_auth_provider.dart';
import 'package:fin_trace/presentation/widgets/insight_card.dart';
import 'package:fin_trace/presentation/widgets/stat_card.dart';
import 'package:intl/intl.dart';

class AdvancedReportsScreen extends ConsumerStatefulWidget {
  const AdvancedReportsScreen({super.key});

  @override
  ConsumerState<AdvancedReportsScreen> createState() =>
      _AdvancedReportsScreenState();
}

class _AdvancedReportsScreenState extends ConsumerState<AdvancedReportsScreen> {
  DateTime _selectedMonth = DateTime.now();
  String _selectedReportType = 'SUMMARY'; // SUMMARY, DETAILED, COMPARISON

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(firebaseAuthProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Rapports avancés'),
        centerTitle: true,
        elevation: 0,
      ),
      body: authState.when(
        data: (user) {
          if (user == null) return const Center(child: Text('Non connecté'));

          return SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Date selector
                _buildDateSelector(),
                const SizedBox(height: 24),

                // Report type selector
                _buildReportTypeSelector(),
                const SizedBox(height: 24),

                // Summary section
                if (_selectedReportType == 'SUMMARY' ||
                    _selectedReportType == 'DETAILED') ...[
                  _buildSummarySection(),
                  const SizedBox(height: 24),
                ],

                // Detailed breakdown
                if (_selectedReportType == 'DETAILED') ...[
                  _buildDetailedBreakdown(),
                  const SizedBox(height: 24),
                ],

                // Comparison
                if (_selectedReportType == 'COMPARISON') ...[
                  _buildComparisonSection(),
                  const SizedBox(height: 24),
                ],

                // Export options
                _buildExportOptions(),
              ],
            ),
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, stack) => Center(child: Text('Erreur: $error')),
      ),
    );
  }

  Widget _buildDateSelector() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        IconButton(
          onPressed: () {
            setState(
              () => _selectedMonth = DateTime(
                _selectedMonth.year,
                _selectedMonth.month - 1,
              ),
            );
          },
          icon: const Icon(Icons.arrow_back),
        ),
        TextButton(
          onPressed: () async {
            final picked = await showDatePicker(
              context: context,
              initialDate: _selectedMonth,
              firstDate: DateTime(2020),
              lastDate: DateTime.now(),
            );
            if (picked != null) {
              setState(() => _selectedMonth = picked);
            }
          },
          child: Text(
            DateFormat('MMMM yyyy', 'fr_FR').format(_selectedMonth),
            style: Theme.of(context).textTheme.titleMedium,
          ),
        ),
        IconButton(
          onPressed: () {
            setState(
              () => _selectedMonth = DateTime(
                _selectedMonth.year,
                _selectedMonth.month + 1,
              ),
            );
          },
          icon: const Icon(Icons.arrow_forward),
        ),
      ],
    );
  }

  Widget _buildReportTypeSelector() {
    return Row(
      children: [
        Expanded(child: _buildTypeButton('SUMMARY', 'Résumé')),
        const SizedBox(width: 8),
        Expanded(child: _buildTypeButton('DETAILED', 'Détaillé')),
        const SizedBox(width: 8),
        Expanded(child: _buildTypeButton('COMPARISON', 'Comparaison')),
      ],
    );
  }

  Widget _buildTypeButton(String type, String label) {
    final isSelected = _selectedReportType == type;
    return ElevatedButton(
      onPressed: () => setState(() => _selectedReportType = type),
      style: ElevatedButton.styleFrom(
        backgroundColor: isSelected ? Colors.blue : Colors.grey[300],
        foregroundColor: isSelected ? Colors.white : Colors.black,
      ),
      child: Text(label, style: const TextStyle(fontSize: 12)),
    );
  }

  Widget _buildSummarySection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Résumé du mois', style: Theme.of(context).textTheme.titleLarge),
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
      ],
    );
  }

  Widget _buildDetailedBreakdown() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Dépenses par catégorie',
          style: Theme.of(context).textTheme.titleLarge,
        ),
        const SizedBox(height: 12),
        ListView.builder(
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
        ),
      ],
    );
  }

  Widget _buildComparisonSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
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
      ],
    );
  }

  Widget _buildExportOptions() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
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
    );
  }
}
