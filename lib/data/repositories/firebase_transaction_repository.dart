import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:dio/dio.dart';
import '../models/transaction_model.dart';
import '../services/firebase_service.dart';
import '../services/api_client.dart';
import '../../core/utils/app_logger.dart';

String transactionBackendErrorMessageFromResponse(Object? responseData) {
  if (responseData is Map) {
    final backendError = responseData['error'];
    final backendMessage = backendError is Map ? backendError['message'] : null;
    if (backendMessage is String && backendMessage.trim().isNotEmpty) {
      return backendMessage.trim();
    }

    final directMessage = responseData['message'];
    if (directMessage is String && directMessage.trim().isNotEmpty) {
      return directMessage.trim();
    }

    final data = responseData['data'];
    final dataMessage = data is Map ? data['message'] : null;
    if (dataMessage is String && dataMessage.trim().isNotEmpty) {
      return dataMessage.trim();
    }
  }

  return 'Erreur transaction backend';
}

class FirebaseTransactionRepository {
  final FirebaseService _firebaseService = FirebaseService();
  final ApiClient _apiClient = ApiClient();

  Future<Options> _authorizedOptions() => _apiClient.authenticatedOptions();

  Map<String, dynamic> _responseData(Response<dynamic> response) {
    final body = response.data;
    if (body is Map && body['success'] == true && body['data'] is Map) {
      return Map<String, dynamic>.from(body['data'] as Map);
    }
    throw StateError('Réponse transaction backend invalide.');
  }

  Future<TransactionModel> _createViaBackend({
    required TransactionModel transaction,
    required String idempotencyKey,
  }) async {
    if (transaction.accountType != TransactionAccountType.bank) {
      throw StateError(
        'Une transaction Mobile Money doit utiliser '
        'MobileMoneyTransactionRepository.',
      );
    }
    try {
      final response = await _apiClient.post(
        '/transactions',
        data: {
          'id': transaction.id,
          'accountType': transaction.accountType.wireValue,
          'accountId': transaction.accountId,
          'toAccountId': transaction.toAccountId,
          'title': transaction.title,
          'description': transaction.description,
          'amount': transaction.amount,
          'type': transaction.type.name,
          'category': transaction.category,
          'source': transaction.source,
          'date': transaction.date.toDate().toIso8601String(),
          'idempotencyKey': idempotencyKey,
        },
        options: await _authorizedOptions(),
      );
      return TransactionModel.fromJson(_responseData(response));
    } on DioException catch (error) {
      throw StateError(
        transactionBackendErrorMessageFromResponse(error.response?.data),
      );
    }
  }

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
    TransactionAccountType accountType = TransactionAccountType.bank,
    String? idempotencyKey,
  }) async {
    if (accountType != TransactionAccountType.bank) {
      throw StateError(
        'Une transaction Mobile Money doit utiliser '
        'MobileMoneyTransactionRepository.',
      );
    }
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
          .doc();
      final transaction = TransactionModel(
        id: document.id,
        userId: userId,
        accountId: accountId,
        toAccountId: toAccountId,
        accountType: accountType,
        title: title,
        description: description,
        amount: amount,
        type: type,
        category: category,
        source: source,
        date: Timestamp.fromDate(date),
        createdAt: Timestamp.now(),
      );

      final created = await _createViaBackend(
        transaction: transaction,
        idempotencyKey:
            idempotencyKey ?? 'transaction-create-${transaction.id}',
      );
      AppLogger.info('✅ Transaction créée via backend: ${created.id}');
      return created;
    } catch (e) {
      AppLogger.error('❌ Erreur création transaction', e);
      rethrow;
    }
  }

  /// Reprendre une transaction hors ligne et la créer dans Firestore
  Future<TransactionModel> createOfflineTransaction({
    required TransactionModel transaction,
    String? idempotencyKey,
  }) async {
    if ((transaction.accountId ?? '').trim().isEmpty) {
      throw Exception('accountId est requis');
    }
    if (transaction.type == TransactionType.transfer &&
        (transaction.toAccountId == null ||
            transaction.toAccountId!.trim().isEmpty)) {
      throw Exception('toAccountId est requis pour un transfert');
    }

    return _createViaBackend(
      transaction: transaction,
      idempotencyKey: idempotencyKey ?? 'transaction-create-${transaction.id}',
    );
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
        accountType: TransactionAccountType.bank,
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
    TransactionAccountType accountType = TransactionAccountType.bank,
    String? idempotencyKey,
  }) async {
    if (accountType != TransactionAccountType.bank) {
      throw StateError(
        'Une transaction Mobile Money doit utiliser '
        'MobileMoneyTransactionRepository.',
      );
    }
    try {
      if (accountId.trim().isEmpty) {
        throw Exception('accountId est requis');
      }
      if (type == TransactionType.transfer &&
          (toAccountId == null || toAccountId.trim().isEmpty)) {
        throw Exception('toAccountId est requis pour un transfert');
      }

      final updated = TransactionModel(
        id: transactionId,
        userId: userId,
        accountId: accountId,
        toAccountId: toAccountId,
        accountType: accountType,
        title: title,
        description: description,
        amount: amount,
        type: type,
        category: category,
        source: source,
        date: Timestamp.fromDate(date),
        createdAt: Timestamp.now(),
      );
      final response = await _apiClient.put(
        '/transactions/$transactionId',
        data: {
          'accountType': updated.accountType.wireValue,
          'accountId': updated.accountId,
          'toAccountId': updated.toAccountId,
          'title': updated.title,
          'description': updated.description,
          'amount': updated.amount,
          'type': updated.type.name,
          'category': updated.category,
          'source': updated.source,
          'date': date.toIso8601String(),
          'idempotencyKey':
              idempotencyKey ??
              'transaction-update-$transactionId-${date.microsecondsSinceEpoch}',
        },
        options: await _authorizedOptions(),
      );
      return TransactionModel.fromJson(_responseData(response));
    } catch (e) {
      AppLogger.error('❌ Erreur mise à jour transaction', e);
      rethrow;
    }
  }

  // Supprimer une transaction
  Future<void> deleteTransaction({
    required String userId,
    required String transactionId,
    TransactionAccountType accountType = TransactionAccountType.bank,
    String? idempotencyKey,
  }) async {
    if (accountType != TransactionAccountType.bank) {
      throw StateError(
        'Une transaction Mobile Money doit utiliser '
        'MobileMoneyTransactionRepository.',
      );
    }
    try {
      await _apiClient.delete(
        '/transactions/$transactionId',
        data: {
          'accountType': accountType.wireValue,
          'idempotencyKey':
              idempotencyKey ?? 'transaction-delete-$transactionId',
        },
        options: await _authorizedOptions(),
      );
      AppLogger.info('✅ Transaction supprimée via backend: $transactionId');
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
        (sum, account) =>
            sum + ((account.data()['currentBalance'] as num?)?.toDouble() ?? 0),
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
          accountType: TransactionAccountType.bank,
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

  Future<List<TransactionModel>> _getAllTransactionsForBalance({
    required String userId,
    DateTime? startDate,
    DateTime? endDate,
  }) async {
    Query<Map<String, dynamic>> query = _firebaseService.firestore
        .collection('transactions')
        .where('userId', isEqualTo: userId);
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
