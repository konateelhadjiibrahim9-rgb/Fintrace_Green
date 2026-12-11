import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:crypto/crypto.dart';
import 'package:fin_trace/data/models/business_journal_outbox_item.dart';
import 'package:fin_trace/data/services/business_journal_outbox_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive_flutter/hive_flutter.dart';

class MemorySecretStore implements OutboxSecretStore {
  final Map<String, String> values = {};

  @override
  Future<String?> read(String key) async => values[key];

  @override
  Future<void> write(String key, String value) async => values[key] = value;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory directory;
  late MemorySecretStore secrets;

  setUp(() async {
    directory = await Directory.systemTemp.createTemp(
      'fintrace_business_outbox',
    );
    secrets = MemorySecretStore();
    Hive.init(directory.path);
  });

  tearDown(() async {
    await Hive.close();
    await directory.delete(recursive: true);
  });

  BusinessJournalOutboxService createService() =>
      BusinessJournalOutboxService(secretStore: secrets);

  Future<BusinessJournalOutboxItem> enqueue(
    BusinessJournalOutboxService service, {
    String? targetCashboxId,
  }) => service.enqueue(
    businessId: 'business-1',
    entryType: targetCashboxId == null ? 'income' : 'transfer',
    cashboxId: 'cash-1',
    targetCashboxId: targetCashboxId,
    amount: 12000,
    category: 'ventes',
    description: 'Vente comptoir privée',
    date: DateTime.utc(2026, 12, 11, 9),
  );

  test('stores the queue encrypted and uses a stable idempotency key', () async {
    final service = createService();
    await service.initialize(ownerUid: 'user-a');
    final item = await enqueue(service);
    expect(service.items.single.status, BusinessJournalOutboxStatus.pending);

    final rawFile = File(
      '${directory.path}/business_journal_outbox_v2_${sha256.convert(utf8.encode('user-a'))}.hive',
    );
    final fileContents = await rawFile.readAsBytes();
    expect(
      utf8.decode(fileContents, allowMalformed: true),
      isNot(contains('Vente comptoir privée')),
    );

    final sentKeys = <String>[];
    await service.synchronize(
      (queued) async => sentKeys.add(queued.idempotencyKey),
      sessionIsActive: () => true,
    );
    await service.synchronize(
      (queued) async => sentKeys.add(queued.idempotencyKey),
      sessionIsActive: () => true,
    );
    expect(sentKeys, [item.idempotencyKey]);
    expect(service.items.single.status, BusinessJournalOutboxStatus.synced);
    expect(service.items.single.attempts, 1);
  });

  test('separates each user and refuses a send after session change', () async {
    final first = createService();
    await first.initialize(ownerUid: 'user-a');
    final item = await enqueue(first);
    var sendCount = 0;
    await first.synchronize(
      (_) async => sendCount++,
      sessionIsActive: () => false,
    );
    expect(sendCount, 0);
    expect(first.items.single.status, BusinessJournalOutboxStatus.pending);
    await first.close();

    final second = createService();
    await second.initialize(ownerUid: 'user-b');
    expect(second.items, isEmpty);
    await second.synchronize(
      (_) async => sendCount++,
      sessionIsActive: () => false,
    );
    expect(sendCount, 0);
    expect(second.items, isEmpty);
    await second.close();

    final again = createService();
    await again.initialize(ownerUid: 'user-a');
    expect(again.items.single.id, item.id);
    expect(again.items.single.ownerUid, 'user-a');
  });

  test(
    'fails closed when the secure storage key is missing for an existing box',
    () async {
      final service = createService();
      await service.initialize(ownerUid: 'user-a');
      await enqueue(service);
      await service.close();
      secrets.values.clear();

      final reopened = createService();
      await expectLater(
        reopened.initialize(ownerUid: 'user-a'),
        throwsStateError,
      );
      expect(secrets.values, isEmpty);
    },
  );

  test(
    'quarantines legacy plaintext without sending and supports explicit recovery',
    () async {
      final legacy = await Hive.openBox<String>(
        BusinessJournalOutboxService.legacyBoxName,
      );
      const legacyRaw =
          '{"id":"legacy-1","businessId":"business-1","idempotencyKey":"stable-old-key","entryType":"income","cashboxId":"cash-1","amount":12000,"category":"ventes","description":"legacy private text","date":"2026-12-11T09:00:00.000Z","createdAt":"2026-12-11T09:01:00.000Z","status":"pending","attempts":2}';
      await legacy.put('legacy-1', legacyRaw);

      final service = createService();
      await service.initialize(ownerUid: 'user-a');
      final quarantineBytes = await File(
        '${directory.path}/${BusinessJournalOutboxService.quarantineBoxName}.hive',
      ).readAsBytes();
      expect(
        utf8.decode(quarantineBytes, allowMalformed: true),
        isNot(contains('legacy private text')),
      );
      expect(service.items, isEmpty);
      expect(
        Hive.isBoxOpen(BusinessJournalOutboxService.legacyBoxName),
        isFalse,
      );
      var sendCount = 0;
      await service.synchronize(
        (_) async => sendCount++,
        sessionIsActive: () => true,
      );
      expect(sendCount, 0);
      expect(
        await service.listLegacyItemsForExplicitReview(
          validateBusinessAccess: (_) async => false,
        ),
        isEmpty,
      );
      expect(
        (await service.listLegacyItemsForExplicitReview(
          validateBusinessAccess: (_) async => true,
        )).single.ownerUid,
        isEmpty,
      );
      await expectLater(
        service.recoverLegacyItem(
          'legacy-1',
          validateBusinessAccess: (_) async => false,
        ),
        throwsStateError,
      );
      expect(service.items, isEmpty);

      final recovered = await service.recoverLegacyItem(
        'legacy-1',
        validateBusinessAccess: (_) async => true,
      );
      expect(recovered.ownerUid, 'user-a');
      expect(recovered.idempotencyKey, 'stable-old-key');
      expect(recovered.attempts, 2);
      expect(service.items.single.id, recovered.id);
    },
  );

  test(
    'preserves transfer target and idempotency key across transient retry',
    () async {
      final service = createService();
      await service.initialize(ownerUid: 'user-a');
      final item = await enqueue(service, targetCashboxId: 'cash-2');
      await service.synchronize((_) async {
        throw DioException(
          requestOptions: RequestOptions(path: '/journal-entries'),
        );
      }, sessionIsActive: () => true);
      expect(service.items.single.status, BusinessJournalOutboxStatus.pending);
      await service.synchronize((queued) async {
        expect(queued.targetCashboxId, 'cash-2');
        expect(queued.idempotencyKey, item.idempotencyKey);
      }, sessionIsActive: () => true);
      expect(service.items.single.status, BusinessJournalOutboxStatus.synced);
    },
  );

  test(
    'creates a corrected conflict with a new key and retries with the same key',
    () async {
      final service = createService();
      await service.initialize(ownerUid: 'user-a');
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
      }, sessionIsActive: () => true);
      expect(service.items.single.status, BusinessJournalOutboxStatus.conflict);
      final corrected = await service.resolveConflict(
        original.id,
        amount: 9000,
        description: 'Vente corrigée',
      );
      expect(corrected.idempotencyKey, isNot(original.idempotencyKey));
      final retryKeys = <String>[];
      await service.synchronize(
        (queued) async => retryKeys.add(queued.idempotencyKey),
        sessionIsActive: () => true,
      );
      expect(retryKeys, [corrected.idempotencyKey]);
    },
  );
}
