import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:uuid/uuid.dart';

import '../models/business_journal_outbox_item.dart';
import '../repositories/business_ledger_repository.dart';

typedef JournalEntrySender =
    Future<void> Function(BusinessJournalOutboxItem item);

abstract interface class OutboxSecretStore {
  Future<String?> read(String key);
  Future<void> write(String key, String value);
}

class SecureOutboxSecretStore implements OutboxSecretStore {
  SecureOutboxSecretStore([FlutterSecureStorage? storage])
    : _storage = storage ?? const FlutterSecureStorage();

  final FlutterSecureStorage _storage;

  @override
  Future<String?> read(String key) => _storage.read(key: key);

  @override
  Future<void> write(String key, String value) =>
      _storage.write(key: key, value: value);
}

class BusinessJournalOutboxService {
  static final Map<String, Future<void>> _closingByUid = {};
  static const legacyBoxName = 'business_journal_outbox_v1';
  static const quarantineBoxName = 'business_journal_outbox_quarantine_v1';
  static const _keyPrefix = 'business_journal_outbox_aes256_v2_';
  static const _quarantineKey = 'business_journal_outbox_quarantine_aes256_v1';

  final Uuid _uuid;
  final OutboxSecretStore _secrets;
  final List<int> Function(int length) _randomBytes;
  Box<String>? _box;
  Box<String>? _quarantine;
  String? _ownerUid;
  Future<void> _syncTail = Future<void>.value();
  Future<void>? _initialization;

  BusinessJournalOutboxService({
    Uuid? uuid,
    OutboxSecretStore? secretStore,
    List<int> Function(int length)? randomBytes,
  }) : _uuid = uuid ?? const Uuid(),
       _secrets = secretStore ?? SecureOutboxSecretStore(),
       _randomBytes = randomBytes ?? _secureRandomBytes;

  static List<int> _secureRandomBytes(int length) {
    final random = Random.secure();
    return List<int>.generate(length, (_) => random.nextInt(256));
  }

  String get ownerUid =>
      _ownerUid ??
      (throw StateError('La session du journal n’est pas initialisée.'));

  Future<void> initialize({required String ownerUid, String? hivePath}) {
    if (ownerUid.isEmpty) throw ArgumentError.value(ownerUid, 'ownerUid');
    return _initialization ??= _initializeForUid(ownerUid, hivePath);
  }

  Future<void> _initializeForUid(String ownerUid, String? hivePath) async {
    await _closingByUid[ownerUid];
    _ownerUid = ownerUid;
    if (hivePath != null && !Hive.isBoxOpen(legacyBoxName)) Hive.init(hivePath);
    final userBoxName =
        'business_journal_outbox_v2_${sha256.convert(utf8.encode(ownerUid))}';
    final userKeyName = '$_keyPrefix${sha256.convert(utf8.encode(ownerUid))}';
    final userKey = await _getOrCreateKey(
      userKeyName,
      boxAlreadyExists: await Hive.boxExists(userBoxName, path: hivePath),
    );
    _box = await _openEncryptedBox(userBoxName, userKey);

    final quarantineKey = await _getOrCreateKey(
      _quarantineKey,
      boxAlreadyExists: await Hive.boxExists(quarantineBoxName, path: hivePath),
    );
    _quarantine = await _openEncryptedBox(quarantineBoxName, quarantineKey);
    await _quarantineLegacyData(hivePath);

    // Requeue interrupted sends under this UID only. Keep their original keys.
    for (final item in items) {
      if (item.status == BusinessJournalOutboxStatus.syncing) {
        await _save(item.copyWith(status: BusinessJournalOutboxStatus.pending));
      }
    }
  }

  Future<List<int>> _getOrCreateKey(
    String keyName, {
    required bool boxAlreadyExists,
  }) async {
    final stored = await _secrets.read(keyName);
    if (stored != null) {
      final bytes = base64Url.decode(base64Url.normalize(stored));
      if (bytes.length != 32) {
        throw StateError('Clé locale du journal invalide.');
      }
      return bytes;
    }
    if (boxAlreadyExists) {
      throw StateError(
        'La clé sécurisée du journal est absente; ouverture refusée.',
      );
    }
    final bytes = _randomBytes(32);
    if (bytes.length != 32) {
      throw StateError('Échec de génération de clé locale.');
    }
    await _secrets.write(keyName, base64Url.encode(bytes));
    return bytes;
  }

  Future<Box<String>> _openEncryptedBox(String name, List<int> key) async {
    if (Hive.isBoxOpen(name)) return Hive.box<String>(name);
    return Hive.openBox<String>(name, encryptionCipher: HiveAesCipher(key));
  }

