import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fin_trace/core/utils/app_logger.dart';
import 'package:fin_trace/data/models/account_model.dart';
import 'package:fin_trace/data/models/transaction_model.dart';

class AccountRepository {
  final FirebaseFirestore _firestore;

  AccountRepository({FirebaseFirestore? firestore})
    : _firestore = firestore ?? FirebaseFirestore.instance;

  // Create account
  Future<AccountModel> createAccount(AccountModel account) async {
    try {
      if (!account.initialBalance.isFinite || account.initialBalance < 0) {
        throw ArgumentError.value(
          account.initialBalance,
          'initialBalance',
          'Le solde initial doit être positif ou nul',
        );
      }
      final docRef = _firestore
          .collection('users')
          .doc(account.userId)
          .collection('accounts')
          .doc(account.id);
      final transactionRef = _firestore.collection('transactions').doc();
      final now = Timestamp.now();
      final persistedAccount = account.copyWith(
        // The opening balance and its ledger event are committed together.
        // Later changes to this value may only come from a transaction.
        currentBalance: account.initialBalance,
        createdAt: now.toDate(),
        updatedAt: now.toDate(),
      );
      final batch = _firestore.batch();
      batch.set(docRef, persistedAccount.toJson());
      if (account.initialBalance > 0) {
        batch.set(transactionRef, {
          'userId': account.userId,
          'accountId': account.id,
          'toAccountId': null,
          'title': 'Solde initial - ${account.name}',
          'description': 'Solde initial du compte ${account.name}',
          'amount': account.initialBalance,
          'type': TransactionType.income.name,
          'category': 'Solde initial',
          'source': 'Initialisation',
          'currency': account.currency,
          'date': now,
          'createdAt': now,
          'updatedAt': now,
        });
      }
      await batch.commit();
      AppLogger.info('Account and initial balance created atomically: ${account.id}');
      return persistedAccount;
    } catch (e) {
      AppLogger.error('Error creating account', e, StackTrace.current);
      rethrow;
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
      final document = _firestore
          .collection('users')
          .doc(account.userId)
          .collection('accounts')
          .doc(account.id);
      final existing = await document.get();
      if (!existing.exists) throw Exception('Compte introuvable');
      final existingAccount = AccountModel.fromJson({...existing.data()!, 'id': existing.id});
      final updated = account.copyWith(
        initialBalance: existingAccount.initialBalance,
        currentBalance: existingAccount.currentBalance,
        updatedAt: DateTime.now(),
      );
      await document.update(updated.toJson());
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
      final transactions = _firestore.collection('transactions');
      final references = await Future.wait([
        transactions
            .where('userId', isEqualTo: userId)
            .where('accountId', isEqualTo: accountId)
            .limit(1)
            .get(),
        transactions
            .where('userId', isEqualTo: userId)
            .where('toAccountId', isEqualTo: accountId)
            .limit(1)
            .get(),
      ]);
      if (references.any((snapshot) => snapshot.docs.isNotEmpty)) {
        throw StateError('Supprimez ou réaffectez les transactions liées avant de supprimer ce compte');
      }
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
    throw UnsupportedError(
      'Le solde est géré exclusivement par les transactions du registre financier.',
    );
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
