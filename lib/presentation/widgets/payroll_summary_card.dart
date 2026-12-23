import 'package:flutter/material.dart';

import '../../domain/payroll/payroll_summary.dart';

/// Synthèse de paie à placer uniquement dans un écran autorisé pour l’entreprise.
class PayrollSummaryCard extends StatelessWidget {
  const PayrollSummaryCard({
    super.key,
    required this.businessName,
    required this.summary,
  });

  final String businessName;
  final PayrollSummary summary;

  String _money(int amount) =>
      '${amount.toString().replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (_) => ' ')} XOF';

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Synthèse de paie · ${summary.period.key}',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            Text(businessName, style: Theme.of(context).textTheme.bodyMedium),
            const SizedBox(height: 12),
            _PayrollAmountRow(label: 'Personnes', value: '${summary.count}'),
            _PayrollAmountRow(
              label: 'Brut',
              value: _money(summary.gross.value),
            ),
            _PayrollAmountRow(
              label: 'Retenues saisies',
              value: _money(summary.withheld.value),
            ),
            const Divider(),
            _PayrollAmountRow(
              label: 'Net à verser',
              value: _money(summary.net.value),
            ),
          ],
        ),
      ),
    );
  }
}

class _PayrollAmountRow extends StatelessWidget {
  const _PayrollAmountRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 4),
    child: Row(
      children: [
        Expanded(child: Text(label)),
        Text(value, textAlign: TextAlign.end),
      ],
    ),
  );
}
