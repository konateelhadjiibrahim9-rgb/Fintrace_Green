import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fin_trace/data/models/transaction_model.dart';
import 'package:fin_trace/data/repositories/firebase_transaction_repository.dart';
import 'package:fin_trace/presentation/providers/firebase_auth_provider.dart';
import 'package:fin_trace/presentation/providers/budget_provider.dart';
import 'package:fin_trace/presentation/providers/unified_transaction_provider.dart';
import 'package:fin_trace/core/utils/app_logger.dart';
import 'package:fin_trace/presentation/widgets/transaction_filter_widget.dart';

/// Classe pour représenter une plage de dates
class DateRange {
  final DateTime start;
  final DateTime end;

  const DateRange({required this.start, required this.end});

  // Alias pour compatibilité avec le code existant
  DateTime get startDate => start;
  DateTime get endDate => end;

  bool contains(DateTime date) {
    return date.isAfter(start.subtract(const Duration(days: 1))) &&
        date.isBefore(end.add(const Duration(days: 1)));
  }
}

// Notifier pour forcer recalcul des transactions
class TransactionRefreshNotifier extends StateNotifier<int> {
  TransactionRefreshNotifier() : super(0);

  void refresh() {
    state++;
  }
}

final transactionRefreshProvider =
    StateNotifierProvider<TransactionRefreshNotifier, int>((ref) {
      return TransactionRefreshNotifier();
    });

// Solde par compte (inclut transferts entrants/sortants)
final accountBalanceProvider =
    FutureProvider.family<double, (String, DateRange)>((ref, params) async {
      ref.watch(transactionRefreshProvider);

      final (accountId, dateRange) = params;
      final authState = ref.watch(firebaseAuthProvider);
      final repository = ref.watch(firebaseTransactionRepositoryProvider);

      final user = authState.maybeWhen(
        data: (user) => user,
        orElse: () => null,
      );
      if (user == null) return 0;
      if (accountId.trim().isEmpty) return 0;

      try {
        return await repository.calculateAccountBalance(
          userId: user.uid,
          accountId: accountId,
          startDate: dateRange.startDate,
          endDate: dateRange.endDate,
        );
      } catch (e, st) {
        AppLogger.error('Erreur calcul solde compte', e, st);
        return 0;
      }
    });

// Repository Provider
final firebaseTransactionRepositoryProvider = Provider((ref) {
  return FirebaseTransactionRepository();
});

// Récentes transactions Stream Provider (unifié: bancaires + Mobile Money)
final recentTransactionsProvider = StreamProvider<List<UnifiedTransaction>>((
  ref,
) {
  final authState = ref.watch(firebaseAuthProvider);
  final unifiedService = ref.watch(unifiedTransactionServiceProvider);

  return authState.maybeWhen(
    data: (user) {
      if (user == null) {
        AppLogger.warning('⚠️ recentTransactionsProvider: user null');
        return Stream.empty();
      }

      AppLogger.info(
        '🔄 recentTransactionsProvider: Création stream pour ${user.uid}',
      );

      // Créer un stream qui combine les transactions bancaires et Mobile Money
      // Le stream écoute Firestore en temps réel, pas besoin de refresh manuel
      return unifiedService.getUnifiedTransactionsStream(user.uid);
    },
    orElse: () => Stream.empty(),
  );
});

