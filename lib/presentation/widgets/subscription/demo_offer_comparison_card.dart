import 'package:flutter/material.dart';

/// Offre chiffrée fictive destinée à comparer les périodes, sans achat.
class DemoOfferComparisonCard extends StatelessWidget {
  const DemoOfferComparisonCard({super.key});

  static const int monthlyAmountXof = 2500;
  static const int yearlyAmountXof = 25000;
  static const int monthsPerYear = 12;

  static int get annualizedMonthlyAmountXof =>
      monthlyAmountXof * monthsPerYear;

  static int get differenceXof =>
      annualizedMonthlyAmountXof - yearlyAmountXof;

  String _formatXof(int amount) {
    final groupedAmount = amount.toString().replaceAllMapped(
      RegExp(r'\B(?=(\d{3})+(?!\d))'),
      (_) => ' ',
    );
    return '$groupedAmount XOF';
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      key: const Key('demo-offer-comparison-card'),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Comparaison de démonstration',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 6),
            Text(
              'Exemple indicatif, prix non approuvés. Aucun achat n’est lancé.',
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 12),
            Text(
              'Mensuel sur 12 mois : '
              '${_formatXof(annualizedMonthlyAmountXof)}',
            ),
            Text('Annuel : ${_formatXof(yearlyAmountXof)}'),
            const SizedBox(height: 8),
            Text(
              'Différence sur 12 mois : ${_formatXof(differenceXof)}',
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
          ],
        ),
      ),
    );
  }
}
