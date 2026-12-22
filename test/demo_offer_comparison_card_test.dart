import 'package:fin_trace/presentation/widgets/subscription/demo_offer_comparison_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('calcule la comparaison annuelle avec les montants fictifs', () {
    expect(DemoOfferComparisonCard.monthlyAmountXof, 2500);
    expect(DemoOfferComparisonCard.yearlyAmountXof, 25000);
    expect(DemoOfferComparisonCard.annualizedMonthlyAmountXof, 30000);
    expect(DemoOfferComparisonCard.differenceXof, 5000);
  });

  testWidgets('affiche clairement la comparaison comme démonstration', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(home: Scaffold(body: DemoOfferComparisonCard())),
    );

    expect(find.text('Comparaison de démonstration'), findsOneWidget);
    expect(find.textContaining('prix non approuvés'), findsOneWidget);
    expect(find.textContaining('30 000 XOF'), findsOneWidget);
    expect(find.text('Annuel : 25 000 XOF'), findsOneWidget);
    expect(find.text('Différence sur 12 mois : 5 000 XOF'), findsOneWidget);
    expect(find.byType(ElevatedButton), findsNothing);
  });
}
