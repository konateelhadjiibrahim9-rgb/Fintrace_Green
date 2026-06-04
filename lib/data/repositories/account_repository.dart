import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fin_trace/core/utils/app_logger.dart';
import 'package:fin_trace/data/models/account_model.dart';
import 'package:fin_trace/data/models/transaction_model.dart';
import 'package:fin_trace/data/repositories/firebase_transaction_repository.dart';

class AccountRepository {
  final FirebaseFirestore _firestore;

  AccountRepository({FirebaseFirestore? firestore})
    : _firestore = firestore ?? FirebaseFirestore.instance;

  // Create account
  Future<AccountModel> createAccount(AccountModel account) async {
    try {
      final docRef = _firestore
          .collection('users')
          .doc(account.userId)
          .collection('accounts')
          .doc(account.id);
      await docRef.set(account.toJson());
      AppLogger.info('Account created: ${account.id}');

      // Créer automatiquement une transaction initiale si le solde est > 0
      if (account.initialBalance > 0) {
        await _createInitialBalanceTransaction(account);
      }

      return account;
    } catch (e) {
      AppLogger.error('Error creating account', e, StackTrace.current);
      rethrow;
    }
  }

  // Créer une transaction initiale pour le solde du compte
  Future<void> _createInitialBalanceTransaction(AccountModel account) async {
    try {
      final transactionRepo = FirebaseTransactionRepository();

      // Convertir DateTime en Timestamp
      final timestampDate = Timestamp.fromDate(account.createdAt);
      final timestampCreatedAt = Timestamp.fromDate(account.createdAt);

      final initialTransaction = TransactionModel(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        userId: account.userId,
        accountId: account.id,
        title: 'Solde initial - ${account.name}',
        description: 'Solde initial du compte ${account.name}',
        amount: account.initialBalance,
        type: TransactionType.income,
        category: 'Solde initial',
        source: 'Initialisation',
        date: timestampDate,
        createdAt: timestampCreatedAt,
      );

      await transactionRepo.createTransaction(
        userId: account.userId,
        accountId: account.id,
        title: initialTransaction.title,
        description: initialTransaction.description,
        amount: initialTransaction.amount,
        type: initialTransaction.type,
        category: initialTransaction.category,
        date: account.createdAt, // Le repository convertira en Timestamp
      );

      AppLogger.info(
        '✅ Transaction initiale créée: ${initialTransaction.amount} FCFA pour le compte ${account.id}',
      );
    } catch (e) {
      AppLogger.error(
        '❌ Erreur création transaction initiale',
        e,
        StackTrace.current,
      );
      // Ne pas bloquer la création du compte si la transaction échoue
    }
  }

  // Get all accounts for user
  Future<List<AccountModel>> getAccountsByUserId(String userId) async {
    try {
      final querySnapshot = await _firestore
          .collection('users')
          .doc(userId)
          .collection('accounts')
          .orderBy('createdAt', descending: true)
          .get();

      final accounts = querySnapshot.docs
          .map((doc) => AccountModel.fromJson({...doc.data(), 'id': doc.id}))
          .toList();

      // Sort by isDefault first (default accounts first), then by createdAt
      accounts.sort((a, b) {
        if (a.isDefault != b.isDefault) {
          return a.isDefault ? -1 : 1;
        }
        return b.createdAt.compareTo(a.createdAt);
      });

      return accounts;
    } catch (e) {
      AppLogger.error('Error fetching accounts', e, StackTrace.current);
      rethrow;
    }
  }

  // Get single account
  Future<AccountModel?> getAccountById(String userId, String accountId) async {
    try {
      final doc = await _firestore
          .collection('users')
          .doc(userId)
          .collection('accounts')
          .doc(accountId)
          .get();
      if (doc.exists) {
        return AccountModel.fromJson({...doc.data()!, 'id': doc.id});
      }
      return null;
    } catch (e) {
      AppLogger.error('Error fetching account', e, StackTrace.current);
      rethrow;
    }
  }

  // Update account
  Future<AccountModel> updateAccount(AccountModel account) async {
    try {
      final updated = account.copyWith(updatedAt: DateTime.now());
      await _firestore
          .collection('users')
          .doc(account.userId)
          .collection('accounts')
          .doc(account.id)
          .update(updated.toJson());
      AppLogger.info('Account updated: ${account.id}');
      return updated;
    } catch (e) {
      AppLogger.error('Error updating account', e, StackTrace.current);
      rethrow;
    }
  }

  // Delete account
  Future<void> deleteAccount(String userId, String accountId) async {
    try {
      await _firestore
          .collection('users')
          .doc(userId)
          .collection('accounts')
          .doc(accountId)
          .delete();
      AppLogger.info('Account deleted: $accountId');
    } catch (e) {
      AppLogger.error('Error deleting account', e, StackTrace.current);
      rethrow;
    }
  }

  // Stream accounts for user
  Stream<List<AccountModel>> streamAccountsByUserId(String userId) {
    return _firestore
        .collection('users')
        .doc(userId)
        .collection('accounts')
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snapshot) {
          final accounts = snapshot.docs
              .map(
                (doc) => AccountModel.fromJson({...doc.data(), 'id': doc.id}),
              )
              .toList();

          // Sort by isDefault first (default accounts first), then by createdAt
          accounts.sort((a, b) {
            if (a.isDefault != b.isDefault) {
              return a.isDefault ? -1 : 1;
            }
            return b.createdAt.compareTo(a.createdAt);
          });

          return accounts;
        });
  }

  // Update balance
  Future<void> updateBalance(
    String userId,
    String accountId,
    double newBalance,
  ) async {
    try {
      await _firestore
          .collection('users')
          .doc(userId)
          .collection('accounts')
          .doc(accountId)
          .update({'currentBalance': newBalance, 'updatedAt': DateTime.now()});
      AppLogger.info('Account balance updated: $accountId');
    } catch (e) {
      AppLogger.error('Error updating balance', e, StackTrace.current);
      rethrow;
    }
  }

  // Get default account
  Future<AccountModel?> getDefaultAccount(String userId) async {
    try {
      final querySnapshot = await _firestore
          .collection('users')
          .doc(userId)
          .collection('accounts')
          .where('isDefault', isEqualTo: true)
          .limit(1)
          .get();

      if (querySnapshot.docs.isNotEmpty) {
        final doc = querySnapshot.docs.first;
        return AccountModel.fromJson({...doc.data(), 'id': doc.id});
      }
      return null;
    } catch (e) {
      AppLogger.error('Error fetching default account', e, StackTrace.current);
      rethrow;
    }
  }

  // Set default account
  Future<void> setDefaultAccount(String userId, String accountId) async {
    try {
      // Remove default from all other accounts
      final batch = _firestore.batch();
      final accounts = await getAccountsByUserId(userId);

      for (var account in accounts) {
        if (account.id != accountId) {
          batch.update(
            _firestore
                .collection('users')
                .doc(userId)
                .collection('accounts')
                .doc(account.id),
            {'isDefault': false},
          );
        }
      }

      // Set new default
      batch.update(
        _firestore
            .collection('users')
            .doc(userId)
            .collection('accounts')
            .doc(accountId),
        {'isDefault': true, 'updatedAt': DateTime.now()},
      );

      await batch.commit();
      AppLogger.info('Default account set: $accountId');
    } catch (e) {
      AppLogger.error('Error setting default account', e, StackTrace.current);
      rethrow;
    }
  }
}
