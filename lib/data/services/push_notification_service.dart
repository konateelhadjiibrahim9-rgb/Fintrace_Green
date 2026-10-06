import '../../core/utils/app_logger.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

/// Service de gestion des notifications push Firebase Cloud Messaging
/// Gère l'enregistrement, la réception et le traitement des notifications
class PushNotificationService {
  static final PushNotificationService _instance =
      PushNotificationService._internal();
  factory PushNotificationService() => _instance;
  PushNotificationService._internal();

  final FirebaseMessaging _messaging = FirebaseMessaging.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  String? _fcmToken;
  String? get fcmToken => _fcmToken;

  /// Initialise le service de notifications push
  Future<void> initialize() async {
    try {
      AppLogger.info('🔔 Initialisation service notifications push');

      // Demander la permission de notification
      await _requestPermission();

      // Enregistrer le token FCM
      await _registerToken();

      // Écouter les notifications en premier plan
      FirebaseMessaging.onMessage.listen(_handleForegroundMessage);

      // Écouter les notifications lorsque l'app est en arrière-plan mais ouverte
      FirebaseMessaging.onMessageOpenedApp.listen(
        _handleBackgroundMessageOpened,
      );

      AppLogger.info('✅ Service notifications push initialisé');
    } catch (e) {
      AppLogger.error('❌ Erreur initialisation notifications push: $e');
    }
  }

  /// Demande la permission de notification à l'utilisateur
  Future<void> _requestPermission() async {
    try {
      final settings = await _messaging.requestPermission(
        alert: true,
        announcement: false,
        badge: true,
        carPlay: false,
        criticalAlert: false,
        provisional: false,
        sound: true,
      );

      AppLogger.info(
        '📱 Permission notification: ${settings.authorizationStatus}',
      );

      if (settings.authorizationStatus == AuthorizationStatus.authorized) {
        AppLogger.info('✅ Permission notification accordée');
      } else if (settings.authorizationStatus ==
          AuthorizationStatus.provisional) {
        AppLogger.info('⚠️ Permission notification provisoire');
      } else {
        AppLogger.warning('❌ Permission notification refusée');
      }
    } catch (e) {
      AppLogger.error('❌ Erreur demande permission: $e');
    }
  }

  /// Enregistre le token FCM et le stocke dans Firestore
  Future<void> _registerToken() async {
    try {
      // Récupérer le token FCM
      _fcmToken = await _messaging.getToken();

      if (_fcmToken == null) {
        AppLogger.error('❌ Token FCM null');
        return;
      }

      AppLogger.info('🔑 Token FCM: $_fcmToken');

      // Stocker le token dans Firestore pour l'utilisateur connecté
      final currentUser = _auth.currentUser;
      if (currentUser != null) {
        await _firestore.collection('users').doc(currentUser.uid).update({
          'fcmToken': _fcmToken,
          'fcmTokenUpdatedAt': FieldValue.serverTimestamp(),
        });

        AppLogger.info('✅ Token FCM stocké dans Firestore');
      }

      // Écouter les changements de token
      _messaging.onTokenRefresh.listen((newToken) async {
        AppLogger.info('🔄 Token FCM rafraîchi: $newToken');
        _fcmToken = newToken;

        final currentUser = _auth.currentUser;
        if (currentUser != null) {
          await _firestore.collection('users').doc(currentUser.uid).update({
            'fcmToken': newToken,
            'fcmTokenUpdatedAt': FieldValue.serverTimestamp(),
          });
        }
      });
    } catch (e) {
      AppLogger.error('❌ Erreur enregistrement token: $e');
    }
  }

  /// Gère les notifications reçues lorsque l'app est en premier plan
  void _handleForegroundMessage(RemoteMessage message) {
    AppLogger.info('📨 Notification reçue en premier plan');
    AppLogger.info('   - Titre: ${message.notification?.title}');
    AppLogger.info('   - Corps: ${message.notification?.body}');
    AppLogger.info('   - Data: ${message.data}');

    // TODO: Afficher une notification locale en premier plan
    // Utiliser flutter_local_notifications pour afficher
  }

  /// Gère les notifications ouvertes depuis l'arrière-plan
  void _handleBackgroundMessageOpened(RemoteMessage message) {
    AppLogger.info('📨 Notification ouverte depuis arrière-plan');
    AppLogger.info('   - Titre: ${message.notification?.title}');
    AppLogger.info('   - Corps: ${message.notification?.body}');
    AppLogger.info('   - Data: ${message.data}');

    // TODO: Naviguer vers l'écran approprié selon le type de notification
    _navigateBasedOnNotificationType(message.data);
  }

  /// Navigue vers l'écran approprié selon le type de notification
  void _navigateBasedOnNotificationType(Map<String, dynamic> data) {
    final type = data['type'] as String?;

    switch (type) {
      case 'budget_alert':
        // Naviguer vers écran budget
        AppLogger.info('🧭 Navigation vers Budget');
        break;
      case 'payment_confirmed':
        // Naviguer vers écran abonnement
        AppLogger.info('🧭 Navigation vers Abonnement');
        break;
      case 'esg_advice':
        // Naviguer vers écran ESG
        AppLogger.info('🧭 Navigation vers ESG');
        break;
      case 'payment_reminder':
        // Naviguer vers écran paiement
        AppLogger.info('🧭 Navigation vers Paiement');
        break;
      default:
        AppLogger.info('🧭 Navigation vers Dashboard');
    }
  }

  /// Récupère le token FCM actuel
  Future<String?> getToken() async {
    try {
      _fcmToken = await _messaging.getToken();
      return _fcmToken;
    } catch (e) {
      AppLogger.error('❌ Erreur récupération token: $e');
      return null;
    }
  }

  /// Supprime le token FCM (logout)
  Future<void> unregisterToken() async {
    try {
      await _messaging.deleteToken();
      _fcmToken = null;

      final currentUser = _auth.currentUser;
      if (currentUser != null) {
        await _firestore.collection('users').doc(currentUser.uid).update({
          'fcmToken': FieldValue.delete(),
        });
      }

      AppLogger.info('✅ Token FCM supprimé');
    } catch (e) {
      AppLogger.error('❌ Erreur suppression token: $e');
    }
  }

  /// S'abonne à un topic spécifique
  Future<void> subscribeToTopic(String topic) async {
    try {
      await _messaging.subscribeToTopic(topic);
      AppLogger.info('✅ Abonné au topic: $topic');
    } catch (e) {
      AppLogger.error('❌ Erreur abonnement topic: $e');
    }
  }

  /// Se désabonne d'un topic spécifique
  Future<void> unsubscribeFromTopic(String topic) async {
    try {
      await _messaging.unsubscribeFromTopic(topic);
      AppLogger.info('✅ Désabonné du topic: $topic');
    } catch (e) {
      AppLogger.error('❌ Erreur désabonnement topic: $e');
    }
  }
}
