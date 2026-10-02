import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fin_trace/data/models/transaction_model.dart';
import 'package:fin_trace/presentation/providers/transaction_provider.dart';
import 'package:fin_trace/data/repositories/firebase_transaction_repository.dart';
import '../../data/services/sync_service.dart';
import '../../core/utils/app_logger.dart';

/// Provider pour le service de synchronisation
final syncServiceProvider = Provider<SyncService>((ref) {
  return SyncService();
});

/// État du service de synchronisation
class SyncState {
  final bool isInitialized;
  final bool hasPendingTransactions;
  final int pendingCount;
  final DateTime? lastSync;
  final bool isCurrentlySyncing;
  final String? syncError;

  SyncState({
    this.isInitialized = false,
    this.hasPendingTransactions = false,
    this.pendingCount = 0,
    this.lastSync,
    this.isCurrentlySyncing = false,
    this.syncError,
  });

  SyncState copyWith({
    bool? isInitialized,
    bool? hasPendingTransactions,
    int? pendingCount,
    DateTime? lastSync,
    bool? isCurrentlySyncing,
    String? syncError,
  }) {
    return SyncState(
      isInitialized: isInitialized ?? this.isInitialized,
      hasPendingTransactions:
          hasPendingTransactions ?? this.hasPendingTransactions,
      pendingCount: pendingCount ?? this.pendingCount,
      lastSync: lastSync ?? this.lastSync,
      isCurrentlySyncing: isCurrentlySyncing ?? this.isCurrentlySyncing,
      syncError: syncError ?? this.syncError,
    );
  }
}

/// StateNotifier pour gérer la synchronisation
class SyncNotifier extends StateNotifier<SyncState> {
  final SyncService _syncService;
  final FirebaseTransactionRepository _transactionRepository;
  bool _isInitialized = false;

  SyncNotifier(
    this._syncService,
    this._transactionRepository,
  ) : super(SyncState()) {
    _init();
  }

  Future<void> _init() async {
    if (_isInitialized) return;
    _isInitialized = true;

    try {
      await _syncService.initialize();
      _updateSyncStatus();
      AppLogger.info('SyncService initialized');
    } catch (e, stackTrace) {
      AppLogger.error('Failed to initialize SyncService', e, stackTrace);
    }
  }

  /// Mettre à jour le statut de synchronisation
  void _updateSyncStatus() {
    final status = _syncService.getSyncStatus();
    state = state.copyWith(
      isInitialized: true,
      hasPendingTransactions: status['hasPending'] ?? false,
      pendingCount: status['pendingCount'] ?? 0,
      lastSync: status['lastSync'],
      syncError: null,
    );
  }

  /// Ajouter une transaction à la queue de synchronisation
  Future<void> addToSyncQueue(TransactionModel transaction) async {
    try {
      await _syncService.addToSyncQueue(transaction);
      _updateSyncStatus();
      AppLogger.info('Transaction added to sync queue');
    } catch (e, stackTrace) {
      AppLogger.error('Failed to add transaction to sync queue', e, stackTrace);
      state = state.copyWith(syncError: e.toString());
    }
  }

  /// Synchroniser les transactions en attente
  Future<bool> syncPendingTransactions() async {
    try {
      state = state.copyWith(isCurrentlySyncing: true);

      final pendingEntries = _syncService.getPendingTransactionEntries();
      if (pendingEntries.isEmpty) {
        state = state.copyWith(isCurrentlySyncing: false);
        return true;
      }

      AppLogger.info('Syncing ${pendingEntries.length} transactions');

      for (final entry in pendingEntries) {
        try {
          await _transactionRepository.createOfflineTransaction(
            transaction: entry.value,
            idempotencyKey: _syncService.idempotencyKeyFor(entry.value),
          );
          await _syncService.markAsSynced(entry.key);
          AppLogger.info('Transaction synced: ${entry.key}');
        } catch (e, stackTrace) {
          AppLogger.error(
            'Failed to sync pending transaction ${entry.key}',
            e,
            stackTrace,
          );
          state = state.copyWith(
            isCurrentlySyncing: false,
            syncError:
                'Erreur lors de la sync de la transaction ${entry.key}',
          );
          return false;
        }
      }

      await _syncService.setLastSync(DateTime.now());
      _updateSyncStatus();
      state = state.copyWith(isCurrentlySyncing: false);

      AppLogger.info('Sync completed successfully');
      return true;
    } catch (e, stackTrace) {
      AppLogger.error('Failed to sync pending transactions', e, stackTrace);
      state = state.copyWith(
        isCurrentlySyncing: false,
        syncError: e.toString(),
      );
      return false;
    }
  }

  /// Forcer un refresh du statut
  void refreshSyncStatus() {
    _updateSyncStatus();
  }

  /// Vider la queue (appel manuel)
  Future<void> clearQueue() async {
    try {
      await _syncService.clearSyncQueue();
      _updateSyncStatus();
      AppLogger.info('Sync queue cleared');
    } catch (e, stackTrace) {
      AppLogger.error('Failed to clear sync queue', e, stackTrace);
    }
  }
}

/// Provider StateNotifier pour la synchronisation
final syncProvider = StateNotifierProvider<SyncNotifier, SyncState>((ref) {
  final syncService = ref.watch(syncServiceProvider);
  final transactionRepository = ref.watch(firebaseTransactionRepositoryProvider);
  return SyncNotifier(syncService, transactionRepository);
});
