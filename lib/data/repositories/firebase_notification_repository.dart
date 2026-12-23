import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:fin_trace/core/utils/app_logger.dart';
import 'package:fin_trace/data/models/notification_model.dart';
import 'package:fin_trace/data/services/api_client.dart';

class FirebaseNotificationRepository {
  final FirebaseFirestore _firestore;
  final ApiClient _apiClient;

  FirebaseNotificationRepository({
    required FirebaseFirestore firestore,
    ApiClient? apiClient,
  }) : _firestore = firestore,
       _apiClient = apiClient ?? ApiClient();

  void _assertOwner(String userId) {
    if (FirebaseAuth.instance.currentUser?.uid != userId) {
      throw StateError(
        'Une notification ne peut être modifiée que par son propriétaire.',
      );
    }
  }

  // Notification documents are created by the authenticated backend only.
  // This client method is a network facade; it never writes Firestore.
  Future<String> createNotification(
    String userId,
    NotificationModel notification,
  ) async {
    try {
      _assertOwner(userId);
      final response = await _apiClient.post(
        '/notifications',
        data: {
          'type': notification.type.name,
          'title': notification.title,
          'message': notification.message,
          if (notification.description != null)
            'description': notification.description,
          if (notification.dataJson != null) 'dataJson': notification.dataJson,
          'channels': notification.channels
              .map((channel) => channel.name)
              .toList(),
        },
        options: await _apiClient.authenticatedOptions(),
      );

      final body = response.data;
      if (body is! Map || body['success'] != true || body['data'] is! Map) {
        throw StateError('Réponse de création de notification invalide.');
      }
      final data = Map<String, dynamic>.from(body['data'] as Map);
      final notificationId = data['notificationId'] as String?;
      if (notificationId == null || notificationId.isEmpty) {
        throw StateError(
          'La réponse ne contient pas l’identifiant de notification.',
        );
      }
      AppLogger.info('Notification créée par le backend: $notificationId');
      return notificationId;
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
      _assertOwner(userId);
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
      _assertOwner(userId);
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
    throw UnsupportedError(
      'La suppression des notifications est réservée au backend/système.',
    );
  }

  // Delete expired notifications
  Future<int> deleteExpiredNotifications(String userId) async {
    throw UnsupportedError(
      'Le nettoyage des notifications est réservé au backend/système.',
    );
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
