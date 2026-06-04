import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fin_trace/core/utils/app_logger.dart';
import 'package:fin_trace/data/models/savings_goal_model.dart';

class SavingsGoalRepository {
  final FirebaseFirestore _firestore;

  SavingsGoalRepository({FirebaseFirestore? firestore})
    : _firestore = firestore ?? FirebaseFirestore.instance;

  // Create goal
  Future<SavingsGoalModel> create(SavingsGoalModel goal) async {
    try {
      await _firestore
          .collection('users')
          .doc(goal.userId)
          .collection('savings_goals')
          .doc(goal.id)
          .set(goal.toJson());
      AppLogger.info('Savings goal created: ${goal.id}');
      return goal;
    } catch (e) {
      AppLogger.error('Error creating savings goal', e, StackTrace.current);
      rethrow;
    }
  }

  // Get all goals for user
  Future<List<SavingsGoalModel>> getByUserId(String userId) async {
    try {
      final snapshot = await _firestore
          .collection('users')
          .doc(userId)
          .collection('savings_goals')
          .orderBy('deadline')
          .get();

      return snapshot.docs
          .map(
            (doc) => SavingsGoalModel.fromJson({...doc.data(), 'id': doc.id}),
          )
          .toList();
    } catch (e) {
      AppLogger.error('Error fetching savings goals', e, StackTrace.current);
      rethrow;
    }
  }

  // Get active goals
  Future<List<SavingsGoalModel>> getActiveByUserId(String userId) async {
    try {
      final snapshot = await _firestore
          .collection('users')
          .doc(userId)
          .collection('savings_goals')
          .where('isCompleted', isEqualTo: false)
          .orderBy('deadline')
          .get();

      return snapshot.docs
          .map(
            (doc) => SavingsGoalModel.fromJson({...doc.data(), 'id': doc.id}),
          )
          .toList();
    } catch (e) {
      AppLogger.error(
        'Error fetching active savings goals',
        e,
        StackTrace.current,
      );
      rethrow;
    }
  }

  // Update goal
  Future<SavingsGoalModel> update(SavingsGoalModel goal) async {
    try {
      final updated = goal.copyWith(updatedAt: DateTime.now());
      await _firestore
          .collection('users')
          .doc(goal.userId)
          .collection('savings_goals')
          .doc(goal.id)
          .update(updated.toJson());
      AppLogger.info('Savings goal updated: ${goal.id}');
      return updated;
    } catch (e) {
      AppLogger.error('Error updating savings goal', e, StackTrace.current);
      rethrow;
    }
  }

  // Delete goal
  Future<void> delete(String userId, String goalId) async {
    try {
      await _firestore
          .collection('users')
          .doc(userId)
          .collection('savings_goals')
          .doc(goalId)
          .delete();
      AppLogger.info('Savings goal deleted: $goalId');
    } catch (e) {
      AppLogger.error('Error deleting savings goal', e, StackTrace.current);
      rethrow;
    }
  }

  // Stream goals
  Stream<List<SavingsGoalModel>> streamByUserId(String userId) {
    return _firestore
        .collection('users')
        .doc(userId)
        .collection('savings_goals')
        .orderBy('deadline')
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
              .map(
                (doc) =>
                    SavingsGoalModel.fromJson({...doc.data(), 'id': doc.id}),
              )
              .toList(),
        );
  }

  // Add to goal
  Future<void> addToGoal(String userId, String goalId, double amount) async {
    try {
      final goal = await _firestore
          .collection('users')
          .doc(userId)
          .collection('savings_goals')
          .doc(goalId)
          .get();
      if (goal.exists) {
        final current =
            (goal.data()?['currentAmount'] as num?)?.toDouble() ?? 0;
        await _firestore
            .collection('users')
            .doc(userId)
            .collection('savings_goals')
            .doc(goalId)
            .update({
              'currentAmount': current + amount,
              'updatedAt': DateTime.now(),
            });
        AppLogger.info('Added $amount to savings goal: $goalId');
      }
    } catch (e) {
      AppLogger.error('Error adding to savings goal', e, StackTrace.current);
      rethrow;
    }
  }
}
