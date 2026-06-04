import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fin_trace/core/utils/app_logger.dart';
import 'package:fin_trace/data/models/notification_model.dart';

class FirebaseNotificationRepository {
  final FirebaseFirestore _firestore;

  FirebaseNotificationRepository({required FirebaseFirestore firestore})
    : _firestore = firestore;

  // Create notification
  Future<String> createNotification(
    String userId,
    NotificationModel notification,
  ) async {
    try {
      final docRef = await _firestore
          .collection('users')
          .doc(userId)
          .collection('notifications')
          .add(notification.toJson());

      AppLogger.info('Notification créée: ${docRef.id}');
      return docRef.id;
    } catch (e, stackTrace) {
      AppLogger.error(
        'Erreur lors de la création de notification',
        e,
        stackTrace,
      );
      rethrow;
    }
  }

  // Get notification by ID
  Future<NotificationModel?> getNotificationById(
    String userId,
    String notificationId,
  ) async {
    try {
      final doc = await _firestore
          .collection('users')
          .doc(userId)
          .collection('notifications')
          .doc(notificationId)
          .get();

      if (!doc.exists) return null;

      return NotificationModel.fromJson(
        doc.data() as Map<String, dynamic>,
        doc.id,
      );
    } catch (e, stackTrace) {
      AppLogger.error(
        'Erreur lors de la récupération de notification',
        e,
        stackTrace,
      );
      return null;
    }
  }

  // Get all notifications (paginated)
  Future<List<NotificationModel>> getNotifications(
    String userId, {
    int limit = 50,
    DocumentSnapshot<Map<String, dynamic>>? startAfter,
  }) async {
    try {
      Query<Map<String, dynamic>> query = _firestore
          .collection('users')
          .doc(userId)
          .collection('notifications')
          .orderBy('createdAt', descending: true)
          .limit(limit);

      if (startAfter != null) {
        query = query.startAfterDocument(startAfter);
      }

      final snapshot = await query.get();

      return snapshot.docs
          .map((doc) => NotificationModel.fromJson(doc.data(), doc.id))
          .toList();
    } catch (e, stackTrace) {
      AppLogger.error(
        'Erreur lors de la récupération des notifications',
        e,
        stackTrace,
      );
      return [];
    }
  }