// Transactions avec filtres avancés (UNIFIÉ: bancaires + Mobile Money) - TEMPS RÉEL
final filteredTransactionsProvider =
    StreamProvider.family<List<TransactionModel>, TransactionFilter>((
      ref,
      filter,
    ) {
      final authState = ref.watch(firebaseAuthProvider);
      final unifiedService = ref.watch(unifiedTransactionServiceProvider);

      final user = authState.maybeWhen(
        data: (user) => user,
        orElse: () => null,
      );

      if (user == null) return Stream.value([]);

      // Utiliser le stream unifié pour écouter en temps réel
      return unifiedService.getUnifiedTransactionsStream(user.uid).map((
        allUnifiedTransactions,
      ) {
        AppLogger.info(
          '🔍 Stream filtré: ${allUnifiedTransactions.length} transactions reçues (${allUnifiedTransactions.where((t) => t.accountType == AccountType.bank).length} bancaires + ${allUnifiedTransactions.where((t) => t.accountType == AccountType.mobileMoney).length} MM)',
        );

        // Convertir en TransactionModel
        var transactions = allUnifiedTransactions.map((t) {
          final category =
              t.categoryName ??
              (t.type == TransactionType.income ? 'Revenu' : 'Dépense');

          return TransactionModel(
            id: t.id,
            userId: t.userId,
            accountId: t.accountId,
            accountType: t.accountType == AccountType.mobileMoney
                ? TransactionAccountType.mobileMoney
                : TransactionAccountType.bank,
            title: t.title,
            description: t.description ?? '',
            amount: t.amount,
            type: t.type,
            category: category,
            date: Timestamp.fromDate(t.date),
            createdAt: Timestamp.fromDate(DateTime.now()),
          );
        }).toList();

        // Appliquer les filtres
        if (filter.accountId != null && filter.accountId!.isNotEmpty) {
          transactions = transactions
              .where((t) => t.accountId == filter.accountId)
              .toList();
        }

        if (filter.startDate != null) {
          transactions = transactions
              .where((t) => !t.date.toDate().isBefore(filter.startDate!))
              .toList();
        }

        if (filter.endDate != null) {
          transactions = transactions
              .where((t) => !t.date.toDate().isAfter(filter.endDate!))
              .toList();
        }

        if (filter.type != null) {
          transactions = transactions
              .where((t) => t.type == filter.type)
              .toList();
        }

        if (filter.category != null && filter.category!.isNotEmpty) {
          transactions = transactions
              .where(
                (t) =>
                    t.category.toLowerCase() == filter.category!.toLowerCase(),
              )
              .toList();
        }

        if (filter.minAmount != null) {
          transactions = transactions
              .where((t) => t.amount >= filter.minAmount!)
              .toList();
        }

        if (filter.maxAmount != null) {
          transactions = transactions
              .where((t) => t.amount <= filter.maxAmount!)
              .toList();
        }

        if (filter.searchDescription != null &&
            filter.searchDescription!.isNotEmpty) {
          final search = filter.searchDescription!.toLowerCase();
          transactions = transactions
              .where(
                (t) =>
                    t.title.toLowerCase().contains(search) ||
                    t.description.toLowerCase().contains(search),
              )
              .toList();
        }

        // Trier
        transactions.sort((a, b) {
          int comparison;
          switch (filter.sortBy) {
            case 'amount':
              comparison = a.amount.compareTo(b.amount);
              break;
            case 'category':
              comparison = a.category.compareTo(b.category);
              break;
            case 'title':
              comparison = a.title.compareTo(b.title);
              break;
            case 'date':
            default:
              comparison = a.date.compareTo(b.date);
              break;
          }
          return filter.sortDescending ? -comparison : comparison;
        });

        // Limiter
        if (transactions.length > 200) {
          transactions = transactions.sublist(0, 200);
        }

        AppLogger.info(
          '✅ Transactions filtrées (stream): ${transactions.length} trouvées',
        );
        return transactions;
      });
    });

