import 'package:fin_trace/data/models/business_model.dart';
import 'package:fin_trace/data/repositories/business_ledger_repository.dart';
import 'package:fin_trace/data/models/business_journal_outbox_item.dart';
import 'package:fin_trace/data/models/business_obligation_model.dart';
import 'package:fin_trace/data/services/business_journal_outbox_service.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:fin_trace/presentation/providers/firebase_auth_provider.dart';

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
  final String? _ownerUid;
  bool _disposed = false;
  StreamSubscription<List<ConnectivityResult>>? _connectivitySubscription;
  StreamSubscription<User?>? _authSubscription;
  late final Future<void> _ready;

  BusinessJournalSyncNotifier(
    this._outbox,
    this._repository, {
    String? ownerUid,
    Connectivity? connectivity,
  }) : _ownerUid = ownerUid,
       _connectivity = connectivity ?? Connectivity(),
       super(const BusinessJournalSyncState()) {
    if (ownerUid != null) {
      _authSubscription = FirebaseAuth.instance.authStateChanges().listen((
        user,
      ) {
        if (user?.uid != ownerUid && !_disposed) {
          state = state.copyWith(
            items: const [],
            isInitialized: false,
            isSyncing: false,
          );
        }
      });
    }
    _ready = ownerUid == null ? Future<void>.value() : _initialize();
  }

  Future<void> _initialize() async {
    try {
      await _outbox.initialize(ownerUid: _ownerUid!);
      if (!_sessionIsActive()) return;
      final current = await _connectivity.checkConnectivity();
      _publish(isOnline: _isConnected(current), initialized: true);
      _connectivitySubscription = _connectivity.onConnectivityChanged.listen(
        (results) {
          final online = _isConnected(results);
          _publish(isOnline: online);
          if (online) synchronize();
        },
        onError: (Object error) {
          if (!_disposed) state = state.copyWith(error: error.toString());
        },
      );
      if (state.isOnline) await synchronize();
    } catch (error) {
      if (_disposed) return;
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
    _requireActiveSession();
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
    _requireActiveSession();
    _publish();
    if (state.isOnline) await synchronize();
    return _outbox.items.firstWhere((value) => value.id == item.id);
  }

  Future<void> synchronize() async {
    if (!state.isOnline || state.isSyncing || !state.isInitialized) return;
    if (!_sessionIsActive()) return;
    state = state.copyWith(isSyncing: true, clearError: true);
    try {
      await _outbox.synchronize(
        (item) => _repository.sendOutboxItem(item, expectedUid: _ownerUid!),
        sessionIsActive: _sessionIsActive,
      );
      _publish(isSyncing: false);
    } catch (error) {
      _publish(isSyncing: false, error: error.toString());
    }
  }

  Future<void> retry(String itemId) async {
    await _ready;
    _requireActiveSession();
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
    _requireActiveSession();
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
    if (_disposed) return;
    if (!_sessionIsActive()) {
      state = state.copyWith(items: const [], isSyncing: false);
      return;
    }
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

  bool _sessionIsActive() =>
      !_disposed &&
      _ownerUid != null &&
      FirebaseAuth.instance.currentUser?.uid == _ownerUid;

  void _requireActiveSession() {
    if (!_sessionIsActive()) {
      throw StateError('La session a changé; le journal local est verrouillé.');
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _connectivitySubscription?.cancel();
    _authSubscription?.cancel();
    _outbox.close();
    super.dispose();
  }
}

final businessJournalSyncProvider =
    StateNotifierProvider<
      BusinessJournalSyncNotifier,
      BusinessJournalSyncState
    >((ref) {
      final uid = ref.watch(authStateProvider).valueOrNull?.uid;
      final notifier = BusinessJournalSyncNotifier(
        BusinessJournalOutboxService(),
        ref.watch(businessLedgerRepositoryProvider),
        ownerUid: uid,
      );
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

// Increment after a successful obligation mutation for this business.
final businessObligationsRevisionProvider = StateProvider.family<int, String>(
  (ref, businessId) => 0,
);

void invalidateBusinessObligations(WidgetRef ref, String businessId) {
  ref.read(businessObligationsRevisionProvider(businessId).notifier).state++;
}

final businessObligationsProvider = FutureProvider.autoDispose
    .family<BusinessObligationPage, (String, BusinessObligationKind, int)>((
      ref,
      query,
    ) {
      ref.watch(businessObligationsRevisionProvider(query.$1));
      return ref
          .watch(businessLedgerRepositoryProvider)
          .getObligations(query.$1, query.$2, page: query.$3);
    });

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