  // Watch notifications (real-time)
  Stream<List<NotificationModel>> watchNotifications(
    String userId, {
    int limit = 50,
  }) {
    return _firestore
        .collection('users')
        .doc(userId)
        .collection('notifications')
        .orderBy('createdAt', descending: true)
        .limit(limit)
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
              .map((doc) => NotificationModel.fromJson(doc.data(), doc.id))
              .toList(),
        );
  }

  // Get unread notifications count
  Future<int> getUnreadCount(String userId) async {
    try {
      final snapshot = await _firestore
          .collection('users')
          .doc(userId)
          .collection('notifications')
          .where('isRead', isEqualTo: false)
          .count()
          .get();

      return snapshot.count ?? 0;
    } catch (e, stackTrace) {
      AppLogger.error(
        'Erreur lors du comptage des notifications non lues',
        e,
        stackTrace,
      );
      return 0;
    }
  }

  // Mark as read
  Future<void> markAsRead(String userId, String notificationId) async {
    try {
      await _firestore
          .collection('users')
          .doc(userId)
          .collection('notifications')
          .doc(notificationId)
          .update({'isRead': true});

      AppLogger.info('Notification marquée comme lue: $notificationId');
    } catch (e, stackTrace) {
      AppLogger.error('Erreur lors du marquage de notification', e, stackTrace);
      rethrow;
    }
  }

  // Mark all as read
  Future<void> markAllAsRead(String userId) async {
    try {
      final snapshot = await _firestore
          .collection('users')
          .doc(userId)
          .collection('notifications')
          .where('isRead', isEqualTo: false)
          .get();

      for (final doc in snapshot.docs) {
        await doc.reference.update({'isRead': true});
      }

      AppLogger.info('Toutes les notifications marquées comme lues');
    } catch (e, stackTrace) {
      AppLogger.error('Erreur lors du marquage en masse', e, stackTrace);
      rethrow;
    }
  }

  // Delete notification
  Future<void> deleteNotification(String userId, String notificationId) async {
    try {
      await _firestore
          .collection('users')
          .doc(userId)
          .collection('notifications')
          .doc(notificationId)
          .delete();

      AppLogger.info('Notification supprimée: $notificationId');
    } catch (e, stackTrace) {
      AppLogger.error(
        'Erreur lors de la suppression de notification',
        e,
        stackTrace,
      );
      rethrow;
    }
  }

  // Delete expired notifications
  Future<int> deleteExpiredNotifications(String userId) async {
    try {
      final now = DateTime.now();
      final snapshot = await _firestore
          .collection('users')
          .doc(userId)
          .collection('notifications')
          .where('expiresAt', isLessThan: Timestamp.fromDate(now))
          .get();

      int count = 0;
      for (final doc in snapshot.docs) {
        await doc.reference.delete();
        count++;
      }

      AppLogger.info('$count notifications expirées supprimées');
      return count;
    } catch (e, stackTrace) {
      AppLogger.error(
        'Erreur lors de la suppression des notifications expirées',
        e,
        stackTrace,
      );
      return 0;
    }
  }

  // Get notifications by type
  Future<List<NotificationModel>> getNotificationsByType(
    String userId,
    NotificationType type, {
    int limit = 50,
  }) async {
    try {
      final snapshot = await _firestore
          .collection('users')
          .doc(userId)
          .collection('notifications')
          .where('type', isEqualTo: type.name)
          .orderBy('createdAt', descending: true)
          .limit(limit)
          .get();

      return snapshot.docs
          .map((doc) => NotificationModel.fromJson(doc.data(), doc.id))
          .toList();
    } catch (e, stackTrace) {
      AppLogger.error('Erreur lors de la récupération par type', e, stackTrace);
      return [];
    }
  }

  // Get notifications by severity
  Future<List<NotificationModel>> getNotificationsBySeverity(
    String userId,
    AlertSeverity severity, {
    int limit = 50,
  }) async {
    try {
      final snapshot = await _firestore
          .collection('users')
          .doc(userId)
          .collection('notifications')
          .where('severity', isEqualTo: severity.name)
          .orderBy('createdAt', descending: true)
          .limit(limit)
          .get();

      return snapshot.docs
          .map((doc) => NotificationModel.fromJson(doc.data(), doc.id))
          .toList();
    } catch (e, stackTrace) {
      AppLogger.error(
        'Erreur lors de la récupération par sévérité',
        e,
        stackTrace,
      );
      return [];
    }
  }

  // Get statistics
  Future<Map<String, dynamic>> getNotificationStats(String userId) async {
    try {
      final totalSnapshot = await _firestore
          .collection('users')
          .doc(userId)
          .collection('notifications')
          .count()
          .get();

      final unreadSnapshot = await _firestore
          .collection('users')
          .doc(userId)
          .collection('notifications')
          .where('isRead', isEqualTo: false)
          .count()
          .get();

      // Count by type
      final typeMap = <String, int>{};
      final typeSnapshot = await _firestore
          .collection('users')
          .doc(userId)
          .collection('notifications')
          .get();

      for (final doc in typeSnapshot.docs) {
        final data = doc.data();
        final type = data['type'] as String?;
        if (type != null) {
          typeMap[type] = (typeMap[type] ?? 0) + 1;
        }
      }

      return {
        'totalCount': totalSnapshot.count ?? 0,
        'unreadCount': unreadSnapshot.count ?? 0,
        'readCount': (totalSnapshot.count ?? 0) - (unreadSnapshot.count ?? 0),
        'byType': typeMap,
      };
    } catch (e, stackTrace) {
      AppLogger.error(
        'Erreur lors de la récupération des statistiques',
        e,
        stackTrace,
      );
      return {};
    }
  }
}