// Ancien provider Future (déprécié - gardé pour compatibilité)
@Deprecated('Utilisez filteredTransactionsProvider (stream) à la place')
final filteredTransactionsFutureProvider =
    FutureProvider.family<List<TransactionModel>, TransactionFilter>((
      ref,
      filter,
    ) async {
      final authState = ref.watch(firebaseAuthProvider);
      final unifiedService = ref.watch(unifiedTransactionServiceProvider);

      final user = authState.maybeWhen(
        data: (user) => user,
        orElse: () => null,
      );

      if (user == null) return [];

      try {
        // Récupérer toutes les transactions unifiées (bancaires + Mobile Money)
        AppLogger.info(
          '🔍 Récupération transactions pour user: ${user.uid}, filter: accountId=${filter.accountId}',
        );
        final allUnifiedTransactions = await unifiedService.getAllTransactions(
          user.uid,
        );
        AppLogger.info(
          '✅ ${allUnifiedTransactions.length} transactions unifiées récupérées (${allUnifiedTransactions.where((t) => t.accountType == AccountType.bank).length} bancaires + ${allUnifiedTransactions.where((t) => t.accountType == AccountType.mobileMoney).length} MM)',
        );

        // Convertir en TransactionModel avec gestion des champs manquants
        var transactions = allUnifiedTransactions.map((t) {
          // Utiliser categoryName de UnifiedTransaction
          final category =
              t.categoryName ??
              (t.type == TransactionType.income ? 'Revenu' : 'Dépense');

          return TransactionModel(
            id: t.id,
            userId: t.userId,
            accountId: t.accountId,
            accountType: t.accountType == AccountType.mobileMoney
                ? TransactionAccountType.mobileMoney
                : TransactionAccountType.bank,
            title: t.title,
            description: t.description ?? '', // Valeur par défaut si null
            amount: t.amount,
            type: t.type,
            category: category,
            date: Timestamp.fromDate(t.date),
            createdAt: Timestamp.fromDate(DateTime.now()),
          );
        }).toList();

        // Appliquer les filtres
        if (filter.accountId != null && filter.accountId!.isNotEmpty) {
          AppLogger.info('🔍 Filtre accountId appliqué: ${filter.accountId}');
          final beforeCount = transactions.length;
          transactions = transactions
              .where((t) => t.accountId == filter.accountId)
              .toList();
          AppLogger.info(
            '📊 Filtre accountId: $beforeCount → ${transactions.length} transactions',
          );
        } else {
          AppLogger.info(
            'ℹ️ Aucun filtre accountId (affichage de toutes les transactions)',
          );
        }

        if (filter.startDate != null) {
          transactions = transactions
              .where((t) => !t.date.toDate().isBefore(filter.startDate!))
              .toList();
        }

        if (filter.endDate != null) {
          transactions = transactions
              .where((t) => !t.date.toDate().isAfter(filter.endDate!))
              .toList();
        }

        if (filter.type != null) {
          transactions = transactions
              .where((t) => t.type == filter.type)
              .toList();
        }

        if (filter.category != null && filter.category!.isNotEmpty) {
          transactions = transactions
              .where(
                (t) =>
                    t.category.toLowerCase() == filter.category!.toLowerCase(),
              )
              .toList();
        }

        if (filter.minAmount != null) {
          transactions = transactions
              .where((t) => t.amount >= filter.minAmount!)
              .toList();
        }

        if (filter.maxAmount != null) {
          transactions = transactions
              .where((t) => t.amount <= filter.maxAmount!)
              .toList();
        }

        if (filter.searchDescription != null &&
            filter.searchDescription!.isNotEmpty) {
          final search = filter.searchDescription!.toLowerCase();
          transactions = transactions
              .where(
                (t) =>
                    t.title.toLowerCase().contains(search) ||
                    t.description.toLowerCase().contains(search),
              )
              .toList();
        }

        // Trier
        transactions.sort((a, b) {
          int comparison;
          switch (filter.sortBy) {
            case 'amount':
              comparison = a.amount.compareTo(b.amount);
              break;
            case 'category':
              comparison = a.category.compareTo(b.category);
              break;
            case 'title':
              comparison = a.title.compareTo(b.title);
              break;
            case 'date':
            default:
              comparison = a.date.compareTo(b.date);
              break;
          }
          return filter.sortDescending ? -comparison : comparison;
        });

        // Limiter
        if (transactions.length > 200) {
          transactions = transactions.sublist(0, 200);
        }

        AppLogger.info(
          '✅ Transactions filtrées: ${transactions.length} trouvées',
        );
        return transactions.cast<TransactionModel>();
      } catch (e, st) {
        AppLogger.error('❌ Erreur récupération transactions filtrées', e, st);
        return [];
      }
    });

