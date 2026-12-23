import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:logger/logger.dart';
import 'package:dio/dio.dart';
import 'api_client.dart';

class FCMService {
  static final FCMService _instance = FCMService._internal();
  factory FCMService() => _instance;
  FCMService._internal();

  final Logger _logger = Logger();
  final FirebaseMessaging _firebaseMessaging = FirebaseMessaging.instance;
  final FlutterLocalNotificationsPlugin _localNotifications =
      FlutterLocalNotificationsPlugin();
  final ApiClient _apiClient = ApiClient();

  String? _fcmToken;
  String? get fcmToken => _fcmToken;

  /// Initialiser le service FCM
  Future<void> initialize() async {
    _logger.i('🔔 Initialisation FCM Service');

    // Initialiser les notifications locales pour foreground
    await _initializeLocalNotifications();

    // Demander les permissions
    await _requestPermissions();

    // Configurer les handlers de messages
    _setupMessageHandlers();

    // Capturer et envoyer le FCM token
    await _captureAndSendToken();

    _logger.i('✅ FCM Service initialisé');
  }

  /// Initialiser les notifications locales (pour foreground)
  Future<void> _initializeLocalNotifications() async {
    // flutter_local_notifications is a native plugin. On Web, foreground
    // messages are handled by the browser's Firebase Messaging integration.
    if (kIsWeb) return;

    const AndroidInitializationSettings initializationSettingsAndroid =
        AndroidInitializationSettings('@mipmap/ic_launcher');

    const DarwinInitializationSettings initializationSettingsDarwin =
        DarwinInitializationSettings(
          requestAlertPermission: false,
          requestBadgePermission: false,
          requestSoundPermission: false,
        );

    const InitializationSettings initializationSettings =
        InitializationSettings(
          android: initializationSettingsAndroid,
          iOS: initializationSettingsDarwin,
        );

    await _localNotifications.initialize(
      initializationSettings,
      onDidReceiveNotificationResponse: (NotificationResponse response) {
        _logger.i('🔔 Notification locale cliquée: ${response.payload}');
      },
    );

    _logger.i('✅ Notifications locales initialisées');
  }

