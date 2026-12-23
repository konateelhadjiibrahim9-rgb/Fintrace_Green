import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:flutter/foundation.dart';
import 'dart:io';

import '../../core/config/firebase_environment.dart';

/// Service de tracking des interactions utilisateurs type PostHog/Amplitude
/// Permet le tracking automatique des clics, navigation, actions, sessions
class AnalyticsTrackingService {
  static FirebaseAnalytics? _analytics;
  static String? _sessionId;
  static String? _userId;
  static DateTime? _sessionStartTime;
  static int _pageViews = 0;
  static int _eventsCount = 0;
  static final List<String> _pages = [];

  /// Initialiser le service d'analytics
  static Future<void> initialize() async {
    if (FirebaseEnvironment.isLocalMode) {
      _analytics = null;
      debugPrint('ℹ️ Analytics désactivées en environnement local');
      return;
    }

    try {
      await FirebaseEnvironment.initialize();
      _analytics = FirebaseAnalytics.instance;

      debugPrint('✅ AnalyticsTrackingService initialisé');
    } catch (e) {
      debugPrint('❌ Erreur initialisation Analytics: $e');
    }
  }

  /// Définir l'ID utilisateur
  static Future<void> setUserId(String userId) async {
    _userId = userId;
    await _analytics?.setUserId(id: userId);
    debugPrint('👤 User ID défini: $userId');
  }

  /// Démarrer une session utilisateur
  static Future<void> startSession(String userId) async {
    _userId = userId;
    _sessionId = 'session_${DateTime.now().millisecondsSinceEpoch}';
    _sessionStartTime = DateTime.now();
    _pageViews = 0;
    _eventsCount = 0;
    _pages.clear();

    await trackEvent('session_start', {
      'session_id': _sessionId,
      'user_id': userId,
      'timestamp': DateTime.now().toIso8601String(),
    });

    debugPrint('🚀 Session démarrée: $_sessionId');
  }

  /// Terminer une session utilisateur
  static Future<void> endSession() async {
    if (_sessionId == null) return;

    final duration = DateTime.now().difference(_sessionStartTime!).inSeconds;

    await trackEvent('session_end', {
      'session_id': _sessionId,
      'user_id': _userId,
      'duration': duration,
      'page_views': _pageViews,
      'events': _eventsCount,
      'pages': _pages,
      'timestamp': DateTime.now().toIso8601String(),
    });

    debugPrint('🏁 Session terminée: $_sessionId (durée: ${duration}s)');
    _sessionId = null;
  }

  /// Tracker un événement générique
  static Future<void> trackEvent(
    String eventName,
    Map<String, dynamic> properties,
  ) async {
    if (_analytics == null) return;

    _eventsCount++;

    // Ajouter les métadonnées système
    final enrichedProperties = await _enrichWithMetadata(properties);
    final analyticsProperties = <String, Object>{
      for (final entry in enrichedProperties.entries)
        if (entry.value != null) entry.key: entry.value!,
    };

    await _analytics?.logEvent(
      name: eventName,
      parameters: analyticsProperties,
    );

    debugPrint('📊 Event tracked: $eventName');
  }

  /// Tracker un clic sur un élément
  static Future<void> trackClick(
    String elementId, {
    String? context,
    Map<String, dynamic>? additionalProperties,
  }) async {
    await trackEvent('click', {
      'element_id': elementId,
      'context': context ?? 'unknown',
      'session_id': _sessionId,
      'page': _pages.isNotEmpty ? _pages.last : 'unknown',
      ...?additionalProperties,
    });
  }

  /// Tracker une vue de page
  static Future<void> trackPageView(
    String pageName, {
    Map<String, dynamic>? properties,
  }) async {
    if (_analytics == null) return;

    _pageViews++;
    _pages.add(pageName);

    await _analytics?.logScreenView(screenName: pageName);

    await trackEvent('page_view', {
      'page_name': pageName,
      'session_id': _sessionId,
      'page_views_in_session': _pageViews,
      ...?properties,
    });

    debugPrint('📄 Page view tracked: $pageName');
  }