// Stream de transactions avec filtres en temps réel (UNIFIÉ: bancaires + Mobile Money)
@Deprecated('Utilisez filteredTransactionsProvider à la place')
final watchFilteredTransactionsProvider =
    StreamProvider.family<List<TransactionModel>, TransactionFilter>((
      ref,
      filter,
    ) {
      final authState = ref.watch(firebaseAuthProvider);
      final repository = ref.watch(firebaseTransactionRepositoryProvider);
      final unifiedService = ref.watch(unifiedTransactionServiceProvider);

      return authState.maybeWhen(
        data: (user) {
          if (user == null) {
            return Stream.empty();
          }

          // Stream unifié qui combine transactions bancaires et Mobile Money
          return repository
              .watchTransactionsByFilter(
                userId: user.uid,
                accountId: filter.accountId,
                startDate: filter.startDate,
                endDate: filter.endDate,
                category: filter.category,
                type: filter.type,
                minAmount: filter.minAmount,
                maxAmount: filter.maxAmount,
                searchDescription: filter.searchDescription,
                sortBy: filter.sortBy,
                sortDescending: filter.sortDescending,
                limit: 200,
              )
              .asyncMap((bankTransactions) async {
                // Récupérer aussi les transactions Mobile Money
                final mmTransactions = await unifiedService.getAllTransactions(
                  user.uid,
                );

                // Convertir les transactions Mobile Money en TransactionModel
                final convertedMmTransactions = mmTransactions
                    .where((t) => t.accountType == AccountType.mobileMoney)
                    .map((t) => t.toClassicTransaction())
                    .toList();

                // Combiner les deux listes
                final allTransactions = [
                  ...bankTransactions,
                  ...convertedMmTransactions,
                ];

                // Appliquer les filtres manuellement aux transactions Mobile Money
                var filteredTransactions = allTransactions.where((t) {
                  // Filtre par date
                  if (filter.startDate != null &&
                      t.date.toDate().isBefore(filter.startDate!)) {
                    return false;
                  }
                  if (filter.endDate != null &&
                      t.date.toDate().isAfter(filter.endDate!)) {
                    return false;
                  }
                  // Filtre par type
                  if (filter.type != null && t.type != filter.type) {
                    return false;
                  }
                  // Filtre par catégorie
                  if (filter.category != null &&
                      t.category != filter.category) {
                    return false;
                  }
                  // Filtre par montant
                  if (filter.minAmount != null &&
                      t.amount < filter.minAmount!) {
                    return false;
                  }
                  if (filter.maxAmount != null &&
                      t.amount > filter.maxAmount!) {
                    return false;
                  }
                  // Filtre par description
                  if (filter.searchDescription != null &&
                      filter.searchDescription!.isNotEmpty &&
                      !t.description.toLowerCase().contains(
                        filter.searchDescription!.toLowerCase(),
                      ) &&
                      !t.title.toLowerCase().contains(
                        filter.searchDescription!.toLowerCase(),
                      )) {
                    return false;
                  }
                  return true;
                }).toList();

                // Trier
                filteredTransactions.sort((a, b) {
                  int comparison;
                  switch (filter.sortBy) {
                    case 'amount':
                      comparison = a.amount.compareTo(b.amount);
                      break;
                    case 'category':
                      comparison = a.category.compareTo(b.category);
                      break;
                    case 'title':
                      comparison = a.title.compareTo(b.title);
                      break;
                    case 'date':
                    default:
                      comparison = a.date.compareTo(b.date);
                      break;
                  }
                  return filter.sortDescending ? -comparison : comparison;
                });

                // Limiter le nombre de résultats
                if (filteredTransactions.length > 200) {
                  filteredTransactions = filteredTransactions.sublist(0, 200);
                }

                return filteredTransactions;
              });
        },
        orElse: () => Stream.empty(),
      );
    });

// Solde total unifié (bancaire + Mobile Money)
final totalBalanceProvider = FutureProvider.family<double, DateRange>((
  ref,
  dateRange,
) async {
  final authState = ref.watch(firebaseAuthProvider);
  final unifiedService = ref.watch(unifiedTransactionServiceProvider);

  final user = authState.maybeWhen(data: (user) => user, orElse: () => null);

  AppLogger.info('📊 Calcul solde unifié - User: ${user?.uid ?? "null"}');

  if (user == null) {
    AppLogger.info('⚠️ Pas d\'utilisateur connecté');
    return 0;
  }

  try {
    AppLogger.info('🔄 Calcul solde total unifié pour ${user.uid}...');
    // Utiliser le service unifié pour calculer le solde total
    final totalBalance = await unifiedService.calculateTotalBalance(user.uid);
    AppLogger.info('✅ Solde total unifié calculé: $totalBalance FCFA');

    return totalBalance;
  } catch (e, st) {
    AppLogger.error('❌ Erreur calcul solde unifié', e, st);
    return 0;
  }
});

