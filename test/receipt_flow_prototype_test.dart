import 'package:fin_trace/presentation/screens/businesses/receipt_flow_prototype.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Future<void> tapVisible(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('capture fictive, correction et confirmation locale', (
    tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: ReceiptFlowPrototype()));
    await tapVisible(tester, find.text('Simuler une capture'));
    expect(find.text('Aperçu de la capture fictive'), findsOneWidget);
    await tester.enterText(find.byType(TextFormField).at(1), '12.5');
    await tapVisible(tester, find.text('Vérifier la dépense'));
    expect(
      find.text('Saisissez un montant entier positif en XOF.'),
      findsOneWidget,
    );
    await tester.enterText(find.byType(TextFormField).at(1), '13000');
    await tapVisible(tester, find.text('Caisse fictive'));
    await tester.tap(find.text('Caisse boutique').last);
    await tester.pumpAndSettle();
    await tapVisible(tester, find.text('Vérifier la dépense'));
    expect(find.text('Montant : 13000 XOF'), findsOneWidget);
    await tapVisible(tester, find.text('Modifier'));
    expect(find.byType(TextFormField).at(1), findsOneWidget);
    await tapVisible(tester, find.text('Vérifier la dépense'));
    await tapVisible(tester, find.text('Confirmer la simulation'));
    expect(
      find.text('Simulation confirmée. Aucune écriture créée.'),
      findsOneWidget,
    );
  });

  testWidgets('import fictif et abandon du brouillon', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: ReceiptFlowPrototype()));
    await tapVisible(tester, find.text('Simuler un import'));
    expect(find.text('Aperçu de l’import fictif'), findsOneWidget);
    await tapVisible(tester, find.text('Abandonner'));
    expect(find.text('Abandonner le brouillon ?'), findsOneWidget);
    await tester.tap(find.text('Abandonner').last);
    await tester.pumpAndSettle();
    expect(find.text('Choisir une source'), findsOneWidget);
  });
}
