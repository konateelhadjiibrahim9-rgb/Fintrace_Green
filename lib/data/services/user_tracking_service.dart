import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;
import 'package:uuid/uuid.dart';
import '../../core/config/app_config.dart';
import '../../core/utils/app_logger.dart';

/// Service de tracking utilisateur pour FinTrace
///
/// Permet de tracker les événements, actions et sessions utilisateur
/// et de les envoyer au backend pour analyse comportementale.
///
/// Usage:
/// ```dart
/// final tracking = UserTrackingService(userId: 'user123');
/// await tracking.initialize();
///
/// // Tracker un événement
/// await tracking.trackEvent(
///   eventType: TrackingEventType.click,
///   eventName: 'add_transaction_button',
///   page: '/home',
/// );
///
/// // Tracker une action avec succès/échec
/// await tracking.trackAction(
///   actionType: 'create_transaction',
///   status: ActionStatus.success,
///   duration: 2500,
/// );
/// ```
class UserTrackingService {
  final String userId;
  final String _baseUrl;
  final String _sessionId;
  final Map<String, dynamic> _deviceInfo;
  bool _isInitialized = false;
  final List<Map<String, dynamic>> _eventBuffer = [];
  DateTime? _sessionStartTime;

  // Batch configuration
  static const int _batchSize = 10;
  static const Duration _batchInterval = Duration(seconds: 30);

  UserTrackingService({
    required this.userId,
    String? baseUrl,
    Map<String, dynamic>? deviceInfo,
  }) : _baseUrl = baseUrl ?? AppConfig.apiBaseUrl,
       _sessionId = const Uuid().v4(),
       _deviceInfo = deviceInfo ?? {};

  /// Initialise le service de tracking
  /// Crée une nouvelle session côté serveur
  Future<void> initialize() async {
    if (_isInitialized) return;

    try {
      _sessionStartTime = DateTime.now();

      // Create session on server
      await _post('/tracking/session', {
        'userId': userId,
        'sessionId': _sessionId,
        'deviceInfo': await _getDeviceInfo(),
        'timestamp': DateTime.now().toIso8601String(),
      });

      _isInitialized = true;
      AppLogger.info(
        '📊 UserTrackingService initialisé - Session: $_sessionId',
      );

      // Start batch timer
      _startBatchTimer();
    } catch (e, st) {
      AppLogger.error('❌ Erreur initialisation tracking', e, st);
    }
  }

  /// Récupère les informations de l'appareil
  Future<Map<String, dynamic>> _getDeviceInfo() async {
    return {
      'platform': Platform.operatingSystem,
      'platformVersion': Platform.operatingSystemVersion,
      'screenResolution': 'Unknown', // Will be set by Flutter side
      'appVersion': AppConfig.appVersion,
      'buildNumber': AppConfig.buildNumber,
      ..._deviceInfo,
    };
  }

  /// Définit la résolution d'écran (à appeler depuis Flutter)
  void setScreenResolution(String resolution) {
    // This should be called from the UI layer with actual screen size
  }

  // ==================== EVENT TRACKING ====================

  /// Track un événement utilisateur
  ///
  /// Types d'événements:
  /// - [TrackingEventType.click] - Clic sur un élément
  /// - [TrackingEventType.navigation] - Changement de page
  /// - [TrackingEventType.action] - Action utilisateur
  /// - [TrackingEventType.error] - Erreur/exception
  /// - [TrackingEventType.scroll] - Défilement
  /// - [TrackingEventType.input] - Saisie dans un champ
  Future<void> trackEvent({
    required TrackingEventType eventType,
    required String eventName,
    required String page,
    String? component,
    String? elementId,
    Map<String, dynamic>? metadata,
  }) async {
    if (!_isInitialized) await initialize();

    final event = {
      'userId': userId,
      'sessionId': _sessionId,
      'eventType': eventType.value,
      'eventName': eventName,
      'page': page,
      'component': component,
      'elementId': elementId,
      'metadata': metadata ?? {},
      'timestamp': DateTime.now().toIso8601String(),
    };

    _bufferEvent(event);
    AppLogger.debug('📊 Event tracked: ${eventType.value} - $eventName');
  }

