import 'dart:convert';

import 'package:fin_trace/domain/receipts/receipt_draft.dart';
import 'package:fin_trace/presentation/screens/businesses/receipt_review_dialog.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('annuler ferme le dialogue sans résultat', (tester) async {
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
    await tester.tap(find.text('Annuler'));
    await tester.pumpAndSettle();
    expect(result, isNull);
    expect(find.text('Vérifier le reçu'), findsNothing);
  });

  testWidgets('la date choisie est reprise dans le brouillon', (tester) async {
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
    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), 'Boutique');
    await tester.enterText(fields.at(1), '12500');
    await tester.enterText(fields.at(2), 'Transport');
    final reviewDialog = find.byType(AlertDialog);
    final dateButton = find
        .descendant(of: reviewDialog, matching: find.byType(TextButton))
        .first;
    await tester.ensureVisible(dateButton);
    await tester.pumpAndSettle();
    await tester.tap(dateButton);
    await tester.pumpAndSettle();
    expect(find.byType(DatePickerDialog), findsOneWidget);
    final day = find.descendant(
      of: find.byType(DatePickerDialog),
      matching: find.text('15'),
    );
    await tester.tap(day.last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Préparer l’écriture'));
    await tester.pumpAndSettle();
    expect(result?.date.day, 15);
  });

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
