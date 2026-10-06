import 'dart:convert';
import 'package:hive_flutter/hive_flutter.dart';
import '../models/transaction_model.dart';
import '../../core/utils/app_logger.dart';

/// Service pour gérer la synchronisation offline
/// Stocke les transactions créées en offline et les sync quand online
class SyncService {
  static final SyncService _instance = SyncService._internal();
  static const String _syncQueueBox = 'sync_queue';
  static const String _lastSyncKey = 'last_sync';

  late Box<String> _syncBox;

  factory SyncService() {
    return _instance;
  }

  SyncService._internal();

  /// Initialiser le service Hive
  ///
  /// If [hivePath] is provided, use pure Hive initialization for tests
  /// and non-Flutter environments. Otherwise use Hive Flutter init.
  Future<void> initialize({String? hivePath}) async {
    try {
      if (hivePath != null) {
        Hive.init(hivePath);
      } else {
        await Hive.initFlutter();
      }

      if (Hive.isBoxOpen(_syncQueueBox)) {
        _syncBox = Hive.box<String>(_syncQueueBox);
      } else {
        _syncBox = await Hive.openBox<String>(_syncQueueBox);
      }

      AppLogger.info('SyncService initialized successfully');
    } catch (e, stackTrace) {
      AppLogger.error('Failed to initialize SyncService', e, stackTrace);
    }
  }

  /// Ajouter une transaction à la queue de sync
  Future<void> addToSyncQueue(TransactionModel transaction) async {
    try {
      // L'ID local est stable : une reprise ou un double clic ne doit pas
      // produire deux entrées destinées à la même transaction.
      final key = 'transaction_${transaction.id}';
      final payload = jsonEncode(transaction.toSyncJson());
      await _syncBox.put(key, payload);
      AppLogger.info('Transaction added to sync queue: $key');
    } catch (e, stackTrace) {
      AppLogger.error('Failed to add transaction to sync queue', e, stackTrace);
    }
  }

  /// Stable key reused for every retry of the same offline command.
  /// The quota is deliberately not touched while the item is only local.
  String idempotencyKeyFor(TransactionModel transaction) {
    return 'offline-transaction:${transaction.userId}:${transaction.id}';
  }

  /// Récupérer les transactions en attente de sync avec leur clé Hive
  List<MapEntry<String, TransactionModel>> getPendingTransactionEntries() {
    try {
      final List<MapEntry<String, TransactionModel>> pending = [];

      for (final entry in _syncBox.toMap().entries) {
        if (!entry.key.toString().startsWith('transaction_')) {
          continue;
        }

        final raw = entry.value;
        if (raw.isNotEmpty) {
          try {
            final data = jsonDecode(raw) as Map<String, dynamic>;
            final transaction = TransactionModel.fromSyncJson(data);
            pending.add(MapEntry(entry.key.toString(), transaction));
            AppLogger.info('Found pending transaction: ${entry.key}');
          } catch (error, stackTrace) {
            AppLogger.error(
              'Failed to parse pending transaction ${entry.key}',
              error,
              stackTrace,
            );
          }
        }
      }

      return pending;
    } catch (e, stackTrace) {
      AppLogger.error(
        'Failed to get pending transaction entries',
        e,
        stackTrace,
      );
      return [];
    }
  }

  /// Récupérer toutes les transactions en attente de sync
  List<TransactionModel> getPendingTransactions() {
    return getPendingTransactionEntries().map((entry) => entry.value).toList();
  }

  /// Marquer une transaction comme syncée et la supprimer de la queue
  Future<void> markAsSynced(String transactionKey) async {
    try {
      await _syncBox.delete(transactionKey);
      AppLogger.info('Transaction marked as synced: $transactionKey');
    } catch (e, stackTrace) {
      AppLogger.error('Failed to mark transaction as synced', e, stackTrace);
    }
  }

  /// Définir la dernière date de sync
  Future<void> setLastSync(DateTime dateTime) async {
    try {
      await _syncBox.put(_lastSyncKey, dateTime.toIso8601String());
      AppLogger.info('Last sync updated: ${dateTime.toIso8601String()}');
    } catch (e, stackTrace) {
      AppLogger.error('Failed to set last sync', e, stackTrace);
    }
  }

  /// Obtenir la dernière date de sync
  DateTime? getLastSync() {
    try {
      final lastSync = _syncBox.get(_lastSyncKey);
      if (lastSync != null) {
        return DateTime.parse(lastSync);
      }
      return null;
    } catch (e, stackTrace) {
      AppLogger.error('Failed to get last sync', e, stackTrace);
      return null;
    }
  }

  /// Vérifier s'il y a des transactions en attente
  bool hasPendingTransactions() {
    try {
      final pending = _syncBox.keys
          .where((key) => key.toString().startsWith('transaction_'))
          .toList();
      return pending.isNotEmpty;
    } catch (e, stackTrace) {
      AppLogger.error('Failed to check pending transactions', e, stackTrace);
      return false;
    }
  }

  /// Nombre de transactions en attente
  int getPendingCount() {
    try {
      final pending = _syncBox.keys
          .where((key) => key.toString().startsWith('transaction_'))
          .length;
      return pending;
    } catch (e, stackTrace) {
      AppLogger.error('Failed to get pending count', e, stackTrace);
      return 0;
    }
  }

  /// Vider toute la queue (après sync réussi)
  Future<void> clearSyncQueue() async {
    try {
      await _syncBox.clear();
      AppLogger.info('Sync queue cleared');
    } catch (e, stackTrace) {
      AppLogger.error('Failed to clear sync queue', e, stackTrace);
    }
  }

  /// Obtenir le statut de la queue
  Map<String, dynamic> getSyncStatus() {
    return {
      'hasPending': hasPendingTransactions(),
      'pendingCount': getPendingCount(),
      'lastSync': getLastSync(),
    };
  }
}
