import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fin_trace/core/utils/app_logger.dart';
import 'package:fin_trace/data/models/recurring_transaction_model.dart';

class RecurringTransactionRepository {
  final FirebaseFirestore _firestore;

  RecurringTransactionRepository({FirebaseFirestore? firestore})
    : _firestore = firestore ?? FirebaseFirestore.instance;

  // Create recurring transaction
  Future<RecurringTransactionModel> create(
    RecurringTransactionModel transaction,
  ) async {
    try {
      final docRef = _firestore
          .collection('recurring_transactions')
          .doc(transaction.id);
      await docRef.set(transaction.toJson());
      AppLogger.info('Recurring transaction created: ${transaction.id}');
      return transaction;
    } catch (e) {
      AppLogger.error(
        'Error creating recurring transaction',
        e,
        StackTrace.current,
      );
      rethrow;
    }
  }

  // Get all recurring transactions for user
  Future<List<RecurringTransactionModel>> getByUserId(String userId) async {
    try {
      final snapshot = await _firestore
          .collection('recurring_transactions')
          .where('userId', isEqualTo: userId)
          .orderBy('startDate', descending: true)
          .get();

      return snapshot.docs
          .map(
            (doc) =>
                RecurringTransactionModel.fromJson({...doc.data()}, doc.id),
          )
          .toList();
    } catch (e) {
      AppLogger.error(
        'Error fetching recurring transactions',
        e,
        StackTrace.current,
      );
      rethrow;
    }
  }

  // Get active recurring transactions
  Future<List<RecurringTransactionModel>> getActiveByUserId(
    String userId,
  ) async {
    try {
      final snapshot = await _firestore
          .collection('recurring_transactions')
          .where('userId', isEqualTo: userId)
          .where('isActive', isEqualTo: true)
          .orderBy('startDate')
          .get();

      return snapshot.docs
          .map(
            (doc) =>
                RecurringTransactionModel.fromJson({...doc.data()}, doc.id),
          )
          .toList();
    } catch (e) {
      AppLogger.error(
        'Error fetching active recurring transactions',
        e,
        StackTrace.current,
      );
      rethrow;
    }
  }

  // Update recurring transaction
  Future<RecurringTransactionModel> update(
    RecurringTransactionModel transaction,
  ) async {
    try {
      final updated = transaction.copyWith(lastExecutedAt: DateTime.now());
      await _firestore
          .collection('recurring_transactions')
          .doc(transaction.id)
          .update(updated.toJson());
      AppLogger.info('Recurring transaction updated: ${transaction.id}');
      return updated;
    } catch (e) {
      AppLogger.error(
        'Error updating recurring transaction',
        e,
        StackTrace.current,
      );
      rethrow;
    }
  }

  // Delete recurring transaction
  Future<void> delete(String id) async {
    try {
      await _firestore.collection('recurring_transactions').doc(id).delete();
      AppLogger.info('Recurring transaction deleted: $id');
    } catch (e) {
      AppLogger.error(
        'Error deleting recurring transaction',
        e,
        StackTrace.current,
      );
      rethrow;
    }
  }

  // Stream recurring transactions for user
  Stream<List<RecurringTransactionModel>> streamByUserId(String userId) {
    return _firestore
        .collection('recurring_transactions')
        .where('userId', isEqualTo: userId)
        .orderBy('startDate', descending: true)
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
              .map(
                (doc) =>
                    RecurringTransactionModel.fromJson({...doc.data()}, doc.id),
              )
              .toList(),
        );
  }

  // Get recurring transactions for account
  Future<List<RecurringTransactionModel>> getByAccountId(
    String accountId,
  ) async {
    try {
      final snapshot = await _firestore
          .collection('recurring_transactions')
          .where('accountId', isEqualTo: accountId)
          .get();

      return snapshot.docs
          .map(
            (doc) =>
                RecurringTransactionModel.fromJson({...doc.data()}, doc.id),
          )
          .toList();
    } catch (e) {
      AppLogger.error(
        'Error fetching recurring transactions by account',
        e,
        StackTrace.current,
      );
      rethrow;
    }
  }
}
