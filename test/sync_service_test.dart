import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:fin_trace/data/models/transaction_model.dart';
import 'package:fin_trace/data/services/sync_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late final SyncService syncService;
  late final Directory tempDir;

  setUpAll(() async {
    tempDir = await Directory.systemTemp.createTemp('fintrace_sync_test');
    syncService = SyncService();
    await syncService.initialize(hivePath: tempDir.path);
  });

  tearDownAll(() async {
    await syncService.clearSyncQueue();
    await Hive.close();
    await tempDir.delete(recursive: true);
  });

  group('SyncService', () {
    test('should add and retrieve pending transactions correctly', () async {
      final transaction = TransactionModel(
        id: 'offline-1',
        userId: 'user123',
        accountId: 'acc-1',
        title: 'Test Sync',
        description: 'Transaction hors ligne',
        amount: 1000,
        category: 'Test',
        type: TransactionType.expense,
        currency: 'XOF',
        date: Timestamp.fromDate(DateTime.utc(2026, 1, 1)),
        createdAt: Timestamp.fromDate(DateTime.utc(2026, 1, 1, 12)),
      );

      await syncService.clearSyncQueue();
      expect(syncService.hasPendingTransactions(), isFalse);
      expect(syncService.getPendingCount(), equals(0));

      await syncService.addToSyncQueue(transaction);

      expect(syncService.hasPendingTransactions(), isTrue);
      expect(syncService.getPendingCount(), equals(1));

      final pendingEntries = syncService.getPendingTransactionEntries();
      expect(pendingEntries, isNotEmpty);
      expect(pendingEntries.first.value.id, equals(transaction.id));
      expect(pendingEntries.first.value.amount, equals(transaction.amount));
      expect(pendingEntries.first.value.category, equals(transaction.category));
    });

    test('should remove pending transaction when marked as synced', () async {
      final transaction = TransactionModel(
        id: 'offline-2',
        userId: 'user123',
        accountId: 'acc-2',
        title: 'Test Sync Delete',
        description: 'Transaction hors ligne delete',
        amount: 2500,
        category: 'Test',
        type: TransactionType.expense,
        currency: 'XOF',
        date: Timestamp.fromDate(DateTime.utc(2026, 1, 2)),
        createdAt: Timestamp.fromDate(DateTime.utc(2026, 1, 2, 12)),
      );

      await syncService.clearSyncQueue();
      await syncService.addToSyncQueue(transaction);
      final pendingEntries = syncService.getPendingTransactionEntries();
      expect(pendingEntries.length, equals(1));

      final key = pendingEntries.first.key;
      await syncService.markAsSynced(key);

      expect(syncService.hasPendingTransactions(), isFalse);
      expect(syncService.getPendingCount(), equals(0));
      expect(syncService.getPendingTransactionEntries(), isEmpty);
    });

    test('should deduplicate an offline transaction by its local ID', () async {
      final transaction = TransactionModel(
        id: 'offline-idempotent',
        userId: 'user123',
        accountId: 'acc-3',
        title: 'Test retry',
        description: 'Même événement local',
        amount: 2000,
        category: 'Test',
        type: TransactionType.expense,
        currency: 'XOF',
        date: Timestamp.fromDate(DateTime.utc(2026, 1, 3)),
        createdAt: Timestamp.fromDate(DateTime.utc(2026, 1, 3, 12)),
      );

      await syncService.clearSyncQueue();
      await syncService.addToSyncQueue(transaction);
      await syncService.addToSyncQueue(transaction);

      expect(syncService.getPendingCount(), equals(1));
    });

    test('should update last sync timestamp', () async {
      await syncService.setLastSync(DateTime.utc(2026, 2, 1, 12));
      final lastSync = syncService.getLastSync();
      expect(lastSync, isNotNull);
      expect(lastSync?.toUtc(), equals(DateTime.utc(2026, 2, 1, 12)));
    });
  });
}
