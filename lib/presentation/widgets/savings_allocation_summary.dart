// TODO: migrate after material_ui is declared and resolved for this app.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:fin_trace/data/models/savings_goal_model.dart';

double calculateAllocatedSavings(Iterable<SavingsGoalModel> goals) =>
    goals.fold<double>(0, (total, goal) => total + goal.currentAmount);

class SavingsAllocationSummary extends StatelessWidget {
  const SavingsAllocationSummary({super.key, required this.amount});

  final double amount;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: ListTile(
        leading: const Icon(Icons.savings_outlined),
        title: const Text('Épargne allouée'),
        subtitle: const Text('Montant affecté à vos objectifs'),
        trailing: Text('${amount.toStringAsFixed(0)} FCFA'),
      ),
    );
  }
}
