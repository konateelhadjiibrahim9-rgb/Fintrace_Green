import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:fin_trace/data/services/firebase_service.dart';

// Firebase Service Provider
final firebaseServiceProvider = Provider((ref) => FirebaseService());

// Auth State Provider
final authStateProvider = StreamProvider((ref) {
  final firebaseService = ref.watch(firebaseServiceProvider);
  return firebaseService.authStateChanges();
});

// Current User Provider
final currentUserFirebaseProvider = Provider((ref) {
  final firebaseService = ref.watch(firebaseServiceProvider);
  return firebaseService.getCurrentUser();
});

// Auth Notifier
final firebaseAuthProvider =
    StateNotifierProvider<FirebaseAuthNotifier, AsyncValue<User?>>((ref) {
      final firebaseService = ref.watch(firebaseServiceProvider);
      return FirebaseAuthNotifier(firebaseService);
    });

class FirebaseAuthNotifier extends StateNotifier<AsyncValue<User?>> {
  final FirebaseService _firebaseService;

  FirebaseAuthNotifier(this._firebaseService)
    : super(const AsyncValue.loading()) {
    _init();
  }

  Future<void> _init() async {
    try {
      // Attendre que Firebase soit complètement prêt
      await Future.delayed(const Duration(milliseconds: 500));

      // Vérifier l'utilisateur actuel
      final currentUser = _firebaseService.getCurrentUser();
      state = AsyncValue.data(currentUser);
    } on FirebaseException catch (e, st) {
      // Gestion spécifique des erreurs réseau Firebase
      final errorMsg = _getNetworkErrorMessage(e);
      state = AsyncValue.error(errorMsg, st);
    } catch (e) {
      // En cas d'erreur, retourner null (pas d'utilisateur)
      state = const AsyncValue.data(null);
    }
  }

  String _getNetworkErrorMessage(FirebaseException e) {
    switch (e.code) {
      case 'network-request-failed':
        return 'Impossible de se connecter à Internet. Vérifiez votre connexion et réessayez.';
      case 'unavailable':
        return 'Le service est temporairement indisponible. Veuillez réessayer plus tard.';
      case 'deadline-exceeded':
        return 'La connexion a expiré. Vérifiez votre connexion Internet.';
      default:
        return 'Erreur de connexion : ${e.message}';
    }
  }

  Future<void> signUp({
    required String email,
    required String password,
    required String fullName,
  }) async {
    state = const AsyncValue.loading();
    try {
      final credential = await _firebaseService.signUpWithEmail(
        email: email,
        password: password,
      );

      // Créer un document utilisateur dans Firestore avec statut de vérification
      await _firebaseService.createUser(
        uid: credential.user!.uid,
        userData: {
          'email': email,
          'fullName': fullName,
          'profileImage': null,
          'phoneNumber': null,
          // Champs de vérification OTP
          'emailVerified': false,
          'phoneVerified': false,
          'verificationStatus': 'pending', // pending, verified
        },
      );

      state = AsyncValue.data(credential.user);
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }

  Future<void> login({required String email, required String password}) async {
    state = const AsyncValue.loading();
    try {
      final credential = await _firebaseService.loginWithEmail(
        email: email,
        password: password,
      );

      // Créer une session après login réussi
      if (credential.user != null) {
        // Note: La session sera créée par le provider d'écoute
        // car nous avons besoin du ref pour accéder au sessionProvider
      }

      state = AsyncValue.data(credential.user);
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }

  Future<void> logout() async {
    try {
      // Invalider la session avant déconnexion
      // Note: Cela nécessite d'accéder au sessionProvider via ref
      await _firebaseService.logout();
      state = const AsyncValue.data(null);
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }

  Future<void> resetPassword({required String email}) async {
    try {
      await _firebaseService.resetPassword(email: email);
    } catch (e) {
      rethrow;
    }
  }
}
