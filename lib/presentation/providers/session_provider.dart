import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:fin_trace/presentation/providers/firebase_auth_provider.dart';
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
  final FirebaseFirestore _firestore;
  StreamSubscription<DocumentSnapshot>? _sessionSubscription;
  Timer? _activityTimer;

  SessionNotifier(FirebaseAuth _, this._firestore)
    : super(const SessionState());

  /// Crée une nouvelle session
  Future<void> createSession(User user) async {
    try {
      final deviceInfo = await _getDeviceInfo();

      final sessionId =
          '${user.uid}_${DateTime.now().millisecondsSinceEpoch}_${_generateRandomId()}';

      final sessionData = {
        'sessionId': sessionId,
        'userId': user.uid,
        'deviceInfo': deviceInfo,
        'isActive': true,
        'isValid': true,
        'createdAt': FieldValue.serverTimestamp(),
        'lastActivityAt': FieldValue.serverTimestamp(),
        'expiresAt': DateTime.now()
            .add(const Duration(days: 30))
            .toIso8601String(),
      };

      await _firestore
          .collection('userSessions')
          .doc(sessionId)
          .set(sessionData);

      state = state.copyWith(sessionId: sessionId, isValid: true);

      // Commencer à écouter les changements de session
      _startSessionListener(user.uid, sessionId);

      // Commencer le timer d'activité
      _startActivityTimer(sessionId);
    } catch (e) {
      state = state.copyWith(errorMessage: 'Erreur création session: $e');
    }
  }

  /// Génère un ID aléatoire
  String _generateRandomId() {
    return DateTime.now().millisecondsSinceEpoch.toString().substring(8);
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
  void _startSessionListener(String userId, String sessionId) {
    _sessionSubscription?.cancel();

    _sessionSubscription = _firestore
        .collection('userSessions')
        .doc(sessionId)
        .snapshots()
        .listen(
          (snapshot) {
            if (!snapshot.exists) {
              // Session supprimée
              _handleSessionInvalidated();
              return;
            }

            final data = snapshot.data();
            if (data != null) {
              final isValid = data['isValid'] as bool? ?? true;
              final isActive = data['isActive'] as bool? ?? true;

              if (!isValid || !isActive) {
                // Session invalidée
                _handleSessionInvalidated();
              }
            }
          },
          onError: (error) {
            state = state.copyWith(
              errorMessage: 'Erreur écoute session: $error',
            );
          },
        );

    state = state.copyWith(isListening: true);
  }

  /// Gère l'invalidation de session
  void _handleSessionInvalidated() {
    state = state.copyWith(isValid: false, isListening: false);
    _sessionSubscription?.cancel();
    _activityTimer?.cancel();
  }

  /// Commence le timer d'activité (mise à jour toutes les 5 minutes)
  void _startActivityTimer(String sessionId) {
    _activityTimer?.cancel();

    _activityTimer = Timer.periodic(const Duration(minutes: 5), (timer) async {
      try {
        await _firestore.collection('userSessions').doc(sessionId).update({
          'lastActivityAt': FieldValue.serverTimestamp(),
        });
      } catch (e) {
        // Ignorer les erreurs de mise à jour d'activité
      }
    });
  }

  /// Met à jour l'activité de la session
  Future<void> updateActivity() async {
    if (state.sessionId == null) return;

    try {
      await _firestore.collection('userSessions').doc(state.sessionId).update({
        'lastActivityAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      // Ignorer les erreurs
    }
  }

  /// Invalide la session actuelle (déconnexion)
  Future<void> invalidateSession() async {
    if (state.sessionId == null) return;

    try {
      await _firestore.collection('userSessions').doc(state.sessionId).update({
        'isValid': false,
        'isActive': false,
        'invalidatedAt': FieldValue.serverTimestamp(),
        'invalidationReason': 'user_logout',
      });
    } catch (e) {
      // Ignorer les erreurs
    }

    _cleanup();
  }

  /// Nettoie les ressources
  void _cleanup() {
    _sessionSubscription?.cancel();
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
  final firestore = FirebaseFirestore.instance;
  return SessionNotifier(auth, firestore);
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
