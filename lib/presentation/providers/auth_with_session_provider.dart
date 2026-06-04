import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:fin_trace/core/utils/app_logger.dart';
import 'package:fin_trace/presentation/providers/firebase_auth_provider.dart';
import 'package:fin_trace/presentation/providers/session_provider.dart';

/// Provider combiné qui gère l'authentification et les sessions
/// Crée automatiquement une session lors du login
/// Invalide automatiquement la session lors du logout
/// Écoute les invalidations de session et déconnecte automatiquement
class AuthWithSessionNotifier extends StateNotifier<AsyncValue<User?>> {
  final Ref _ref;

  AuthWithSessionNotifier(this._ref) : super(const AsyncValue.loading()) {
    _init();
  }

  Future<void> _init() async {
    // Écouter les changements d'auth Firebase
    _ref.listen(firebaseAuthProvider, (previous, next) {
      _handleAuthChange(previous, next);
    });

    // Écouter les invalidations de session
    _ref.listen(sessionProvider, (previous, next) {
      _handleSessionChange(previous, next);
    });

    // Initialiser avec l'état actuel
    final currentAuth = _ref.read(firebaseAuthProvider);
    state = currentAuth;
  }

  void _handleAuthChange(AsyncValue<User?>? previous, AsyncValue<User?> next) {
    state = next;

    // Si l'utilisateur vient de se connecter, créer une session
    if (previous?.value == null && next.value != null) {
      _createSessionForUser(next.value!);
    }

    // Si l'utilisateur vient de se déconnecter, invalider la session
    if (previous?.value != null && next.value == null) {
      _invalidateCurrentSession();
    }
  }

  void _handleSessionChange(SessionState? previous, SessionState next) {
    // Si la session est invalide, déconnecter l'utilisateur
    if (!next.isValid && next.sessionId != null) {
      _forceLogout();
    }
  }

  Future<void> _createSessionForUser(User user) async {
    try {
      await _ref.read(sessionProvider.notifier).createSession(user);
    } catch (e) {
      // Ne pas bloquer le login si la création de session échoue
      // Logger l'erreur pour debugging
      AppLogger.error('Erreur création session: $e');
    }
  }

  Future<void> _invalidateCurrentSession() async {
    try {
      await _ref.read(sessionProvider.notifier).invalidateSession();
    } catch (e) {
      // Ignorer les erreurs d'invalidation
    }
  }

  Future<void> _forceLogout() async {
    try {
      await _ref.read(firebaseAuthProvider.notifier).logout();
    } catch (e) {
      // Ignorer les erreurs
    }
  }

  Future<void> login({required String email, required String password}) async {
    await _ref
        .read(firebaseAuthProvider.notifier)
        .login(email: email, password: password);
  }

  Future<void> logout() async {
    await _ref.read(firebaseAuthProvider.notifier).logout();
  }

  Future<void> signUp({
    required String email,
    required String password,
    required String fullName,
  }) async {
    await _ref
        .read(firebaseAuthProvider.notifier)
        .signUp(email: email, password: password, fullName: fullName);
  }
}

/// Provider principal pour l'authentification avec gestion de session
final authWithSessionProvider =
    StateNotifierProvider<AuthWithSessionNotifier, AsyncValue<User?>>((ref) {
      return AuthWithSessionNotifier(ref);
    });
