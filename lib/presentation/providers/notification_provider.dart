import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../data/services/notification_service.dart';
import '../../core/utils/app_logger.dart';

/// Provider pour le service de notifications
final notificationServiceProvider = Provider<NotificationService>((ref) {
  return NotificationService();
});

/// État du service de notifications
class NotificationState {
  final bool isInitialized;
  final String? fcmToken;
  final String? lastNotificationTitle;
  final String? lastNotificationBody;

  NotificationState({
    this.isInitialized = false,
    this.fcmToken,
    this.lastNotificationTitle,
    this.lastNotificationBody,
  });

  NotificationState copyWith({
    bool? isInitialized,
    String? fcmToken,
    String? lastNotificationTitle,
    String? lastNotificationBody,
  }) {
    return NotificationState(
      isInitialized: isInitialized ?? this.isInitialized,
      fcmToken: fcmToken ?? this.fcmToken,
      lastNotificationTitle:
          lastNotificationTitle ?? this.lastNotificationTitle,
      lastNotificationBody: lastNotificationBody ?? this.lastNotificationBody,
    );
  }
}

/// StateNotifier pour gérer l'état des notifications
class NotificationNotifier extends StateNotifier<NotificationState> {
  final NotificationService _notificationService;

  NotificationNotifier(this._notificationService) : super(NotificationState());

  /// Initialiser le service de notifications
  Future<void> initialize() async {
    try {
      await _notificationService.initialize();
      final token = await _notificationService.getFCMToken();

      state = state.copyWith(isInitialized: true, fcmToken: token);

      AppLogger.info('Notifications initialized with FCM token: $token');
    } catch (e, stackTrace) {
      AppLogger.error('Failed to initialize notifications', e, stackTrace);
      state = state.copyWith(isInitialized: false);
    }
  }

  /// Envoyer une notification de test
  Future<void> sendTestNotification({
    required String title,
    required String body,
  }) async {
    try {
      await _notificationService.sendTestNotification(title: title, body: body);

      state = state.copyWith(
        lastNotificationTitle: title,
        lastNotificationBody: body,
      );

      AppLogger.info('Test notification sent: $title - $body');
    } catch (e, stackTrace) {
      AppLogger.error('Failed to send test notification', e, stackTrace);
    }
  }

  /// Obtenir le token FCM
  Future<String?> getFCMToken() async {
    try {
      return await _notificationService.getFCMToken();
    } catch (e, stackTrace) {
      AppLogger.error('Failed to get FCM token', e, stackTrace);
      return null;
    }
  }
}

/// Provider StateNotifier pour les notifications
final notificationProvider =
    StateNotifierProvider<NotificationNotifier, NotificationState>((ref) {
      final notificationService = ref.watch(notificationServiceProvider);
      return NotificationNotifier(notificationService);
    });