  /// Tracker une action utilisateur
  static Future<void> trackAction(
    String actionType, {
    bool success = true,
    String? errorMessage,
    Map<String, dynamic>? additionalProperties,
  }) async {
    await trackEvent('action', {
      'action_type': actionType,
      'status': success ? 'success' : 'failure',
      'error_message': errorMessage,
      'session_id': _sessionId,
      'page': _pages.isNotEmpty ? _pages.last : 'unknown',
      ...?additionalProperties,
    });
  }

  /// Tracker une erreur
  static Future<void> trackError(
    String error, {
    StackTrace? stackTrace,
    String? context,
  }) async {
    await trackEvent('error', {
      'error_message': error,
      'stack_trace': stackTrace?.toString(),
      'context': context,
      'session_id': _sessionId,
      'page': _pages.isNotEmpty ? _pages.last : 'unknown',
    });

    debugPrint('❌ Error tracked: $error');
  }

  /// Tracker une métrique de performance
  static Future<void> trackPerformance(
    String metricName,
    double value, {
    String? unit,
  }) async {
    await trackEvent('performance', {
      'metric_name': metricName,
      'value': value,
      'unit': unit ?? 'ms',
      'session_id': _sessionId,
      'page': _pages.isNotEmpty ? _pages.last : 'unknown',
    });

    debugPrint('⚡ Performance tracked: $metricName = $value$unit');
  }

  /// Tracker un scroll
  static Future<void> trackScroll(
    String pageName,
    double scrollPosition, {
    double? maxScroll,
  }) async {
    await trackEvent('scroll', {
      'page_name': pageName,
      'scroll_position': scrollPosition,
      'max_scroll': maxScroll,
      'scroll_percentage': maxScroll != null
          ? (scrollPosition / maxScroll * 100)
          : null,
      'session_id': _sessionId,
    });
  }

  /// Tracker une recherche
  static Future<void> trackSearch(String query, {int? resultCount}) async {
    await trackEvent('search', {
      'query': query,
      'result_count': resultCount,
      'session_id': _sessionId,
      'page': _pages.isNotEmpty ? _pages.last : 'unknown',
    });
  }

  /// Tracker un formulaire
  static Future<void> trackFormSubmit(
    String formName, {
    bool success = true,
    Map<String, dynamic>? fields,
  }) async {
    await trackEvent('form_submit', {
      'form_name': formName,
      'status': success ? 'success' : 'failure',
      'fields': fields,
      'session_id': _sessionId,
      'page': _pages.isNotEmpty ? _pages.last : 'unknown',
    });
  }

  /// Tracker une transaction
  static Future<void> trackTransaction(
    String transactionId,
    double amount, {
    String? currency,
    String? category,
  }) async {
    await _analytics?.logPurchase(
      transactionId: transactionId,
      value: amount,
      currency: currency ?? 'XOF',
    );

    await trackEvent('transaction', {
      'transaction_id': transactionId,
      'amount': amount,
      'currency': currency ?? 'XOF',
      'category': category,
      'session_id': _sessionId,
    });
  }

  /// Enrichir les propriétés avec les métadonnées système
  static Future<Map<String, dynamic>> _enrichWithMetadata(
    Map<String, dynamic> properties,
  ) async {
    final enriched = Map<String, dynamic>.from(properties);

    try {
      // Informations système de base
      enriched['platform'] = Platform.isAndroid
          ? 'Android'
          : (Platform.isIOS ? 'iOS' : 'Web');
      enriched['timestamp'] = DateTime.now().toIso8601String();
      enriched['user_id'] = _userId;
      enriched['session_id'] = _sessionId;
    } catch (e) {
      debugPrint('⚠️ Erreur enrichissement métadonnées: $e');
    }

    return enriched;
  }

  /// Obtenir les statistiques de session actuelle
  static Map<String, dynamic> getSessionStats() {
    return {
      'session_id': _sessionId,
      'user_id': _userId,
      'duration': _sessionStartTime != null
          ? DateTime.now().difference(_sessionStartTime!).inSeconds
          : 0,
      'page_views': _pageViews,
      'events': _eventsCount,
      'pages': _pages,
    };
  }

  /// Réinitialiser le service (pour les tests)
  static void reset() {
    _sessionId = null;
    _userId = null;
    _sessionStartTime = null;
    _pageViews = 0;
    _eventsCount = 0;
    _pages.clear();
  }
}
