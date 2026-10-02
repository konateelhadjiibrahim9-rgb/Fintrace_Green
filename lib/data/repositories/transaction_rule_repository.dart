import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fin_trace/core/utils/app_logger.dart';
import 'package:fin_trace/data/models/transaction_rule_model.dart';

class TransactionRuleRepository {
  final FirebaseFirestore _firestore;

  TransactionRuleRepository({FirebaseFirestore? firestore})
    : _firestore = firestore ?? FirebaseFirestore.instance;

  // Legacy global collection is intentionally disabled. The runtime uses
  // FirebaseTransactionRuleRepository on users/{uid}/transactionRules.
  Future<TransactionRuleModel> create(TransactionRuleModel rule) async {
    throw UnsupportedError(
      'La collection globale transaction_rules est désactivée; utilisez users/{uid}/transactionRules.',
    );
  }

  // Get all rules for user
  Future<List<TransactionRuleModel>> getByUserId(String userId) async {
    try {
      final snapshot = await _firestore
          .collection('transaction_rules')
          .where('userId', isEqualTo: userId)
          .orderBy('priority', descending: true)
          .get();

      return snapshot.docs
          .map(
            (doc) =>
                TransactionRuleModel.fromJson({...doc.data(), 'id': doc.id}),
          )
          .toList();
    } catch (e) {
      AppLogger.error(
        'Error fetching transaction rules',
        e,
        StackTrace.current,
      );
      rethrow;
    }
  }

  // Get active rules
  Future<List<TransactionRuleModel>> getActiveByUserId(String userId) async {
    try {
      final snapshot = await _firestore
          .collection('transaction_rules')
          .where('userId', isEqualTo: userId)
          .where('isActive', isEqualTo: true)
          .orderBy('priority', descending: true)
          .get();

      return snapshot.docs
          .map(
            (doc) =>
                TransactionRuleModel.fromJson({...doc.data(), 'id': doc.id}),
          )
          .toList();
    } catch (e) {
      AppLogger.error(
        'Error fetching active transaction rules',
        e,
        StackTrace.current,
      );
      rethrow;
    }
  }

  // Update rule
  Future<TransactionRuleModel> update(TransactionRuleModel rule) async {
    throw UnsupportedError(
      'La collection globale transaction_rules est désactivée; utilisez users/{uid}/transactionRules.',
    );
  }

  // Delete rule
  Future<void> delete(String id) async {
    throw UnsupportedError(
      'La collection globale transaction_rules est désactivée; utilisez users/{uid}/transactionRules.',
    );
  }

  // Stream rules
  Stream<List<TransactionRuleModel>> streamByUserId(String userId) {
    return _firestore
        .collection('transaction_rules')
        .where('userId', isEqualTo: userId)
        .orderBy('priority', descending: true)
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
              .map(
                (doc) => TransactionRuleModel.fromJson({
                  ...doc.data(),
                  'id': doc.id,
                }),
              )
              .toList(),
        );
  }
}
