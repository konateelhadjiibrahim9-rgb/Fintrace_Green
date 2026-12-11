import 'dart:io';

import 'package:dio/dio.dart';
import 'package:fin_trace/data/models/business_journal_outbox_item.dart';
import 'package:fin_trace/data/services/business_journal_outbox_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive_flutter/hive_flutter.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory directory;

  setUp(() async {
    directory = await Directory.systemTemp.createTemp(
      'fintrace_business_outbox',
    );
    Hive.init(directory.path);
  });

  tearDown(() async {
    await Hive.close();
    await directory.delete(recursive: true);
  });

  BusinessJournalOutboxService createService() =>
      BusinessJournalOutboxService();

  Future<BusinessJournalOutboxItem> enqueue(
    BusinessJournalOutboxService service,
  ) => service.enqueue(
    businessId: 'business-1',
    entryType: 'income',
    cashboxId: 'cash-1',
    amount: 12000,
    category: 'ventes',
    description: 'Vente comptoir',
    date: DateTime.utc(2026, 12, 11, 9),
  );

  test(
    'persists an offline entry, then syncs it only once with its stable key',
    () async {
      final service = createService();
      await service.initialize();
      final item = await enqueue(service);
      expect(service.items.single.status, BusinessJournalOutboxStatus.pending);
      expect(service.items.single.businessId, 'business-1');

      final sentKeys = <String>[];
      await service.synchronize(
        (queued) async => sentKeys.add(queued.idempotencyKey),
      );
      await service.synchronize(
        (queued) async => sentKeys.add(queued.idempotencyKey),
      );

      expect(sentKeys, [item.idempotencyKey]);
      expect(service.items.single.status, BusinessJournalOutboxStatus.synced);
      expect(service.items.single.attempts, 1);
    },
  );

  test(
    'restores pending entries and their idempotency key after service restart',
    () async {
      final firstService = createService();
      await firstService.initialize();
      final original = await enqueue(firstService);
      await Hive.close();

      Hive.init(directory.path);
      final restartedService = createService();
      await restartedService.initialize();
      final restored = restartedService.items.single;

      expect(restored.id, original.id);
      expect(restored.idempotencyKey, original.idempotencyKey);
      expect(restored.status, BusinessJournalOutboxStatus.pending);
      expect(restored.businessId, original.businessId);
    },
  );

  test(
    'classifies HTTP conflicts and creates a corrected item with a new key',
    () async {
      final service = createService();
      await service.initialize();
      final original = await enqueue(service);
      await service.synchronize((_) async {
        throw DioException(
          requestOptions: RequestOptions(path: '/journal-entries'),
          response: Response(
            requestOptions: RequestOptions(path: '/journal-entries'),
            statusCode: 409,
            data: {
              'error': {'message': 'Solde insuffisant.'},
            },
          ),
        );
      });

      final conflict = service.items.single;
      expect(conflict.status, BusinessJournalOutboxStatus.conflict);
      expect(conflict.attempts, 1);
      expect(conflict.lastError, 'Solde insuffisant.');

      final corrected = await service.resolveConflict(
        original.id,
        amount: 9000,
        description: 'Vente corrigée',
      );
      final updatedOriginal = service.items.firstWhere(
        (item) => item.id == original.id,
      );
      expect(corrected.amount, 9000);
      expect(corrected.idempotencyKey, isNot(original.idempotencyKey));
      expect(corrected.status, BusinessJournalOutboxStatus.pending);
      expect(updatedOriginal.resolutionItemId, corrected.id);
      expect(updatedOriginal.status, BusinessJournalOutboxStatus.conflict);
    },
  );

  test(
    'keeps permanent request failures visible and allows a manual retry',
    () async {
      final service = createService();
      await service.initialize();
      final item = await enqueue(service);
      await service.synchronize((_) async {
        throw DioException(
          requestOptions: RequestOptions(path: '/journal-entries'),
          response: Response(
            requestOptions: RequestOptions(path: '/journal-entries'),
            statusCode: 422,
            data: {
              'error': {'message': 'Catégorie invalide.'},
            },
          ),
        );
      });
      expect(service.items.single.status, BusinessJournalOutboxStatus.failed);
      expect(service.items.single.lastError, 'Catégorie invalide.');

      await service.retry(item.id);
      expect(service.items.single.status, BusinessJournalOutboxStatus.pending);
      expect(service.items.single.idempotencyKey, item.idempotencyKey);
    },
  );
}