  /// Demander les permissions de notification
  Future<void> _requestPermissions() async {
    try {
      // Android
      if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
        final AndroidNotificationChannel channel =
            const AndroidNotificationChannel(
              'fintrace_transactions',
              'Transactions FinTrace',
              description: 'Notifications pour les transactions FinTrace Green',
              importance: Importance.high,
            );

        await _localNotifications
            .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin
            >()
            ?.createNotificationChannel(channel);

        _logger.i('✅ Channel Android créé');
      }

      // Demander les permissions FCM
      NotificationSettings settings = await _firebaseMessaging
          .requestPermission(
            alert: true,
            announcement: false,
            badge: true,
            carPlay: false,
            criticalAlert: false,
            provisional: false,
            sound: true,
          );

      _logger.i('📋 Permissions FCM: ${settings.authorizationStatus}');

      if (settings.authorizationStatus == AuthorizationStatus.authorized) {
        _logger.i('✅ Permissions accordées');
      } else if (settings.authorizationStatus ==
          AuthorizationStatus.provisional) {
        _logger.i('⚠️ Permissions provisionnelles');
      } else {
        _logger.w('❌ Permissions refusées');
      }
    } catch (e) {
      _logger.e('❌ Erreur lors de la demande de permissions: $e');
    }
  }

  /// Capturer et envoyer le FCM token au backend
  Future<void> _captureAndSendToken() async {
    try {
      // Capturer le token FCM
      String? token = await _firebaseMessaging.getToken();

      if (token != null) {
        _fcmToken = token;
        _logger.i('🔑 FCM Token capturé: ${token.substring(0, 20)}...');

        // Envoyer le token au backend
        await _sendTokenToBackend(token);
      } else {
        _logger.w('⚠️ FCM Token null');
      }

      // Écouter les mises à jour du token
      _firebaseMessaging.onTokenRefresh.listen((newToken) async {
        _logger.i('🔄 FCM Token rafraîchi: ${newToken.substring(0, 20)}...');
        _fcmToken = newToken;
        await _sendTokenToBackend(newToken);
      });
    } catch (e) {
      _logger.e('❌ Erreur lors de la capture du token: $e');
    }
  }

  /// Envoyer le FCM token au backend
  Future<void> _sendTokenToBackend(String token) async {
    try {
      // Récupérer le token d'authentification Firebase
      final User? user = FirebaseAuth.instance.currentUser;

      if (user == null) {
        _logger.w(
          '⚠️ Utilisateur non connecté, impossible d\'envoyer le FCM token',
        );
        return;
      }

      // Récupérer le token ID Firebase
      String? idToken = await user.getIdToken();

      if (idToken == null) {
        _logger.w('⚠️ Impossible de récupérer le token ID Firebase');
        return;
      }

      // Envoyer le FCM token au backend avec auth
      final response = await _apiClient.post(
        '/users/fcm-token',
        data: {'fcmToken': token},
        options: Options(headers: {'Authorization': 'Bearer $idToken'}),
      );

      if (response.statusCode == 200) {
        _logger.i('✅ FCM token envoyé au backend avec succès');
      } else {
        _logger.w(
          '⚠️ Erreur lors de l\'envoi du FCM token: ${response.statusCode}',
        );
      }
    } catch (e) {
      _logger.e('❌ Erreur lors de l\'envoi du FCM token au backend: $e');
    }
  }

  /// Configurer les handlers de messages
  void _setupMessageHandlers() {
    // Messages en foreground (app ouverte)
    FirebaseMessaging.onMessage.listen((RemoteMessage message) {
      _logger.i('🔔 Message reçu en foreground');
      _logger.i('  - Titre: ${message.notification?.title}');
      _logger.i('  - Corps: ${message.notification?.body}');
      _logger.i('  - Données: ${message.data}');

      // Afficher la notification locale
      _showLocalNotification(message);
    });

    // Messages en background (app en arrière-plan)
    FirebaseMessaging.onMessageOpenedApp.listen((RemoteMessage message) {
      _logger.i('🔔 Message ouvert depuis background');
      _logger.i('  - Titre: ${message.notification?.title}');
      _logger.i('  - Données: ${message.data}');
    });
  }

  /// Afficher une notification locale (pour foreground)
  Future<void> _showLocalNotification(RemoteMessage message) async {
    if (kIsWeb) return;

    try {
      const AndroidNotificationDetails androidPlatformChannelSpecifics =
          AndroidNotificationDetails(
            'fintrace_transactions',
            'Transactions FinTrace',
            channelDescription:
                'Notifications pour les transactions FinTrace Green',
            importance: Importance.high,
            priority: Priority.high,
            showWhen: true,
            icon: '@mipmap/ic_launcher',
          );

      const DarwinNotificationDetails iOSPlatformChannelSpecifics =
          DarwinNotificationDetails(
            presentAlert: true,
            presentBadge: true,
            presentSound: true,
          );

      const NotificationDetails platformChannelSpecifics = NotificationDetails(
        android: androidPlatformChannelSpecifics,
        iOS: iOSPlatformChannelSpecifics,
      );

      await _localNotifications.show(
        message.hashCode,
        message.notification?.title ?? 'FinTrace Green',
        message.notification?.body ?? 'Nouvelle notification',
        platformChannelSpecifics,
        payload: message.data.toString(),
      );

      _logger.i('✅ Notification locale affichée');
    } catch (e) {
      _logger.e('❌ Erreur lors de l\'affichage de la notification locale: $e');
    }
  }

  /// Obtenir le message initial (lorsque l'app est ouverte depuis une notification)
  Future<RemoteMessage?> getInitialMessage() async {
    try {
      final RemoteMessage? initialMessage = await _firebaseMessaging
          .getInitialMessage();

      if (initialMessage != null) {
        _logger.i('🔔 Message initial reçu');
        _logger.i('  - Titre: ${initialMessage.notification?.title}');
        _logger.i('  - Données: ${initialMessage.data}');
      }

      return initialMessage;
    } catch (e) {
      _logger.e('❌ Erreur lors de la récupération du message initial: $e');
      return null;
    }
  }

  /// Envoyer une notification de test (pour debug)
  Future<void> sendTestNotification() async {
    if (kIsWeb) return;

    try {
      await _localNotifications.show(
        0,
        'Test Notification',
        'Ceci est un test de notification locale',
        const NotificationDetails(
          android: AndroidNotificationDetails(
            'fintrace_transactions',
            'Transactions FinTrace',
            channelDescription:
                'Notifications pour les transactions FinTrace Green',
            importance: Importance.high,
            priority: Priority.high,
          ),
        ),
      );
      _logger.i('✅ Notification de test envoyée');
    } catch (e) {
      _logger.e('❌ Erreur lors de l\'envoi de la notification de test: $e');
    }
  }
}