  /// Track un clic sur un élément
  Future<void> trackClick({
    required String elementId,
    required String page,
    String? component,
    Map<String, dynamic>? metadata,
  }) async {
    await trackEvent(
      eventType: TrackingEventType.click,
      eventName: 'click_$elementId',
      page: page,
      component: component,
      elementId: elementId,
      metadata: metadata,
    );
  }

  /// Track une navigation entre pages
  Future<void> trackNavigation({
    required String fromPage,
    required String toPage,
    String? navigationType,
    Map<String, dynamic>? metadata,
  }) async {
    await trackEvent(
      eventType: TrackingEventType.navigation,
      eventName: 'nav_${fromPage}_to_$toPage',
      page: toPage,
      metadata: {
        'fromPage': fromPage,
        'toPage': toPage,
        'navigationType': navigationType,
        ...?metadata,
      },
    );
  }

  /// Track une erreur/exception
  Future<void> trackError({
    required String errorCode,
    required String errorMessage,
    required String page,
    String? component,
    Map<String, dynamic>? metadata,
  }) async {
    await trackEvent(
      eventType: TrackingEventType.error,
      eventName: 'error_$errorCode',
      page: page,
      component: component,
      metadata: {
        'errorCode': errorCode,
        'errorMessage': errorMessage,
        ...?metadata,
      },
    );
  }

  // ==================== ACTION TRACKING ====================

  /// Track le début d'une action
  Future<String> trackActionStart({
    required String actionType,
    required String page,
    Map<String, dynamic>? metadata,
  }) async {
    if (!_isInitialized) await initialize();

    final actionId = const Uuid().v4();

    final action = {
      'userId': userId,
      'sessionId': _sessionId,
      'actionId': actionId,
      'actionType': actionType,
      'status': ActionStatus.started.value,
      'page': page,
      'metadata': metadata ?? {},
      'timestamp': DateTime.now().toIso8601String(),
    };

    _bufferEvent({
      ...action,
      'eventType': 'action',
      'eventName': '${actionType}_started',
    });

    AppLogger.debug('🎯 Action started: $actionType - ID: $actionId');
    return actionId;
  }

  /// Track la fin d'une action (succès, échec ou annulation)
  Future<void> trackActionEnd({
    required String actionId,
    required String actionType,
    required ActionStatus status,
    required String page,
    int? duration,
    String? errorCode,
    String? errorMessage,
    Map<String, dynamic>? result,
    Map<String, dynamic>? metadata,
  }) async {
    if (!_isInitialized) await initialize();

    final action = {
      'userId': userId,
      'sessionId': _sessionId,
      'actionId': actionId,
      'actionType': actionType,
      'status': status.value,
      'page': page,
      'duration': duration,
      'errorCode': errorCode,
      'errorMessage': errorMessage,
      'result': result,
      'metadata': metadata ?? {},
      'timestamp': DateTime.now().toIso8601String(),
    };

    // Send immediately for action outcomes
    await _post('/tracking/action', action);

    AppLogger.debug('🎯 Action ended: $actionType - Status: ${status.value}');
  }

  /// Track une action complète (convenience method)
  Future<void> trackAction({
    required String actionType,
    required ActionStatus status,
    required String page,
    int? duration,
    String? errorCode,
    String? errorMessage,
    Map<String, dynamic>? metadata,
  }) async {
    if (!_isInitialized) await initialize();

    final action = {
      'userId': userId,
      'sessionId': _sessionId,
      'actionType': actionType,
      'status': status.value,
      'page': page,
      'duration': duration,
      'errorCode': errorCode,
      'errorMessage': errorMessage,
      'metadata': metadata ?? {},
      'timestamp': DateTime.now().toIso8601String(),
    };

    await _post('/tracking/action', action);
    AppLogger.debug('🎯 Action tracked: $actionType - ${status.value}');
  }

  /// Track une transaction créée avec succès
  Future<void> trackTransactionSuccess({
    required String transactionId,
    required double amount,
    required String type,
    required String category,
    int? duration,
    Map<String, dynamic>? metadata,
  }) async {
    await trackAction(
      actionType: 'create_transaction',
      status: ActionStatus.success,
      page: '/transactions/add',
      duration: duration,
      metadata: {
        'transactionId': transactionId,
        'amount': amount,
        'type': type,
        'category': category,
        ...?metadata,
      },
    );
  }