// Dépenses par catégorie
final expensesByCategoryProvider =
    FutureProvider.family<Map<String, double>, DateRange>((
      ref,
      dateRange,
    ) async {
      final authState = ref.watch(firebaseAuthProvider);
      final repository = ref.watch(firebaseTransactionRepositoryProvider);

      final user = authState.maybeWhen(
        data: (user) => user,
        orElse: () => null,
      );

      if (user == null) return {};

      try {
        return await repository.getExpensesByCategory(
          userId: user.uid,
          startDate: dateRange.startDate,
          endDate: dateRange.endDate,
        );
      } catch (e) {
        AppLogger.error('Erreur calcul dépenses par catégorie', e);
        return {};
      }
    });

// StateNotifier pour créer/modifier transactions
class TransactionNotifier extends StateNotifier<AsyncValue<void>> {
  final FirebaseTransactionRepository _repository;
  final String userId;
  final Ref ref;

  TransactionNotifier({
    required this.ref,
    required FirebaseTransactionRepository repository,
    required this.userId,
  }) : _repository = repository,
       super(const AsyncValue.data(null));

  Future<void> createTransaction({
    required String accountId,
    String? toAccountId,
    required String title,
    required String description,
    required double amount,
    required TransactionType type,
    required String category,
    String? source,
    required DateTime date,
  }) async {
    state = const AsyncValue.loading();
    try {
      await _repository.createTransaction(
        userId: userId,
        accountId: accountId,
        toAccountId: toAccountId,
        title: title,
        description: description,
        amount: amount,
        type: type,
        category: category,
        source: source,
        date: date,
      );
      // Rafraîchir toutes les transactions
      ref.read(transactionRefreshProvider.notifier).refresh();
      // Rafraîchir aussi les budgets pour assurer la synchronisation
      ref.read(budgetRefreshProvider.notifier).refresh();
      state = const AsyncValue.data(null);
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }

  Future<void> updateTransaction({
    required String transactionId,
    required String accountId,
    String? toAccountId,
    required String title,
    required String description,
    required double amount,
    required TransactionType type,
    required String category,
    String? source,
    required DateTime date,
  }) async {
    state = const AsyncValue.loading();
    try {
      await _repository.updateTransaction(
        userId: userId,
        transactionId: transactionId,
        accountId: accountId,
        toAccountId: toAccountId,
        title: title,
        description: description,
        amount: amount,
        type: type,
        category: category,
        source: source,
        date: date,
      );
      // Rafraîchir toutes les transactions
      ref.read(transactionRefreshProvider.notifier).refresh();
      // Rafraîchir aussi les budgets pour assurer la synchronisation
      ref.read(budgetRefreshProvider.notifier).refresh();
      state = const AsyncValue.data(null);
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }

  Future<void> deleteTransaction(String transactionId) async {
    state = const AsyncValue.loading();
    try {
      await _repository.deleteTransaction(
        userId: userId,
        transactionId: transactionId,
      );
      // Rafraîchir toutes les transactions
      ref.read(transactionRefreshProvider.notifier).refresh();
      // Rafraîchir aussi les budgets pour assurer la synchronisation
      ref.read(budgetRefreshProvider.notifier).refresh();
      state = const AsyncValue.data(null);
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }
}

// Transaction Notifier Provider
final transactionNotifierProvider =
    StateNotifierProvider.family<TransactionNotifier, AsyncValue<void>, String>(
      (ref, userId) {
        final repository = ref.watch(firebaseTransactionRepositoryProvider);
        return TransactionNotifier(
          ref: ref,
          repository: repository,
          userId: userId,
        );
      },
    );
