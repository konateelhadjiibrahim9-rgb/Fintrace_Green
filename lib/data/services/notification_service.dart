import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import '../../../core/utils/app_logger.dart';

/// Service pour gérer les notifications (FCM + Local)
class NotificationService {
  static final NotificationService _instance = NotificationService._internal();

  late FirebaseMessaging _firebaseMessaging;
  late FlutterLocalNotificationsPlugin _localNotifications;

  factory NotificationService() {
    return _instance;
  }

  NotificationService._internal();

  /// Initialiser le service de notifications
  Future<void> initialize() async {
    try {
      _firebaseMessaging = FirebaseMessaging.instance;
      _localNotifications = FlutterLocalNotificationsPlugin();

      // Demander la permission (iOS)
      await _firebaseMessaging.requestPermission(
        alert: true,
        announcement: true,
        badge: true,
        criticalAlert: false,
        provisional: false,
        sound: true,
      );

      // Initialiser les notifications locales
      const AndroidInitializationSettings androidSettings =
          AndroidInitializationSettings('@mipmap/ic_launcher');

      const DarwinInitializationSettings iosSettings =
          DarwinInitializationSettings(
            requestSoundPermission: true,
            requestBadgePermission: true,
            requestAlertPermission: true,
          );

      final InitializationSettings settings = InitializationSettings(
        android: androidSettings,
        iOS: iosSettings,
      );

      await _localNotifications.initialize(
        settings,
        onDidReceiveNotificationResponse: _onNotificationTapped,
      );

      // Écouter les messages en foreground
      FirebaseMessaging.onMessage.listen(_handleForegroundMessage);

      // Écouter les messages en background (via handler global)
      FirebaseMessaging.onMessageOpenedApp.listen(_handleMessageOpenedApp);

      // Get FCM token
      String? token = await _firebaseMessaging.getToken();
      AppLogger.info('FCM Token: $token');

      AppLogger.info('NotificationService initialized successfully');
    } catch (e, stackTrace) {
      AppLogger.error(
        'Failed to initialize NotificationService',
        e,
        stackTrace,
      );
    }
  }

  /// Handler pour les messages en foreground
  Future<void> _handleForegroundMessage(RemoteMessage message) async {
    AppLogger.info('Foreground message: ${message.messageId}');

    await _showLocalNotification(
      title: message.notification?.title ?? 'FinTrace',
      body: message.notification?.body ?? '',
      payload: message.data.toString(),
    );
  }

  /// Handler quand notification est tapée
  void _onNotificationTapped(NotificationResponse response) {
    AppLogger.info('Notification tapped: ${response.payload}');
    // Naviguer vers l'écran approprié
  }

  /// Handler quand app est ouvert via notification
  void _handleMessageOpenedApp(RemoteMessage message) {
    AppLogger.info('App opened via notification: ${message.messageId}');
    // Naviguer vers l'écran approprié
  }

  /// Afficher une notification locale
  Future<void> _showLocalNotification({
    required String title,
    required String body,
    String? payload,
  }) async {
    try {
      const AndroidNotificationDetails androidDetails =
          AndroidNotificationDetails(
            'fintrace_channel',
            'FinTrace Notifications',
            channelDescription: 'Notifications pour FinTrace',
            importance: Importance.max,
            priority: Priority.high,
            showWhen: true,
          );

      const DarwinNotificationDetails iosDetails = DarwinNotificationDetails(
        presentAlert: true,
        presentBadge: true,
        presentSound: true,
      );

      const NotificationDetails platformChannelSpecifics = NotificationDetails(
        android: androidDetails,
        iOS: iosDetails,
      );

      await _localNotifications.show(
        DateTime.now().millisecond,
        title,
        body,
        platformChannelSpecifics,
        payload: payload,
      );
    } catch (e, stackTrace) {
      AppLogger.error('Failed to show local notification', e, stackTrace);
    }
  }

  /// Envoyer une notification de test (pour développement)
  Future<void> sendTestNotification({
    required String title,
    required String body,
  }) async {
    await _showLocalNotification(title: title, body: body);
  }

  /// Obtenir le token FCM
  Future<String?> getFCMToken() async {
    try {
      return await _firebaseMessaging.getToken();
    } catch (e, stackTrace) {
      AppLogger.error('Failed to get FCM token', e, stackTrace);
      return null;
    }
  }

  /// Envoyer une notification (appelé depuis le backend)
  // Cette méthode est généralement appelée depuis votre backend
  // Pour envoyer une notification à un utilisateur
}

/// Handler global pour les notifications en background
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  AppLogger.info('Handling a background message: ${message.messageId}');
}
