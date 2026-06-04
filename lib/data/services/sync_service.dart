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
  Future<void> initialize() async {
    try {
      // Initialiser Hive avec la méthode hive_flutter
      await Hive.initFlutter();
      _syncBox = await Hive.openBox<String>(_syncQueueBox);
      AppLogger.info('SyncService initialized successfully');
    } catch (e, stackTrace) {
      AppLogger.error('Failed to initialize SyncService', e, stackTrace);
    }
  }

  /// Ajouter une transaction à la queue de sync
  Future<void> addToSyncQueue(TransactionModel transaction) async {
    try {
      final key = 'transaction_${DateTime.now().millisecondsSinceEpoch}';
      await _syncBox.put(key, transaction.toJson().toString());
      AppLogger.info('Transaction added to sync queue: $key');
    } catch (e, stackTrace) {
      AppLogger.error('Failed to add transaction to sync queue', e, stackTrace);
    }
  }

  /// Récupérer toutes les transactions en attente de sync
  List<TransactionModel> getPendingTransactions() {
    try {
      final List<TransactionModel> pending = [];

      for (final entry in _syncBox.toMap().entries) {
        if (entry.key.toString().startsWith('transaction_')) {
          // Parse JSON string back to TransactionModel
          // Vous devez implémenter le parsing selon votre modèle
          AppLogger.info('Found pending transaction: ${entry.key}');
        }
      }

      return pending;
    } catch (e, stackTrace) {
      AppLogger.error('Failed to get pending transactions', e, stackTrace);
      return [];
    }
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
