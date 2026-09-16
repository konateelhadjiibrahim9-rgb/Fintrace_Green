import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/transaction_model.dart';
import '../services/firebase_service.dart';
import '../services/account_balance_ledger.dart';
import '../../core/utils/app_logger.dart';

class FirebaseTransactionRepository {
  // This field is intentionally only used to distinguish a create attempt
  // from a legitimate transaction update in Firestore rules. Its presence
  // never grants access; update rules explicitly reject it.
  static const _creationMarkerField = '_fintraceCreateAttempt';

  final FirebaseService _firebaseService = FirebaseService();

  // Créer une transaction
  Future<TransactionModel> createTransaction({
    required String userId,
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
    try {
      if (accountId.trim().isEmpty) {
        throw Exception('accountId est requis');
      }
      if (type == TransactionType.transfer &&
          (toAccountId == null || toAccountId.trim().isEmpty)) {
        throw Exception('toAccountId est requis pour un transfert');
      }

      final document = _firebaseService.firestore.collection('transactions').doc();
      final transaction = TransactionModel(
        id: document.id,
        userId: userId,
        accountId: accountId,
        toAccountId: toAccountId,
        title: title,
        description: description,
        amount: amount,
        type: type,
        category: category,
        source: source,
        date: Timestamp.fromDate(date),
        createdAt: Timestamp.now(),
      );

      await _writeNewTransaction(document, transaction);

      AppLogger.info('✅ Transaction créée: ${transaction.id}');
      return transaction;
    } catch (e) {
      AppLogger.error('❌ Erreur création transaction', e);
      rethrow;
    }
  }

  /// Reprendre une transaction hors ligne et la créer dans Firestore
  Future<TransactionModel> createOfflineTransaction({
    required TransactionModel transaction,
  }) async {
    if ((transaction.accountId ?? '').trim().isEmpty) {
      throw Exception('accountId est requis');
    }
    if (transaction.type == TransactionType.transfer &&
        (transaction.toAccountId == null ||
            transaction.toAccountId!.trim().isEmpty)) {
      throw Exception('toAccountId est requis pour un transfert');
    }

    final document = _firebaseService.firestore
        .collection('transactions')
        .doc(transaction.id);
    // The local ID is stable. Retrying the same queue item cannot debit the
    // account twice because both the existence check and balance update share
    // one Firestore transaction.
    await _writeNewTransaction(document, transaction, isOfflineSync: true);

    return TransactionModel.fromFirestore(await document.get());
  }

  // Obtenir les transactions de l'utilisateur
  Future<List<TransactionModel>> getTransactions({
    required String userId,
    String? accountId,
    DateTime? startDate,
    DateTime? endDate,
    String? category,
    int limit = 50,
  }) async {
    try {
      Query query = _firebaseService.firestore
          .collection('transactions')
          .where('userId', isEqualTo: userId)
          .orderBy('date', descending: true);

      // Ajouter les filtres
      if (startDate != null) {
        query = query.where(
          'date',
          isGreaterThanOrEqualTo: Timestamp.fromDate(startDate),
        );
      }
      if (endDate != null) {
        query = query.where(
          'date',
          isLessThanOrEqualTo: Timestamp.fromDate(endDate),
        );
      }

      if (accountId != null && accountId.trim().isNotEmpty) {
        query = query.where('accountId', isEqualTo: accountId);
      }
      if (category != null) {
        query = query.where('category', isEqualTo: category);
      }
      query = query.limit(limit);

      final snapshot = await query.get();
      final transactions = <TransactionModel>[];

      for (var doc in snapshot.docs) {
        final data = doc.data() as Map<String, dynamic>;
        final timestampDate = data['date'] is Timestamp
            ? data['date'] as Timestamp
            : Timestamp.fromDate(DateTime.parse(data['date'] as String));
        final timestampCreatedAt = data['createdAt'] is Timestamp
            ? data['createdAt'] as Timestamp
            : Timestamp.fromDate(DateTime.parse(data['createdAt'] as String));

        transactions.add(
          TransactionModel(
            id: doc.id,
            userId: userId,
            accountId: (data['accountId'] as String?) ?? '',
            toAccountId: data['toAccountId'] as String?,
            title: data['title'] as String,
            description: data['description'] as String,
            amount: (data['amount'] as num).toDouble(),
            type: TransactionType.values.byName(data['type'] as String),
            category: data['category'] as String,
            source: data['source'] as String?,
            date: timestampDate,
            createdAt: timestampCreatedAt,
          ),
        );
      }

      AppLogger.info('✅ ${transactions.length} transactions récupérées');
      return transactions;
    } catch (e) {
      AppLogger.error('❌ Erreur récupération transactions', e);
      rethrow;
    }
  }

  // Obtenir une transaction par ID
  Future<TransactionModel> getTransaction({
    required String userId,
    required String transactionId,
  }) async {
    try {
      final doc = await _firebaseService.firestore
          .collection('transactions')
          .doc(transactionId)
          .get();

      if (!doc.exists || doc.data()?['userId'] != userId) {
        throw Exception('Transaction non trouvée');
      }

      final data = doc.data() as Map<String, dynamic>;

      final timestampDate = data['date'] is Timestamp
          ? data['date'] as Timestamp
          : Timestamp.fromDate(DateTime.parse(data['date'] as String));
      final timestampCreatedAt = data['createdAt'] is Timestamp
          ? data['createdAt'] as Timestamp
          : Timestamp.fromDate(DateTime.parse(data['createdAt'] as String));

      return TransactionModel(
        id: doc.id,
        userId: userId,
        accountId: (data['accountId'] as String?) ?? '',
        toAccountId: data['toAccountId'] as String?,
        title: data['title'] as String,
        description: data['description'] as String,
        amount: (data['amount'] as num).toDouble(),
        type: TransactionType.values.byName(data['type'] as String),
        category: data['category'] as String,
        source: data['source'] as String?,
        date: timestampDate,
        createdAt: timestampCreatedAt,
      );
    } catch (e) {
      AppLogger.error('❌ Erreur récupération transaction', e);
      rethrow;
    }
  }

  // Mettre à jour une transaction
  Future<TransactionModel> updateTransaction({
    required String userId,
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
    try {
      if (accountId.trim().isEmpty) {
        throw Exception('accountId est requis');
      }
      if (type == TransactionType.transfer &&
          (toAccountId == null || toAccountId.trim().isEmpty)) {
        throw Exception('toAccountId est requis pour un transfert');
      }

      final document = _firebaseService.firestore
          .collection('transactions')
          .doc(transactionId);
      final updated = TransactionModel(
        id: transactionId,
        userId: userId,
        accountId: accountId,
        toAccountId: toAccountId,
        title: title,
        description: description,
        amount: amount,
        type: type,
        category: category,
        source: source,
        date: Timestamp.fromDate(date),
        createdAt: Timestamp.now(),
      );
      await _firebaseService.firestore.runTransaction((firestoreTransaction) async {
        final existing = await firestoreTransaction.get(document);
        if (!existing.exists || existing.data()?['userId'] != userId) {
          throw Exception('Transaction non trouvée');
        }
        final previous = TransactionModel.fromFirestore(existing);
        final deltas = AccountBalanceLedger.combine(
          AccountBalanceLedger.reversedDeltasFor(previous),
          AccountBalanceLedger.deltasFor(updated),
        );
        await _applyAccountDeltas(firestoreTransaction, userId, deltas);
        firestoreTransaction.update(document, {
          ...updated.toFirestore(),
          'createdAt': previous.createdAt,
          // A legitimate edit must remove the create-only marker so the
          // update rule can distinguish it from an idempotent replay.
          _creationMarkerField: FieldValue.delete(),
          'updatedAt': FieldValue.serverTimestamp(),
        });
      });

      // Récupérer la transaction mise à jour
      return await getTransaction(userId: userId, transactionId: transactionId);
    } catch (e) {
      AppLogger.error('❌ Erreur mise à jour transaction', e);
      rethrow;
    }
  }

  // Supprimer une transaction
  Future<void> deleteTransaction({
    required String userId,
    required String transactionId,
  }) async {
    try {
      final document = _firebaseService.firestore
          .collection('transactions')
          .doc(transactionId);
      await _firebaseService.firestore.runTransaction((firestoreTransaction) async {
        final existing = await firestoreTransaction.get(document);
        if (!existing.exists || existing.data()?['userId'] != userId) {
          throw Exception('Transaction non trouvée');
        }
        await _applyAccountDeltas(
          firestoreTransaction,
          userId,
          AccountBalanceLedger.reversedDeltasFor(
            TransactionModel.fromFirestore(existing),
          ),
        );
        firestoreTransaction.delete(document);
      });

      AppLogger.info('✅ Transaction supprimée: $transactionId');
    } catch (e) {
      AppLogger.error('❌ Erreur suppression transaction', e);
      rethrow;
    }
  }

  // Calculer le solde total (basé uniquement sur les transactions)
  Future<double> calculateBalance({
    required String userId,
    DateTime? startDate,
    DateTime? endDate,
  }) async {
    try {
      if (startDate != null || endDate != null) {
        return await _calculateTransactionNetFlow(
          userId: userId,
          startDate: startDate,
          endDate: endDate,
        );
      }
      final accounts = await _firebaseService.firestore
          .collection('users')
          .doc(userId)
          .collection('accounts')
          .get();
      final transactionsBalance = accounts.docs.fold<double>(
        0,
        (sum, account) => sum + ((account.data()['currentBalance'] as num?)?.toDouble() ?? 0),
      );

      AppLogger.info(
        '💰 Solde total calculé: $transactionsBalance FCFA '
        '(somme des soldes courants de ${accounts.docs.length} comptes)',
      );

      return transactionsBalance;
    } catch (e) {
      AppLogger.error('❌ Erreur calcul solde', e);
      rethrow;
    }
  }

  // Obtenir les dépenses par catégorie
  Future<Map<String, double>> getExpensesByCategory({
    required String userId,
    DateTime? startDate,
    DateTime? endDate,
  }) async {
    try {
      final transactions = await _getAllTransactionsForBalance(
        userId: userId,
        startDate: startDate,
        endDate: endDate,
      );

      final Map<String, double> expenses = {};
      for (var transaction in transactions) {
        if (transaction.type == TransactionType.expense) {
          expenses[transaction.category] =
              (expenses[transaction.category] ?? 0) + transaction.amount;
        }
      }

      return expenses;
    } catch (e) {
      AppLogger.error('❌ Erreur calcul dépenses par catégorie', e);
      rethrow;
    }
  }

  // Stream de transactions en temps réel
  Stream<List<TransactionModel>> watchTransactions({
    required String userId,
    String? accountId,
    int limit = 50,
  }) {
    Query query = _firebaseService.firestore
        .collection('transactions')
        .where('userId', isEqualTo: userId)
        .orderBy('date', descending: true);

    if (accountId != null && accountId.trim().isNotEmpty) {
      query = query.where('accountId', isEqualTo: accountId);
    }

    AppLogger.info(
      '🏦 Bank Repository: Configuration stream pour userId=$userId, accountId=$accountId',
    );

    return query.limit(limit).snapshots().map((snapshot) {
      AppLogger.info(
        '🏦 Bank Repository: Stream reçu ${snapshot.docs.length} documents',
      );
      return snapshot.docs.map((doc) {
        final data = doc.data() as Map<String, dynamic>;
        final timestampDate = data['date'] is Timestamp
            ? data['date'] as Timestamp
            : Timestamp.fromDate(DateTime.parse(data['date'] as String));
        final timestampCreatedAt = data['createdAt'] is Timestamp
            ? data['createdAt'] as Timestamp
            : Timestamp.fromDate(DateTime.parse(data['createdAt'] as String));

        return TransactionModel(
          id: doc.id,
          userId: userId,
          accountId: (data['accountId'] as String?) ?? '',
          toAccountId: data['toAccountId'] as String?,
          title: data['title'] as String,
          description: data['description'] as String,
          amount: (data['amount'] as num).toDouble(),
          type: TransactionType.values.byName(data['type'] as String),
          category: data['category'] as String,
          source: data['source'] as String?,
          date: timestampDate,
          createdAt: timestampCreatedAt,
        );
      }).toList();
    });
  }

  // Calculer le solde d'un compte (basé uniquement sur les transactions)
  Future<double> calculateAccountBalance({
    required String userId,
    required String accountId,
    DateTime? startDate,
    DateTime? endDate,
  }) async {
    try {
      if (accountId.trim().isEmpty) return 0;

      if (startDate == null && endDate == null) {
        final account = await _firebaseService.firestore
            .collection('users')
            .doc(userId)
            .collection('accounts')
            .doc(accountId)
            .get();
        if (!account.exists) throw Exception('Compte non trouvé');
        return (account.data()?['currentBalance'] as num?)?.toDouble() ?? 0;
      }

      final all = await _getAllTransactionsForBalance(
        userId: userId,
        startDate: startDate,
        endDate: endDate,
      );

      double transactionsBalance = 0;
      for (final t in all) {
        if (t.type == TransactionType.income && t.accountId == accountId) {
          transactionsBalance += t.amount;
          continue;
        }
        if (t.type == TransactionType.expense && t.accountId == accountId) {
          transactionsBalance -= t.amount;
          continue;
        }
        if (t.type == TransactionType.transfer) {
          if (t.accountId == accountId) {
            transactionsBalance -= t.amount;
          }
          if (t.toAccountId == accountId) {
            transactionsBalance += t.amount;
          }
        }
      }

      AppLogger.info(
        '💰 Solde compte $accountId: $transactionsBalance FCFA '
        '(basé sur ${all.length} transactions)',
      );

      return transactionsBalance;
    } catch (e) {
      AppLogger.error('❌ Erreur calcul solde compte', e);
      rethrow;
    }
  }

  /// Complete canonical ledger for calculations, budgets and reports.
  /// UI lists should use [getTransactions] or [watchTransactions] with a
  /// deliberate page limit instead of silently truncating financial totals.
  Future<List<TransactionModel>> getAllTransactions({
    required String userId,
    DateTime? startDate,
    DateTime? endDate,
  }) {
    return _getAllTransactionsForBalance(
      userId: userId,
      startDate: startDate,
      endDate: endDate,
    );
  }

  Future<void> _writeNewTransaction(
    DocumentReference<Map<String, dynamic>> document,
    TransactionModel transaction, {
    bool isOfflineSync = false,
  }) async {
    AccountBalanceLedger.deltasFor(transaction);
    final data = {
      ...transaction.toFirestore(),
      // Firestore's Flutter transaction API has no create-only operation.
      // The rules reject this marker on updates, so a replay cannot overwrite
      // the ledger document or apply its balance delta a second time.
      _creationMarkerField: true,
      if (isOfflineSync)
        'sync': {
          'status': 'synced',
          'lastSyncAt': FieldValue.serverTimestamp(),
        },
    };

    try {
      await _firebaseService.firestore.runTransaction((firestoreTransaction) async {
        // All reads happen before writes. The account reads and balance update
        // remain in the same transaction as the ledger write.
        await _applyAccountDeltas(
          firestoreTransaction,
          transaction.userId,
          AccountBalanceLedger.deltasFor(transaction),
        );
        firestoreTransaction.set(document, data);
      });
    } on FirebaseException catch (error) {
      if (error.code != 'permission-denied') {
        rethrow;
      }

      // A replay of an existing document is rejected by the update rule
      // because [data] contains the create-only marker. Reading after the
      // failed atomic write is allowed only for the document owner. A missing
      // document or another user's document never becomes readable here.
      try {
        final existing = await document.get();
        if (existing.exists &&
            existing.data()?['userId'] == transaction.userId) {
          return;
        }
      } on FirebaseException {
        // Preserve the original permission error, including cross-user
        // conflicts and failures unrelated to an existing transaction.
      }
      throw error;
    }
  }

  Future<void> _applyAccountDeltas(
    Transaction firestoreTransaction,
    String userId,
    Map<String, double> deltas,
  ) async {
    final references = {
      for (final accountId in deltas.keys)
        accountId: _firebaseService.firestore
            .collection('users')
            .doc(userId)
            .collection('accounts')
            .doc(accountId),
    };
    final snapshots = await Future.wait(
      references.values.map(firestoreTransaction.get),
    );
    final balances = <String, double>{};
    for (var index = 0; index < snapshots.length; index++) {
      final accountId = references.keys.elementAt(index);
      final snapshot = snapshots[index];
      if (!snapshot.exists || snapshot.data()?['userId'] != userId) {
        throw Exception('Compte introuvable ou non autorisé: $accountId');
      }
      balances[accountId] =
          (snapshot.data()?['currentBalance'] as num?)?.toDouble() ?? 0;
    }
    final updatedBalances = AccountBalanceLedger.apply(balances, deltas);
    updatedBalances.forEach((accountId, balance) {
      firestoreTransaction.update(references[accountId]!, {
        'currentBalance': balance,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    });
  }

  Future<List<TransactionModel>> _getAllTransactionsForBalance({
    required String userId,
    DateTime? startDate,
    DateTime? endDate,
  }) async {
    Query<Map<String, dynamic>> query = _firebaseService.firestore
        .collection('transactions')
        .where('userId', isEqualTo: userId);
    if (startDate != null) {
      query = query.where('date', isGreaterThanOrEqualTo: Timestamp.fromDate(startDate));
    }
    if (endDate != null) {
      query = query.where('date', isLessThanOrEqualTo: Timestamp.fromDate(endDate));
    }
    final snapshot = await query.get();
    return snapshot.docs.map(TransactionModel.fromFirestore).toList();
  }

  Future<double> _calculateTransactionNetFlow({
    required String userId,
    DateTime? startDate,
    DateTime? endDate,
  }) async {
    final transactions = await _getAllTransactionsForBalance(
      userId: userId,
      startDate: startDate,
      endDate: endDate,
    );
    return transactions.fold<double>(0, (sum, transaction) {
      return switch (transaction.type) {
        TransactionType.income => sum + transaction.amount,
        TransactionType.expense => sum - transaction.amount,
        TransactionType.transfer => sum,
      };
    });
  }

  // Obtenir les transactions avec filtres avancés
  Future<List<TransactionModel>> getTransactionsByFilter({
    required String userId,
    String? accountId,
    DateTime? startDate,
    DateTime? endDate,
    String? category,
    TransactionType? type,
    double? minAmount,
    double? maxAmount,
    String? searchDescription,
    String? sortBy = 'date',
    bool sortDescending = true,
    int limit = 200,
  }) async {
    try {
      // Récupérer toutes les transactions
      Query query = _firebaseService.firestore
          .collection('transactions')
          .where('userId', isEqualTo: userId);

      // Ajouter les filtres de date (Firestore permet la pagination)
      if (startDate != null) {
        query = query.where(
          'date',
          isGreaterThanOrEqualTo: Timestamp.fromDate(startDate),
        );
      }
      if (endDate != null) {
        query = query.where(
          'date',
          isLessThanOrEqualTo: Timestamp.fromDate(endDate),
        );
      }

      final snapshot = await query.limit(limit).get();
      var transactions = <TransactionModel>[];

      // Construire les objets TransactionModel
      for (var doc in snapshot.docs) {
        final data = doc.data() as Map<String, dynamic>;
        final timestampDate = data['date'] is Timestamp
            ? data['date'] as Timestamp
            : Timestamp.fromDate(DateTime.parse(data['date'] as String));
        final timestampCreatedAt = data['createdAt'] is Timestamp
            ? data['createdAt'] as Timestamp
            : Timestamp.fromDate(DateTime.parse(data['createdAt'] as String));

        transactions.add(
          TransactionModel(
            id: doc.id,
            userId: userId,
            accountId: (data['accountId'] as String?) ?? '',
            toAccountId: data['toAccountId'] as String?,
            title: data['title'] as String,
            description: data['description'] as String,
            amount: (data['amount'] as num).toDouble(),
            type: TransactionType.values.byName(data['type'] as String),
            category: data['category'] as String,
            source: data['source'] as String?,
            date: timestampDate,
            createdAt: timestampCreatedAt,
          ),
        );
      }

      // Appliquer les filtres client-side
      transactions = transactions.where((t) {
        // Filtre par catégorie
        if (category != null && t.category != category) {
          return false;
        }

        // Filtre par type
        if (type != null && t.type != type) {
          return false;
        }

        // Filtre par montant minimum
        if (minAmount != null && t.amount < minAmount) {
          return false;
        }

        // Filtre par montant maximum
        if (maxAmount != null && t.amount > maxAmount) {
          return false;
        }

        // Recherche par description
        if (searchDescription != null &&
            !t.description.toLowerCase().contains(
              searchDescription.toLowerCase(),
            )) {
          return false;
        }

        return true;
      }).toList();

      // Appliquer le tri
      if (sortBy == 'amount') {
        transactions.sort(
          (a, b) => sortDescending
              ? b.amount.compareTo(a.amount)
              : a.amount.compareTo(b.amount),
        );
      } else if (sortBy == 'category') {
        transactions.sort(
          (a, b) => sortDescending
              ? b.category.compareTo(a.category)
              : a.category.compareTo(b.category),
        );
      } else {
        // Tri par défaut: date
        transactions.sort(
          (a, b) => sortDescending
              ? b.date.compareTo(a.date)
              : a.date.compareTo(b.date),
        );
      }

      AppLogger.info(
        '✅ ${transactions.length} transactions récupérées avec filtres',
      );
      return transactions;
    } catch (e) {
      AppLogger.error('❌ Erreur récupération transactions filtrées', e);
      rethrow;
    }
  }

  // Stream de transactions avec filtres en temps réel
  Stream<List<TransactionModel>> watchTransactionsByFilter({
    required String userId,
    String? accountId,
    DateTime? startDate,
    DateTime? endDate,
    String? category,
    TransactionType? type,
    double? minAmount,
    double? maxAmount,
    String? searchDescription,
    String? sortBy = 'date',
    bool sortDescending = true,
    int limit = 200,
  }) {
    Query<Map<String, dynamic>> query = _firebaseService.firestore
        .collection('transactions')
        .where('userId', isEqualTo: userId);

    if (accountId != null && accountId.trim().isNotEmpty) {
      query = query.where('accountId', isEqualTo: accountId);
    }

    return query.limit(limit).snapshots().map((snapshot) {
      var transactions = <TransactionModel>[];

      // Construire les objets
      for (var doc in snapshot.docs) {
        final data = doc.data();
        final timestampDate = data['date'] is Timestamp
            ? data['date'] as Timestamp
            : Timestamp.fromDate(DateTime.parse(data['date'] as String));
        final timestampCreatedAt = data['createdAt'] is Timestamp
            ? data['createdAt'] as Timestamp
            : Timestamp.fromDate(DateTime.parse(data['createdAt'] as String));

        transactions.add(
          TransactionModel(
            id: doc.id,
            userId: userId,
            accountId: (data['accountId'] as String?) ?? '',
            toAccountId: data['toAccountId'] as String?,
            title: data['title'] as String,
            description: data['description'] as String,
            amount: (data['amount'] as num).toDouble(),
            type: TransactionType.values.byName(data['type'] as String),
            category: data['category'] as String,
            source: data['source'] as String?,
            date: timestampDate,
            createdAt: timestampCreatedAt,
          ),
        );
      }

      // Appliquer les filtres
      transactions = transactions.where((t) {
        if (startDate != null && t.date.toDate().isBefore(startDate)) {
          return false;
        }
        if (endDate != null &&
            t.date.toDate().isAfter(endDate.add(Duration(days: 1)))) {
          return false;
        }
        if (category != null && t.category != category) {
          return false;
        }
        if (type != null && t.type != type) {
          return false;
        }
        if (minAmount != null && t.amount < minAmount) {
          return false;
        }
        if (maxAmount != null && t.amount > maxAmount) {
          return false;
        }
        if (searchDescription != null &&
            !t.description.toLowerCase().contains(
              searchDescription.toLowerCase(),
            )) {
          return false;
        }
        return true;
      }).toList();

      // Appliquer le tri
      if (sortBy == 'amount') {
        transactions.sort(
          (a, b) => sortDescending
              ? b.amount.compareTo(a.amount)
              : a.amount.compareTo(b.amount),
        );
      } else if (sortBy == 'category') {
        transactions.sort(
          (a, b) => sortDescending
              ? b.category.compareTo(a.category)
              : a.category.compareTo(b.category),
        );
      } else {
        transactions.sort(
          (a, b) => sortDescending
              ? b.date.compareTo(a.date)
              : a.date.compareTo(b.date),
        );
      }

      return transactions;
    });
  }
}