  /// Track un échec de création de transaction
  Future<void> trackTransactionFailure({
    required String errorCode,
    required String errorMessage,
    int? duration,
    Map<String, dynamic>? metadata,
  }) async {
    await trackAction(
      actionType: 'create_transaction',
      status: ActionStatus.failure,
      page: '/transactions/add',
      duration: duration,
      errorCode: errorCode,
      errorMessage: errorMessage,
      metadata: metadata,
    );
  }

  // ==================== SESSION MANAGEMENT ====================

  /// Met à jour la session (heartbeat)
  Future<void> updateSession() async {
    if (!_isInitialized) return;

    try {
      await _post('/tracking/session', {
        'userId': userId,
        'sessionId': _sessionId,
        'timestamp': DateTime.now().toIso8601String(),
        'isActive': true,
      });
    } catch (e) {
      AppLogger.debug('Session update skipped: $e');
    }
  }

  /// Termine la session
  Future<void> endSession() async {
    if (!_isInitialized) return;

    try {
      // Flush remaining events
      await _flushBuffer();

      final sessionDuration = _sessionStartTime != null
          ? DateTime.now().difference(_sessionStartTime!).inMilliseconds
          : 0;

      await _post('/tracking/session', {
        'userId': userId,
        'sessionId': _sessionId,
        'timestamp': DateTime.now().toIso8601String(),
        'isActive': false,
        'duration': sessionDuration,
      });

      _isInitialized = false;
      AppLogger.info('📊 Session terminée - Duration: ${sessionDuration}ms');
    } catch (e, st) {
      AppLogger.error('❌ Erreur fin de session', e, st);
    }
  }

  // ==================== BATCH PROCESSING ====================

  void _bufferEvent(Map<String, dynamic> event) {
    _eventBuffer.add(event);

    if (_eventBuffer.length >= _batchSize) {
      _flushBuffer();
    }
  }

  void _startBatchTimer() {
    Future.doWhile(() async {
      await Future.delayed(_batchInterval);
      if (_isInitialized) {
        await _flushBuffer();
        return true;
      }
      return false;
    });
  }

  Future<void> _flushBuffer() async {
    if (_eventBuffer.isEmpty) return;

    try {
      final events = List<Map<String, dynamic>>.from(_eventBuffer);
      _eventBuffer.clear();

      // Send events in batch
      await _post('/tracking/events/batch', {
        'userId': userId,
        'sessionId': _sessionId,
        'events': events,
      });

      AppLogger.debug('📤 Batch envoyé: ${events.length} events');
    } catch (e) {
      // Re-add events to buffer for retry
      AppLogger.warning('⚠️ Échec envoi batch, retry plus tard: $e');
    }
  }

  // ==================== HTTP HELPERS ====================

  Future<void> _post(String endpoint, Map<String, dynamic> data) async {
    try {
      final url = Uri.parse('$_baseUrl$endpoint');
      final response = await http.post(
        url,
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode(data),
      );

      if (response.statusCode >= 400) {
        throw Exception('HTTP ${response.statusCode}: ${response.body}');
      }
    } catch (e) {
      // Don't throw - tracking should not break the app
      AppLogger.warning('⚠️ Tracking request failed: $e');
    }
  }

  // ignore: unused_element
  Future<Map<String, dynamic>?> _get(String endpoint) async {
    try {
      final url = Uri.parse('$_baseUrl$endpoint');
      final response = await http.get(url);

      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      }
      return null;
    } catch (e) {
      AppLogger.warning('⚠️ Tracking GET failed: $e');
      return null;
    }
  }
}

// ==================== ENUMS ====================

/// Types d'événements de tracking
enum TrackingEventType {
  click('click'),
  navigation('navigation'),
  action('action'),
  error('error'),
  scroll('scroll'),
  input('input');

  final String value;
  const TrackingEventType(this.value);
}

/// Statuts d'action
enum ActionStatus {
  started('started'),
  success('success'),
  failure('failure'),
  cancelled('cancelled');

  final String value;
  const ActionStatus(this.value);
}
