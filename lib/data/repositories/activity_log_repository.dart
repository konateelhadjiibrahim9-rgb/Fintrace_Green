import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/activity_log_model.dart';

/// Ancien repository - utilisez FirebaseActivityLogRepository à la place
/// Gardé pour compatibilité avec le code existant
class ActivityLogRepository {
  final FirebaseFirestore _firestore;

  ActivityLogRepository({FirebaseFirestore? firestore})
    : _firestore = firestore ?? FirebaseFirestore.instance;

  String _activityLogsPath(String userId) => 'users/$userId/activityLogs';

  /// Log activity
  Future<void> logActivity(ActivityLogModel log) async {
    try {
      await _firestore
          .collection(_activityLogsPath(log.userId))
          .add(log.toJson());
    } catch (e) {
      // Don't rethrow for logging failures to avoid disrupting main app flow
    }
  }

  /// Get activity logs for user
  Future<List<ActivityLogModel>> getByUserId(
    String userId, {
    int limit = 100,
  }) async {
    try {
      final snapshot = await _firestore
          .collection(_activityLogsPath(userId))
          .orderBy('timestamp', descending: true)
          .limit(limit)
          .get();

      return snapshot.docs
          .map(
            (doc) => ActivityLogModel.fromJson({...doc.data(), 'id': doc.id}),
          )
          .toList();
    } catch (e) {
      return [];
    }
  }

  /// Get recent activity logs
  Future<List<ActivityLogModel>> getRecent(
    String userId, {
    int limit = 50,
  }) async {
    return getByUserId(userId, limit: limit);
  }

  /// Filter activity logs
  Future<List<ActivityLogModel>> filterByType(
    String userId,
    ActivityType type, {
    int limit = 50,
  }) async {
    try {
      final snapshot = await _firestore
          .collection(_activityLogsPath(userId))
          .where('type', isEqualTo: type.name)
          .orderBy('timestamp', descending: true)
          .limit(limit)
          .get();

      return snapshot.docs
          .map(
            (doc) => ActivityLogModel.fromJson({...doc.data(), 'id': doc.id}),
          )
          .toList();
    } catch (e) {
      return [];
    }
  }
}
