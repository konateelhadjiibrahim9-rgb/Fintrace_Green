import 'package:fin_trace/data/models/savings_goal_model.dart';
import 'package:fin_trace/presentation/widgets/savings_allocation_summary.dart';
// TODO: migrate after material_ui is declared and resolved for this app.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

SavingsGoalModel _goal(double currentAmount) {
  final now = DateTime(2026, 6, 15);
  return SavingsGoalModel(
    id: 'goal-${currentAmount.toInt()}',
    userId: 'user-1',
    name: 'Objectif',
    description: '',
    targetAmount: 10000,
    currentAmount: currentAmount,
    deadline: DateTime(2026, 12, 31),
    icon: '🎯',
    color: '#00AA00',
    isCompleted: currentAmount >= 10000,
    createdAt: now,
    updatedAt: now,
  );
}

void main() {
  test(
    'allocated savings totals goal allocations without changing balances',
    () {
      expect(calculateAllocatedSavings([_goal(1200), _goal(800)]), 2000);
    },
  );

  testWidgets('labels the amount as allocated savings', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(body: SavingsAllocationSummary(amount: 2500)),
      ),
    );

    expect(find.text('Épargne allouée'), findsOneWidget);
    expect(find.text('Montant affecté à vos objectifs'), findsOneWidget);
    expect(find.text('2500 FCFA'), findsOneWidget);
  });
}
