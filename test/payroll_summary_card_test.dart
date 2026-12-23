import 'package:fin_trace/domain/payroll/payroll_prototype.dart';
import 'package:fin_trace/domain/payroll/payroll_summary.dart';
import 'package:fin_trace/presentation/widgets/payroll_summary_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('montre la synthèse agrégée de l’entreprise et du mois', (
    tester,
  ) async {
    final slip = PayrollSlip(
      id: 'fiche-fictive',
      businessId: 'entreprise-fictive',
      employeeId: 'personne-fictive',
      period: PayrollMonth(2026, 12),
      base: XofAmount.whole(300000),
      bonuses: [PayrollLine('Prime fictive', XofAmount.whole(30000))],
      deductions: [PayrollLine('Retenue fictive', XofAmount.whole(20000))],
    );
    final summary = PayrollSummary.forBusinessMonth(
      'entreprise-fictive',
      PayrollMonth(2026, 12),
      [slip],
    );

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: PayrollSummaryCard(
            businessName: 'Entreprise fictive',
            summary: summary,
          ),
        ),
      ),
    );

    expect(find.text('Synthèse de paie · 2026-12'), findsOneWidget);
    expect(find.text('Entreprise fictive'), findsOneWidget);
    expect(find.text('330 000 XOF'), findsOneWidget);
    expect(find.text('20 000 XOF'), findsOneWidget);
    expect(find.text('310 000 XOF'), findsOneWidget);
  });
}
