import 'dart:convert';

import 'package:fin_trace/domain/receipts/receipt_draft.dart';
import 'package:fin_trace/presentation/screens/businesses/receipt_review_dialog.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('prépare un brouillon après saisie des champs', (tester) async {
    ReceiptDraft? result;
    final image = base64Decode(
      'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mP8/x8AAwMCAO+jRZkAAAAASUVORK5CYII=',
    );
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () async {
                result = await showDialog<ReceiptDraft>(
                  context: context,
                  builder: (_) =>
                      ReceiptReviewDialog(image: image, cashboxId: 'caisse'),
                );
              },
              child: const Text('Ouvrir'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Ouvrir'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Préparer l’écriture'));
    await tester.pumpAndSettle();
    expect(find.text('Montant entier positif requis'), findsOneWidget);
    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), 'Boutique');
    await tester.enterText(fields.at(1), '12500');
    await tester.enterText(fields.at(2), 'Transport');
    await tester.tap(find.text('Préparer l’écriture'));
    await tester.pumpAndSettle();
    expect(result?.amountXof, 12500);
    expect(result?.cashboxId, 'caisse');
  });
}
