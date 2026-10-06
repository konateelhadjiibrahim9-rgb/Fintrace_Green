import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:fin_trace/presentation/providers/firebase_auth_provider.dart';
import 'package:fin_trace/data/services/api_client.dart';
import 'package:device_info_plus/device_info_plus.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'dart:io';

/// État de la session utilisateur
class SessionState {
  final String? sessionId;
  final bool isValid;
  final bool isListening;
  final String? errorMessage;

  const SessionState({
    this.sessionId,
    this.isValid = true,
    this.isListening = false,
    this.errorMessage,
  });

  SessionState copyWith({
    String? sessionId,
    bool? isValid,
    bool? isListening,
    String? errorMessage,
  }) {
    return SessionState(
      sessionId: sessionId ?? this.sessionId,
      isValid: isValid ?? this.isValid,
      isListening: isListening ?? this.isListening,
      errorMessage: errorMessage,
    );
  }
}

/// Notifier pour la gestion des sessions utilisateur
class SessionNotifier extends StateNotifier<SessionState> {
  final ApiClient _apiClient = ApiClient();
  Timer? _activityTimer;
  Timer? _validationTimer;

  SessionNotifier(FirebaseAuth _) : super(const SessionState());

  /// Crée une nouvelle session
  Future<void> createSession(User user) async {
    try {
      final deviceInfo = await _getDeviceInfo();

      final response = await _apiClient.post(
        '/sessions/create',
        data: {'deviceInfo': deviceInfo},
        options: await _apiClient.authenticatedOptions(),
      );
      final responseData = response.data;
      final sessionId = responseData is Map
          ? ((responseData['data'] as Map?)?['sessionId'] as String?)
          : null;
      if (sessionId == null || sessionId.isEmpty) {
        throw StateError(
          'Le backend n\'a pas retourné d\'identifiant de session.',
        );
      }

      state = state.copyWith(sessionId: sessionId, isValid: true);

      // Commencer à écouter les changements de session
      _startSessionValidation(sessionId);

      // Commencer le timer d'activité
      _startActivityTimer(sessionId);
    } catch (e) {
      state = state.copyWith(errorMessage: 'Erreur création session: $e');
    }
  }

  /// Récupère les informations de l'appareil
  Future<Map<String, dynamic>> _getDeviceInfo() async {
    final deviceInfo = DeviceInfoPlugin();
    final packageInfo = await PackageInfo.fromPlatform();

    Map<String, dynamic> info = {
      'platform': Platform.isAndroid ? 'android' : 'ios',
      'deviceType': Platform.isAndroid ? 'mobile' : 'mobile',
      'appVersion': packageInfo.version,
    };

    if (Platform.isAndroid) {
      final androidInfo = await deviceInfo.androidInfo;
      info['deviceName'] = androidInfo.model;
      info['os'] = 'Android ${androidInfo.version.release}';
    } else if (Platform.isIOS) {
      final iosInfo = await deviceInfo.iosInfo;
      info['deviceName'] = iosInfo.model;
      info['os'] = 'iOS ${iosInfo.systemVersion}';
    }

    return info;
  }

  /// Commence à écouter les changements de session
  void _startSessionValidation(String sessionId) {
    _validationTimer?.cancel();
    _validationTimer = Timer.periodic(const Duration(minutes: 5), (_) async {
      try {
        final response = await _apiClient.get(
          '/sessions/$sessionId/validate',
          options: await _apiClient.authenticatedOptions(),
        );
        final data = response.data is Map
            ? (response.data['data'] as Map?)
            : null;
        if (data?['isValid'] != true) _handleSessionInvalidated();
      } catch (e) {
        state = state.copyWith(errorMessage: 'Erreur validation session: $e');
      }
    });
    state = state.copyWith(isListening: true);
  }

  /// Gère l'invalidation de session
  void _handleSessionInvalidated() {
    state = state.copyWith(isValid: false, isListening: false);
    _validationTimer?.cancel();
    _activityTimer?.cancel();
  }

  /// Commence le timer d'activité (mise à jour toutes les 5 minutes)
  void _startActivityTimer(String sessionId) {
    _activityTimer?.cancel();

    _activityTimer = Timer.periodic(const Duration(minutes: 5), (timer) async {
      try {
        await _apiClient.put(
          '/sessions/$sessionId/activity',
          options: await _apiClient.authenticatedOptions(),
        );
      } catch (e) {
        // Ignorer les erreurs de mise à jour d'activité
      }
    });
  }

  /// Met à jour l'activité de la session
  Future<void> updateActivity() async {
    if (state.sessionId == null) return;

    try {
      await _apiClient.put(
        '/sessions/${state.sessionId}/activity',
        options: await _apiClient.authenticatedOptions(),
      );
    } catch (e) {
      // Ignorer les erreurs
    }
  }

  /// Invalide la session actuelle (déconnexion)
  Future<void> invalidateSession() async {
    if (state.sessionId == null) return;

    try {
      await _apiClient.post(
        '/sessions/${state.sessionId}/invalidate',
        options: await _apiClient.authenticatedOptions(),
      );
    } catch (e) {
      // Ignorer les erreurs
    }

    _cleanup();
  }

  /// Nettoie les ressources
  void _cleanup() {
    _validationTimer?.cancel();
    _activityTimer?.cancel();
    state = const SessionState();
  }

  @override
  void dispose() {
    _cleanup();
    super.dispose();
  }
}

/// Provider pour la gestion des sessions
final sessionProvider = StateNotifierProvider<SessionNotifier, SessionState>((
  ref,
) {
  final auth = FirebaseAuth.instance;
  return SessionNotifier(auth);
});

/// Provider qui combine l'auth Firebase et la session
final authWithSessionProvider = Provider<AsyncValue<User?>>((ref) {
  final authState = ref.watch(firebaseAuthProvider);
  final sessionState = ref.watch(sessionProvider);

  // Si la session est invalide, déconnecter l'utilisateur
  if (!sessionState.isValid && sessionState.sessionId != null) {
    // La session a été invalidée (compte supprimé, etc.)
    // Retourner null pour forcer la déconnexion
    return const AsyncValue.data(null);
  }

  return authState;
});
