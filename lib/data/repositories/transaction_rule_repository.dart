import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fin_trace/core/utils/app_logger.dart';
import 'package:fin_trace/data/models/transaction_rule_model.dart';

class TransactionRuleRepository {
  final FirebaseFirestore _firestore;

  TransactionRuleRepository({FirebaseFirestore? firestore})
    : _firestore = firestore ?? FirebaseFirestore.instance;

  // Create rule
  Future<TransactionRuleModel> create(TransactionRuleModel rule) async {
    try {
      await _firestore
          .collection('transaction_rules')
          .doc(rule.id)
          .set(rule.toJson());
      AppLogger.info('Transaction rule created: ${rule.id}');
      return rule;
    } catch (e) {
      AppLogger.error('Error creating transaction rule', e, StackTrace.current);
      rethrow;
    }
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
    try {
      final updated = rule.copyWith(updatedAt: DateTime.now());
      await _firestore
          .collection('transaction_rules')
          .doc(rule.id)
          .update(updated.toJson());
      AppLogger.info('Transaction rule updated: ${rule.id}');
      return updated;
    } catch (e) {
      AppLogger.error('Error updating transaction rule', e, StackTrace.current);
      rethrow;
    }
  }

  // Delete rule
  Future<void> delete(String id) async {
    try {
      await _firestore.collection('transaction_rules').doc(id).delete();
      AppLogger.info('Transaction rule deleted: $id');
    } catch (e) {
      AppLogger.error('Error deleting transaction rule', e, StackTrace.current);
      rethrow;
    }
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
