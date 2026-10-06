import 'dart:convert';
import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fin_trace/data/models/transaction_model.dart';
import 'package:fin_trace/data/services/export_service.dart';
import 'package:intl/date_symbol_data_local.dart';

const _pathProviderChannel = MethodChannel('plugins.flutter.io/path_provider');

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Directory temporaryDirectory;

  setUpAll(() async {
    await initializeDateFormatting('fr_FR');
    temporaryDirectory = await Directory.systemTemp.createTemp(
      'fintrace-pdf-test-',
    );
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(_pathProviderChannel, (call) async {
          if (call.method == 'getApplicationDocumentsDirectory') {
            return temporaryDirectory.path;
          }
          return null;
        });
  });

  tearDownAll(() async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(_pathProviderChannel, null);
    if (await temporaryDirectory.exists()) {
      await temporaryDirectory.delete(recursive: true);
    }
  });

  test('génère un PDF depuis les modèles de transactions actuels', () async {
    final now = DateTime(2026, 6, 15);
    final transactions = [
      TransactionModel(
        id: 'tx-pdf-1',
        userId: 'user-pdf',
        title: 'Salaire',
        description: 'Revenu mensuel',
        amount: 250000,
        type: TransactionType.income,
        category: 'Revenus',
        date: Timestamp.fromDate(now),
        createdAt: Timestamp.fromDate(now),
      ),
      TransactionModel(
        id: 'tx-pdf-2',
        userId: 'user-pdf',
        title: 'Transport',
        description: 'Déplacement',
        amount: 5000,
        type: TransactionType.expense,
        category: 'Transport',
        date: Timestamp.fromDate(now),
        createdAt: Timestamp.fromDate(now),
      ),
    ];

    final file = await ExportService().exportTransactionsToPDF(
      userEmail: 'test@fintrace.local',
      transactions: transactions,
      month: '2026-06',
    );

    expect(file, isNotNull);
    expect(await file!.exists(), isTrue);
    final header = utf8.decode((await file.readAsBytes()).take(5).toList());
    expect(header, startsWith('%PDF-'));
  });
}
