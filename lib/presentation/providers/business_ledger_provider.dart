import 'package:fin_trace/data/models/business_model.dart';
import 'package:fin_trace/data/repositories/business_ledger_repository.dart';
import 'package:fin_trace/data/models/business_journal_outbox_item.dart';
import 'package:fin_trace/data/services/business_journal_outbox_service.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'dart:async';

final businessLedgerRepositoryProvider = Provider(
  (ref) => BusinessLedgerRepository(),
);

class BusinessJournalSyncState {
  final List<BusinessJournalOutboxItem> items;
  final bool isInitialized;
  final bool isOnline;
  final bool isSyncing;
  final String? error;

  const BusinessJournalSyncState({
    this.items = const [],
    this.isInitialized = false,
    this.isOnline = true,
    this.isSyncing = false,
    this.error,
  });

  BusinessJournalSyncState copyWith({
    List<BusinessJournalOutboxItem>? items,
    bool? isInitialized,
    bool? isOnline,
    bool? isSyncing,
    String? error,
    bool clearError = false,
  }) => BusinessJournalSyncState(
    items: items ?? this.items,
    isInitialized: isInitialized ?? this.isInitialized,
    isOnline: isOnline ?? this.isOnline,
    isSyncing: isSyncing ?? this.isSyncing,
    error: clearError ? null : error ?? this.error,
  );
}

class BusinessJournalSyncNotifier
    extends StateNotifier<BusinessJournalSyncState> {
  final BusinessJournalOutboxService _outbox;
  final BusinessLedgerRepository _repository;
  final Connectivity _connectivity;
  StreamSubscription<List<ConnectivityResult>>? _connectivitySubscription;
  late final Future<void> _ready;

  BusinessJournalSyncNotifier(
    this._outbox,
    this._repository, {
    Connectivity? connectivity,
  }) : _connectivity = connectivity ?? Connectivity(),
       super(const BusinessJournalSyncState()) {
    _ready = _initialize();
  }

  Future<void> _initialize() async {
    try {
      await _outbox.initialize();
      final current = await _connectivity.checkConnectivity();
      _publish(isOnline: _isConnected(current), initialized: true);
      _connectivitySubscription = _connectivity.onConnectivityChanged.listen(
        (results) {
          final online = _isConnected(results);
          _publish(isOnline: online);
          if (online) synchronize();
        },
        onError: (Object error) =>
            state = state.copyWith(error: error.toString()),
      );
      if (state.isOnline) await synchronize();
    } catch (error) {
      state = state.copyWith(
        isInitialized: true,
        error: 'Impossible d’initialiser la file du journal : $error',
      );
    }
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
    await _ready;
    final item = await _outbox.enqueue(
      businessId: businessId,
      entryType: entryType,
      cashboxId: cashboxId,
      targetCashboxId: targetCashboxId,
      amount: amount,
      category: category,
      description: description,
      date: date,
    );
    _publish();
    if (state.isOnline) await synchronize();
    return _outbox.items.firstWhere((value) => value.id == item.id);
  }

  Future<void> synchronize() async {
    if (!state.isOnline || state.isSyncing || !state.isInitialized) return;
    state = state.copyWith(isSyncing: true, clearError: true);
    try {
      await _outbox.synchronize((item) async {
        await _repository.sendOutboxItem(item);
      });
      _publish(isSyncing: false);
    } catch (error) {
      _publish(isSyncing: false, error: error.toString());
    }
  }

  Future<void> retry(String itemId) async {
    await _ready;
    await _outbox.retry(itemId);
    _publish();
    await synchronize();
  }

  Future<void> resolveConflict(
    String itemId, {
    required int amount,
    String? description,
  }) async {
    await _ready;
    await _outbox.resolveConflict(
      itemId,
      amount: amount,
      description: description,
    );
    _publish();
    await synchronize();
  }

  void _publish({
    bool? isOnline,
    bool? isSyncing,
    bool initialized = false,
    String? error,
  }) {
    state = state.copyWith(
      items: _outbox.items,
      isOnline: isOnline,
      isSyncing: isSyncing,
      isInitialized: initialized ? true : null,
      error: error,
      clearError: error == null && isSyncing == false,
    );
  }

  bool _isConnected(List<ConnectivityResult> results) =>
      results.any((result) => result != ConnectivityResult.none);

  @override
  void dispose() {
    _connectivitySubscription?.cancel();
    super.dispose();
  }
}

final businessJournalSyncProvider =
    StateNotifierProvider<
      BusinessJournalSyncNotifier,
      BusinessJournalSyncState
    >((ref) {
      final notifier = BusinessJournalSyncNotifier(
        BusinessJournalOutboxService(),
        ref.watch(businessLedgerRepositoryProvider),
      );
      ref.onDispose(notifier.dispose);
      return notifier;
    });

final businessCashboxesProvider =
    FutureProvider.family<List<BusinessCashboxModel>, String>(
      (ref, businessId) =>
          ref.watch(businessLedgerRepositoryProvider).getCashboxes(businessId),
    );

final businessJournalProvider =
    FutureProvider.family<BusinessJournalPage, (String, BusinessJournalFilter)>(
      (ref, query) => ref
          .watch(businessLedgerRepositoryProvider)
          .getJournalEntries(query.$1, query.$2),
    );

final businessCashboxSummaryProvider =
    FutureProvider.family<
      BusinessCashboxSummary,
      (String, String, DateTime, DateTime)
    >((ref, query) {
      return ref
          .watch(businessLedgerRepositoryProvider)
          .getCashboxSummary(
            query.$1,
            query.$2,
            startDate: query.$3,
            endDate: query.$4,
          );
    });
