import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../data/models/transaction_rule_model.dart';
import '../../data/repositories/firebase_transaction_rule_repository.dart';
import '../../data/services/rule_application_service.dart';
import 'firebase_provider.dart';
import 'transaction_provider.dart';
import '../../core/utils/app_logger.dart';

// Repository provider
final firebaseTransactionRuleRepositoryProvider = Provider((ref) {
  final firestore = ref.watch(firestoreProvider);
  return FirebaseTransactionRuleRepository(firestore);
});

// Service provider
final ruleApplicationServiceProvider = Provider((ref) {
  final ruleRepository = ref.watch(firebaseTransactionRuleRepositoryProvider);
  final transactionRepository = ref.watch(
    firebaseTransactionRepositoryProvider,
  );
  return RuleApplicationService(ruleRepository, transactionRepository);
});

// Provider para las reglas activas en tiempo real
final activeTransactionRulesProvider =
    StreamProvider.autoDispose<List<TransactionRuleModel>>((ref) {
      final user = ref.watch(currentUserProvider);
      final repository = ref.watch(firebaseTransactionRuleRepositoryProvider);

      if (user == null) {
        return Stream.value([]);
      }
      return repository.watchActiveRules(user.uid);
    });

// Provider para todas las reglas (activas e inactivas)
final allTransactionRulesProvider =
    FutureProvider.autoDispose<List<TransactionRuleModel>>((ref) async {
      final user = ref.watch(currentUserProvider);
      final repository = ref.watch(firebaseTransactionRuleRepositoryProvider);

      if (user == null) return [];
      return repository.getAllRules(user.uid);
    });

// Notifier pour les opérations CRUD
class TransactionRuleNotifier extends StateNotifier<AsyncValue<void>> {
  final FirebaseTransactionRuleRepository _repository;
  final String userId;
  final Ref ref;

  TransactionRuleNotifier({
    required FirebaseTransactionRuleRepository repository,
    required this.userId,
    required this.ref,
  }) : _repository = repository,
       super(const AsyncValue.data(null));

  /// Créer une nouvelle règle
  Future<void> createRule(TransactionRuleModel rule) async {
    state = const AsyncValue.loading();
    try {
      final ruleId = await _repository.createRule(rule);
      AppLogger.info('Règle créée avec ID: $ruleId');
      state = const AsyncValue.data(null);
      ref.invalidate(activeTransactionRulesProvider);
      ref.invalidate(allTransactionRulesProvider);
    } catch (e, st) {
      AppLogger.error('Erreur création règle', e, st);
      state = AsyncValue.error(e, st);
    }
  }

  /// Mettre à jour une règle existante
  Future<void> updateRule(TransactionRuleModel rule) async {
    state = const AsyncValue.loading();
    try {
      await _repository.updateRule(rule);
      AppLogger.info('Règle ${rule.id} mise à jour');
      state = const AsyncValue.data(null);
      ref.invalidate(activeTransactionRulesProvider);
      ref.invalidate(allTransactionRulesProvider);
    } catch (e, st) {
      AppLogger.error('Erreur mise à jour règle', e, st);
      state = AsyncValue.error(e, st);
    }
  }

  /// Supprimer une règle
  Future<void> deleteRule(String ruleId) async {
    state = const AsyncValue.loading();
    try {
      await _repository.deleteRule(userId, ruleId);
      AppLogger.info('Règle $ruleId supprimée');
      state = const AsyncValue.data(null);
      ref.invalidate(activeTransactionRulesProvider);
      ref.invalidate(allTransactionRulesProvider);
    } catch (e, st) {
      AppLogger.error('Erreur suppression règle', e, st);
      state = AsyncValue.error(e, st);
    }
  }

  /// Basculer l'état actif/inactif d'une règle
  Future<void> toggleRuleStatus(String ruleId, bool isActive) async {
    state = const AsyncValue.loading();
    try {
      await _repository.toggleRuleStatus(userId, ruleId, isActive);
      AppLogger.info('État règle $ruleId basculé');
      state = const AsyncValue.data(null);
      ref.invalidate(activeTransactionRulesProvider);
      ref.invalidate(allTransactionRulesProvider);
    } catch (e, st) {
      AppLogger.error('Erreur basculement état', e, st);
      state = AsyncValue.error(e, st);
    }
  }

  /// Réordonner les priorités des règles
  Future<void> reorderRules(
    List<MapEntry<String, int>> ruleIdPriorities,
  ) async {
    state = const AsyncValue.loading();
    try {
      await _repository.reorderRules(userId, ruleIdPriorities);
      AppLogger.info('Priorités des règles réorganisées');
      state = const AsyncValue.data(null);
      ref.invalidate(activeTransactionRulesProvider);
      ref.invalidate(allTransactionRulesProvider);
    } catch (e, st) {
      AppLogger.error('Erreur réorganisation priorités', e, st);
      state = AsyncValue.error(e, st);
    }
  }
}

// Provider du notifier pour les opérations CRUD
final transactionRuleNotifierProvider =
    StateNotifierProvider.family<
      TransactionRuleNotifier,
      AsyncValue<void>,
      String
    >((ref, userId) {
      final repository = ref.watch(firebaseTransactionRuleRepositoryProvider);
      return TransactionRuleNotifier(
        repository: repository,
        userId: userId,
        ref: ref,
      );
    });
