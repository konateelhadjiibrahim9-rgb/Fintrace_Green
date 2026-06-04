import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/activity_log_model.dart';

/// Repository pour gérer les journaux d'activité dans Firestore
class FirebaseActivityLogRepository {
  final FirebaseFirestore _firestore;

  FirebaseActivityLogRepository(this._firestore);

  String _activityLogsPath(String userId) => 'users/$userId/activityLogs';

  /// Enregistrer une nouvelle activité
  Future<String> logActivity(ActivityLogModel activity) async {
    try {
      final docRef = await _firestore
          .collection(_activityLogsPath(activity.userId))
          .add(activity.toJson());
      return docRef.id;
    } catch (e) {
      throw Exception('Erreur enregistrement activité: $e');
    }
  }

  /// Récupérer l'historique d'activité avec pagination
  Future<List<ActivityLogModel>> getActivityLogs(
    String userId, {
    int limit = 50,
    DocumentSnapshot? startAfter,
  }) async {
    try {
      Query query = _firestore
          .collection(_activityLogsPath(userId))
          .orderBy('timestamp', descending: true)
          .limit(limit);

      if (startAfter != null) {
        query = query.startAfterDocument(startAfter);
      }

      final snapshot = await query.get();

      return snapshot.docs
          .map(
            (doc) => ActivityLogModel.fromJson({
              ...doc.data() as Map<String, dynamic>,
              'id': doc.id,
            }),
          )
          .toList();
    } catch (e) {
      throw Exception('Erreur récupération journaux: $e');
    }
  }

  /// Stream pour surveiller les activités en temps réel
  Stream<List<ActivityLogModel>> watchActivityLogs(
    String userId, {
    int limit = 50,
  }) {
    try {
      return _firestore
          .collection(_activityLogsPath(userId))
          .orderBy('timestamp', descending: true)
          .limit(limit)
          .snapshots()
          .map(
            (snapshot) => snapshot.docs
                .map(
                  (doc) =>
                      ActivityLogModel.fromJson({...doc.data(), 'id': doc.id}),
                )
                .toList(),
          );
    } catch (e) {
      throw Exception('Erreur surveillance activités: $e');
    }
  }

  /// Filtrer les activités par type
  Future<List<ActivityLogModel>> getActivityLogsByType(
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
      throw Exception('Erreur filtre par type: $e');
    }
  }

  /// Filtrer les activités par statut
  Future<List<ActivityLogModel>> getActivityLogsByStatus(
    String userId,
    ActivityStatus status, {
    int limit = 50,
  }) async {
    try {
      final snapshot = await _firestore
          .collection(_activityLogsPath(userId))
          .where('status', isEqualTo: status.name)
          .orderBy('timestamp', descending: true)
          .limit(limit)
          .get();

      return snapshot.docs
          .map(
            (doc) => ActivityLogModel.fromJson({...doc.data(), 'id': doc.id}),
          )
          .toList();
    } catch (e) {
      throw Exception('Erreur filtre par statut: $e');
    }
  }

  /// Filtrer par plage de dates
  Future<List<ActivityLogModel>> getActivityLogsByDateRange(
    String userId,
    DateTime startDate,
    DateTime endDate, {
    int limit = 50,
  }) async {
    try {
      final snapshot = await _firestore
          .collection(_activityLogsPath(userId))
          .where(
            'timestamp',
            isGreaterThanOrEqualTo: Timestamp.fromDate(startDate),
          )
          .where('timestamp', isLessThanOrEqualTo: Timestamp.fromDate(endDate))
          .orderBy('timestamp', descending: true)
          .limit(limit)
          .get();

      return snapshot.docs
          .map(
            (doc) => ActivityLogModel.fromJson({...doc.data(), 'id': doc.id}),
          )
          .toList();
    } catch (e) {
      throw Exception('Erreur filtre date: $e');
    }
  }

  /// Obtenir le nombre total d'activités
  Future<int> getActivityCount(String userId) async {
    try {
      final snapshot = await _firestore
          .collection(_activityLogsPath(userId))
          .count()
          .get();
      return snapshot.count ?? 0;
    } catch (e) {
      throw Exception('Erreur comptage activités: $e');
    }
  }

  /// Obtenir les statistiques par type
  Future<Map<ActivityType, int>> getActivityStatsByType(String userId) async {
    try {
      final snapshot = await _firestore
          .collection(_activityLogsPath(userId))
          .get();

      final stats = <ActivityType, int>{};
      for (final doc in snapshot.docs) {
        final activity = ActivityLogModel.fromJson({
          ...doc.data(),
          'id': doc.id,
        });
        stats[activity.type] = (stats[activity.type] ?? 0) + 1;
      }
      return stats;
    } catch (e) {
      throw Exception('Erreur statistiques: $e');
    }
  }

  /// Supprimer les anciens journaux (plus de X jours)
  Future<int> deleteOldLogs(String userId, int daysOld) async {
    try {
      final cutoffDate = DateTime.now().subtract(Duration(days: daysOld));
      final snapshot = await _firestore
          .collection(_activityLogsPath(userId))
          .where('timestamp', isLessThan: Timestamp.fromDate(cutoffDate))
          .get();

      int deletedCount = 0;
      final batch = _firestore.batch();

      for (final doc in snapshot.docs) {
        batch.delete(doc.reference);
        deletedCount++;
      }

      if (deletedCount > 0) {
        await batch.commit();
      }

      return deletedCount;
    } catch (e) {
      throw Exception('Erreur suppression anciens journaux: $e');
    }
  }
}
