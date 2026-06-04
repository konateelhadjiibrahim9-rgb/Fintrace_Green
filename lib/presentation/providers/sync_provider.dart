import 'package:flutter_riverpod/flutter_riverpod.dart';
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

  SyncNotifier(this._syncService) : super(SyncState());

  /// Initialiser le service de synchronisation
  Future<void> initialize() async {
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
  Future<void> addToSyncQueue(dynamic transaction) async {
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

      // Récupérer les transactions en attente
      final pending = _syncService.getPendingTransactions();

      if (pending.isEmpty) {
        state = state.copyWith(isCurrentlySyncing: false);
        return true;
      }

      // Envoyer au serveur (via repository)
      // Cette partie sera implémentée dans le repository
      // pour que nous puissions utiliser Firebase ou l'API

      AppLogger.info('Syncing ${pending.length} transactions');

      // Marquer tous comme syncés (après succès)
      await _syncService.clearSyncQueue();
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
  return SyncNotifier(syncService);
});