  Future<void> _quarantineLegacyData(String? hivePath) async {
    if (!Hive.isBoxOpen(legacyBoxName)) {
      final exists = await Hive.boxExists(legacyBoxName, path: hivePath);
      if (!exists) return;
      await Hive.openBox<String>(legacyBoxName, path: hivePath);
    }
    final legacy = Hive.box<String>(legacyBoxName);
    for (final legacyKey in legacy.keys.toList()) {
      final raw = legacy.get(legacyKey);
      if (raw == null) continue;
      final item = BusinessJournalOutboxItem.fromJson(
        Map<String, dynamic>.from(jsonDecode(raw) as Map),
      );
      final quarantineRecord = jsonEncode({'raw': raw, 'legacyKey': legacyKey});
      await _quarantine!.put(item.id, quarantineRecord);
      final persisted = _quarantine!.get(item.id);
      if (persisted != quarantineRecord) {
        throw StateError(
          'La mise en quarantaine du journal n’a pas été vérifiée.',
        );
      }
      await legacy.delete(legacyKey);
    }
    await legacy.flush();
    await legacy.compact();
    await legacy.close();
  }

  List<BusinessJournalOutboxItem> get items {
    final box = _requireBox();
    return box.values
        .map(
          (raw) => BusinessJournalOutboxItem.fromJson(
            Map<String, dynamic>.from(jsonDecode(raw) as Map),
          ),
        )
        .where((item) => item.ownerUid == ownerUid)
        .toList()
      ..sort((a, b) => a.createdAt.compareTo(b.createdAt));
  }

  Future<List<BusinessJournalOutboxItem>> listLegacyItemsForExplicitReview({
    required Future<bool> Function(String businessId) validateBusinessAccess,
  }) async {
    final candidates = _requireQuarantine().values
        .map(
          (record) => BusinessJournalOutboxItem.fromJson(
            Map<String, dynamic>.from(
              jsonDecode(jsonDecode(record)['raw'] as String) as Map,
            ),
          ),
        )
        .toList();
    final authorized = <BusinessJournalOutboxItem>[];
    for (final item in candidates) {
      if (await validateBusinessAccess(item.businessId)) authorized.add(item);
    }
    authorized.sort((a, b) => a.createdAt.compareTo(b.createdAt));
    return authorized;
  }

  Future<BusinessJournalOutboxItem> recoverLegacyItem(
    String itemId, {
    required Future<bool> Function(String businessId) validateBusinessAccess,
  }) async {
    final quarantine = _requireQuarantine();
    final record = quarantine.get(itemId);
    if (record == null) throw StateError('Écriture historique introuvable.');
    final raw = jsonDecode(record)['raw'] as String;
    final legacy = BusinessJournalOutboxItem.fromJson(
      Map<String, dynamic>.from(jsonDecode(raw) as Map),
    );
    if (!await validateBusinessAccess(legacy.businessId)) {
      throw StateError('Accès au journal PME non confirmé pour cette reprise.');
    }
    final recovered = legacy.copyWith(ownerUid: ownerUid);
    await _save(recovered);
    if (_box!.get(recovered.id) != recovered.encode()) {
      throw StateError(
        'La reprise de l’écriture historique n’a pas été vérifiée.',
      );
    }
    await quarantine.delete(itemId);
    return recovered;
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
      ownerUid: ownerUid,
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

  Future<void> synchronize(
    JournalEntrySender send, {
    required bool Function() sessionIsActive,
  }) {
    final next = _syncTail.then((_) => _synchronizeOnce(send, sessionIsActive));
    _syncTail = next.catchError((Object _) {});
    return next;
  }

  Future<void> _synchronizeOnce(
    JournalEntrySender send,
    bool Function() sessionIsActive,
  ) async {
    for (final queued
        in items
            .where((item) => item.status == BusinessJournalOutboxStatus.pending)
            .toList()) {
      if (!sessionIsActive() || queued.ownerUid != ownerUid) return;
      var item = queued.copyWith(
        status: BusinessJournalOutboxStatus.syncing,
        attempts: queued.attempts + 1,
        clearLastError: true,
      );
      await _save(item);
      try {
        if (!sessionIsActive()) {
          item = item.copyWith(status: BusinessJournalOutboxStatus.pending);
          await _save(item);
          return;
        }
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
      if (!sessionIsActive()) {
        // The request was authenticated by its captured token; do not let the
        // next account see or process this queue until it is active again.
        item = item.copyWith(status: BusinessJournalOutboxStatus.pending);
      }
      await _save(item);
    }
  }

  Future<void> close() async {
    final uid = _ownerUid;
    if (uid == null) return;
    final closing = () async {
      try {
        await _initialization;
      } catch (_) {
        // Still close any boxes opened before initialization failed.
      }
      await _syncTail;
      await _box?.close();
      _box = null;
      _ownerUid = null;
    }();
    _closingByUid[uid] = closing;
    try {
      await closing;
    } finally {
      if (identical(_closingByUid[uid], closing)) _closingByUid.remove(uid);
    }
  }

  Future<void> _save(BusinessJournalOutboxItem item) async {
    if (item.ownerUid != ownerUid) throw StateError('UID de file incorrect.');
    await _requireBox().put(item.id, item.encode());
  }

  Box<String> _requireBox() =>
      _box ?? (throw StateError('La file chiffrée n’est pas initialisée.'));
  Box<String> _requireQuarantine() =>
      _quarantine ??
      (throw StateError('La quarantaine n’est pas initialisée.'));
}
