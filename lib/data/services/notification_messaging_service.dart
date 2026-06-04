import 'package:fin_trace/core/utils/app_logger.dart';
import 'package:fin_trace/data/models/notification_model.dart';
import 'package:fin_trace/data/repositories/firebase_notification_repository.dart';

class NotificationMessagingService {
  final FirebaseNotificationRepository _repository;

  NotificationMessagingService({
    required FirebaseNotificationRepository repository,
  }) : _repository = repository;

  // Log transaction alert
  Future<String> logTransactionAlert(
    String userId, {
    required String title,
    required String message,
    required String transactionId,
    required double amount,
  }) async {
    final notification = NotificationModel(
      id: '',
      userId: userId,
      type: NotificationType.transactionAlert,
      severity: AlertSeverity.info,
      title: title,
      message: message,
      dataJson: {'transactionId': transactionId, 'amount': amount},
      channels: [NotificationChannel.push, NotificationChannel.inApp],
      createdAt: DateTime.now(),
      expiresAt: DateTime.now().add(const Duration(days: 30)),
    );

    return await _repository.createNotification(userId, notification);
  }

  // Log budget warning
  Future<String> logBudgetWarning(
    String userId, {
    required String title,
    required String message,
    required String categoryId,
    required double spent,
    required double limit,
  }) async {
    final notification = NotificationModel(
      id: '',
      userId: userId,
      type: NotificationType.budgetWarning,
      severity: AlertSeverity.warning,
      title: title,
      message: message,
      dataJson: {
        'categoryId': categoryId,
        'spent': spent,
        'limit': limit,
        'percentage': (spent / limit * 100).toStringAsFixed(2),
      },
      channels: [
        NotificationChannel.push,
        NotificationChannel.inApp,
        NotificationChannel.email,
      ],
      createdAt: DateTime.now(),
      expiresAt: DateTime.now().add(const Duration(days: 30)),
    );

    return await _repository.createNotification(userId, notification);
  }

  // Log recurring reminder
  Future<String> logRecurringReminder(
    String userId, {
    required String title,
    required String message,
    required String recurringTransactionId,
    required DateTime dueDate,
  }) async {
    final notification = NotificationModel(
      id: '',
      userId: userId,
      type: NotificationType.recurringReminder,
      severity: AlertSeverity.info,
      title: title,
      message: message,
      dataJson: {
        'recurringTransactionId': recurringTransactionId,
        'dueDate': dueDate.toIso8601String(),
      },
      channels: [NotificationChannel.push, NotificationChannel.inApp],
      createdAt: DateTime.now(),
      expiresAt: dueDate.add(const Duration(days: 1)),
    );

    return await _repository.createNotification(userId, notification);
  }

  // Log rule execution
  Future<String> logRuleExecution(
    String userId, {
    required String title,
    required String message,
    required String ruleId,
    required int affectedCount,
  }) async {
    final notification = NotificationModel(
      id: '',
      userId: userId,
      type: NotificationType.ruleExecution,
      severity: AlertSeverity.info,
      title: title,
      message: message,
      dataJson: {'ruleId': ruleId, 'affectedCount': affectedCount},
      channels: [NotificationChannel.inApp],
      createdAt: DateTime.now(),
      expiresAt: DateTime.now().add(const Duration(days: 7)),
    );

    return await _repository.createNotification(userId, notification);
  }

  // Log system notification
  Future<String> logSystemNotification(
    String userId, {
    required String title,
    required String message,
    AlertSeverity severity = AlertSeverity.info,
  }) async {
    final notification = NotificationModel(
      id: '',
      userId: userId,
      type: NotificationType.systemNotification,
      severity: severity,
      title: title,
      message: message,
      channels: [NotificationChannel.inApp],
      createdAt: DateTime.now(),
      expiresAt: DateTime.now().add(const Duration(days: 7)),
    );

    return await _repository.createNotification(userId, notification);
  }

  // Log promotion alert
  Future<String> logPromotionAlert(
    String userId, {
    required String title,
    required String message,
    required String promotionCode,
  }) async {
    final notification = NotificationModel(
      id: '',
      userId: userId,
      type: NotificationType.promotionAlert,
      severity: AlertSeverity.info,
      title: title,
      message: message,
      dataJson: {'promotionCode': promotionCode},
      channels: [NotificationChannel.push, NotificationChannel.email],
      createdAt: DateTime.now(),
      expiresAt: DateTime.now().add(const Duration(days: 30)),
    );

    return await _repository.createNotification(userId, notification);
  }

  // Send notification to multiple channels
  Future<void> sendMultiChannel(
    String userId,
    NotificationModel notification,
  ) async {
    try {
      AppLogger.info(
        'Envoi de notification multi-canal: ${notification.channels.length} canaux',
      );

      for (final channel in notification.channels) {
        switch (channel) {
          case NotificationChannel.push:
            // Push notification via Firebase Messaging
            AppLogger.info('Envoi notification push');
            break;
          case NotificationChannel.inApp:
            // In-app notification - stored in Firestore
            AppLogger.info('Créating in-app notification');
            break;
          case NotificationChannel.email:
            // Email notification via backend
            AppLogger.info('Envoi email notification');
            break;
          case NotificationChannel.sms:
            // SMS notification via Twilio/backend
            AppLogger.info('Envoi SMS notification');
            break;
        }
      }

      await _repository.createNotification(userId, notification);
      AppLogger.info('Notification envoyée avec succès');
    } catch (e, stackTrace) {
      AppLogger.error('Erreur lors de l\'envoi multi-canal', e, stackTrace);
      rethrow;
    }
  }

  // Cleanup notifications
  Future<int> cleanupExpired(String userId) async {
    try {
      final count = await _repository.deleteExpiredNotifications(userId);
      AppLogger.info('$count notifications expirées nettoyées');
      return count;
    } catch (e, stackTrace) {
      AppLogger.error('Erreur lors du nettoyage', e, stackTrace);
      return 0;
    }
  }
}
