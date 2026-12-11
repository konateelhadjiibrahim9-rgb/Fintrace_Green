import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:uuid/uuid.dart';
import '../models/business_journal_outbox_item.dart';
import '../repositories/business_ledger_repository.dart';

typedef JournalEntrySender =
    Future<void> Function(BusinessJournalOutboxItem item);

class BusinessJournalOutboxService {
  static const boxName = 'business_journal_outbox_v1';
  final Uuid _uuid;
  Box<String>? _box;
  Future<void> _syncTail = Future<void>.value();

  BusinessJournalOutboxService({Uuid? uuid}) : _uuid = uuid ?? const Uuid();

  Future<void> initialize({String? hivePath}) async {
    if (hivePath != null && !Hive.isBoxOpen(boxName)) Hive.init(hivePath);
    _box = Hive.isBoxOpen(boxName)
        ? Hive.box<String>(boxName)
        : await Hive.openBox<String>(boxName);

    // A process may have stopped while a request was in flight. Replaying it
    // with its original key is safe and avoids a permanent "syncing" state.
    for (final item in items) {
      if (item.status == BusinessJournalOutboxStatus.syncing) {
        await _save(item.copyWith(status: BusinessJournalOutboxStatus.pending));
      }
    }
  }

  List<BusinessJournalOutboxItem> get items {
    final box = _requireBox();
    return box.values
        .map(
          (raw) => BusinessJournalOutboxItem.fromJson(
            Map<String, dynamic>.from(jsonDecode(raw) as Map),
          ),
        )
        .toList()
      ..sort((a, b) => a.createdAt.compareTo(b.createdAt));
  }

  Future<BusinessJournalOutboxItem> enqueue({
    required String businessId,
    required String entryType,
    required String cashboxId,
    String? targetCashboxId,
    required int amount,
    String? category,
    String? description,
    required DateTime date,
  }) async {
    final now = DateTime.now().toUtc();
    final item = BusinessJournalOutboxItem(
      id: _uuid.v4(),
      businessId: businessId,
      idempotencyKey: _uuid.v4(),
      entryType: entryType,
      cashboxId: cashboxId,
      targetCashboxId: targetCashboxId,
      amount: amount,
      category: category?.trim().isEmpty == true ? null : category?.trim(),
      description: description?.trim().isEmpty == true
          ? null
          : description?.trim(),
      date: date,
      createdAt: now,
    );
    await _save(item);
    return item;
  }

  Future<BusinessJournalOutboxItem> resolveConflict(
    String itemId, {
    required int amount,
    String? description,
  }) async {
    final original = items.firstWhere((item) => item.id == itemId);
    if (original.status != BusinessJournalOutboxStatus.conflict) {
      throw StateError(
        'Seules les écritures en conflit peuvent être corrigées.',
      );
    }
    final replacement = await enqueue(
      businessId: original.businessId,
      entryType: original.entryType,
      cashboxId: original.cashboxId,
      targetCashboxId: original.targetCashboxId,
      amount: amount,
      category: original.category,
      description: description ?? original.description,
      date: original.date,
    );
    await _save(original.copyWith(resolutionItemId: replacement.id));
    return replacement;
  }

  Future<void> retry(String itemId) async {
    final item = items.firstWhere((value) => value.id == itemId);
    if (item.status == BusinessJournalOutboxStatus.synced) return;
    await _save(
      item.copyWith(
        status: BusinessJournalOutboxStatus.pending,
        clearLastError: true,
      ),
    );
  }

  Future<void> synchronize(JournalEntrySender send) {
    final next = _syncTail.then((_) => _synchronizeOnce(send));
    _syncTail = next.catchError((Object _) {});
    return next;
  }

  Future<void> _synchronizeOnce(JournalEntrySender send) async {
    final pending = items
        .where((item) => item.status == BusinessJournalOutboxStatus.pending)
        .toList();
    for (final queued in pending) {
      var item = queued.copyWith(
        status: BusinessJournalOutboxStatus.syncing,
        attempts: queued.attempts + 1,
        clearLastError: true,
      );
      await _save(item);
      try {
        await send(item);
        item = item.copyWith(
          status: BusinessJournalOutboxStatus.synced,
          clearLastError: true,
        );
      } catch (error) {
        final statusCode = error is DioException
            ? error.response?.statusCode
            : null;
        final status = statusCode == 409
            ? BusinessJournalOutboxStatus.conflict
            : statusCode != null && statusCode >= 400 && statusCode < 500
            ? BusinessJournalOutboxStatus.failed
            : BusinessJournalOutboxStatus.pending;
        item = item.copyWith(
          status: status,
          lastError: BusinessLedgerRepository.readableError(error),
        );
      }
      await _save(item);
    }
  }

  Future<void> _save(BusinessJournalOutboxItem item) =>
      _requireBox().put(item.id, item.encode());

  Box<String> _requireBox() =>
      _box ??
      (throw StateError('La file du journal PME n’est pas initialisée.'));
}
