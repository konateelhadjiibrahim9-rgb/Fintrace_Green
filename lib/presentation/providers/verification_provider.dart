import 'dart:convert';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;
import '../../core/config/app_config.dart';

/// En-têtes d'une requête authentifiée vers le backend.
///
/// Les routes de vérification exigent le jeton Firebase de l'utilisateur
/// connecté : le serveur déduit l'identité du jeton, pas du corps de la requête.
Future<Map<String, String>> _authHeaders() async {
  final token = await FirebaseAuth.instance.currentUser?.getIdToken();
  return {
    'Content-Type': 'application/json',
    if (token != null) 'Authorization': 'Bearer $token',
  };
}

/// État de la vérification
class VerificationState {
  final String? sessionId;
  final String? method;
  final String? maskedContact;
  final DateTime? expiresAt;
  final bool isLoading;
  final String? error;
  final bool isVerified;
  final int? remainingAttempts;

  const VerificationState({
    this.sessionId,
    this.method,
    this.maskedContact,
    this.expiresAt,
    this.isLoading = false,
    this.error,
    this.isVerified = false,
    this.remainingAttempts,
  });

  VerificationState copyWith({
    String? sessionId,
    String? method,
    String? maskedContact,
    DateTime? expiresAt,
    bool? isLoading,
    String? error,
    bool? isVerified,
    int? remainingAttempts,
  }) {
    return VerificationState(
      sessionId: sessionId ?? this.sessionId,
      method: method ?? this.method,
      maskedContact: maskedContact ?? this.maskedContact,
      expiresAt: expiresAt ?? this.expiresAt,
      isLoading: isLoading ?? this.isLoading,
      error: error,
      isVerified: isVerified ?? this.isVerified,
      remainingAttempts: remainingAttempts ?? this.remainingAttempts,
    );
  }

  bool get isExpired {
    if (expiresAt == null) return false;
    return DateTime.now().isAfter(expiresAt!);
  }

  int get remainingSeconds {
    if (expiresAt == null) return 0;
    final diff = expiresAt!.difference(DateTime.now());
    return diff.inSeconds > 0 ? diff.inSeconds : 0;
  }
}

/// Résultat d'une opération de vérification
class VerificationResult {
  final bool success;
  final String message;
  final Map<String, dynamic>? data;

  const VerificationResult({
    required this.success,
    required this.message,
    this.data,
  });
}

/// Provider de vérification OTP
final verificationProvider =
    StateNotifierProvider<VerificationNotifier, VerificationState>((ref) {
      return VerificationNotifier();
    });

/// Notifier pour la gestion de la vérification
class VerificationNotifier extends StateNotifier<VerificationState> {
  VerificationNotifier() : super(const VerificationState());

  /// Envoie un code OTP
  Future<VerificationResult> sendOTP({
    required String userId,
    required String method,
    required String contact,
    String? fullName,
  }) async {
    state = state.copyWith(isLoading: true, error: null);

    try {
      final response = await http.post(
        Uri.parse('${AppConfig.apiBaseUrl}/verification/send-otp'),
        headers: await _authHeaders(),
        body: jsonEncode({
          'userId': userId,
          'method': method,
          'contact': contact,
          'fullName': fullName,
        }),
      );

      final data = jsonDecode(response.body);

      if (response.statusCode == 200 && data['success'] == true) {
        final responseData = data['data'];

        // Vérifier si déjà vérifié
        if (data['alreadyVerified'] == true) {
          state = state.copyWith(isLoading: false, isVerified: true);
          return VerificationResult(
            success: true,
            message: data['message'] ?? 'Déjà vérifié',
          );
        }

        state = state.copyWith(
          isLoading: false,
          sessionId: responseData['sessionId'],
          method: responseData['method'],
          maskedContact: responseData['contact'],
          expiresAt: DateTime.parse(responseData['expiresAt']),
        );

        return VerificationResult(
          success: true,
          message: data['message'] ?? 'Code envoyé avec succès',
          data: responseData,
        );
      } else {
        final errorMessage =
            data['message'] ?? 'Erreur lors de l\'envoi du code';
        state = state.copyWith(isLoading: false, error: errorMessage);
        return VerificationResult(success: false, message: errorMessage);
      }
    } catch (e) {
      final errorMessage = 'Erreur réseau: $e';
      state = state.copyWith(isLoading: false, error: errorMessage);
      return VerificationResult(success: false, message: errorMessage);
    }
  }

  /// Vérifie un code OTP
  Future<VerificationResult> verifyOTP({
    required String sessionId,
    required String code,
  }) async {
    state = state.copyWith(isLoading: true, error: null);

    try {
      final response = await http.post(
        Uri.parse('${AppConfig.apiBaseUrl}/verification/verify-otp'),
        headers: await _authHeaders(),
        body: jsonEncode({'sessionId': sessionId, 'code': code}),
      );

      final data = jsonDecode(response.body);

      if (response.statusCode == 200 && data['success'] == true) {
        state = state.copyWith(isLoading: false, isVerified: true);

        return VerificationResult(
          success: true,
          message: data['message'] ?? 'Vérifié avec succès',
          data: data['data'],
        );
      } else {
        final errorMessage = data['message'] ?? 'Code invalide';
        final remainingAttempts = data['data']?['remainingAttempts'];

        state = state.copyWith(
          isLoading: false,
          error: errorMessage,
          remainingAttempts: remainingAttempts,
        );
        return VerificationResult(success: false, message: errorMessage);
      }
    } catch (e) {
      final errorMessage = 'Erreur réseau: $e';
      state = state.copyWith(isLoading: false, error: errorMessage);
      return VerificationResult(success: false, message: errorMessage);
    }
  }

  /// Renvoie un code OTP
  Future<VerificationResult> resendOTP({
    required String sessionId,
    String? fullName,
  }) async {
    state = state.copyWith(isLoading: true, error: null);

    try {
      final response = await http.post(
        Uri.parse('${AppConfig.apiBaseUrl}/verification/resend-otp'),
        headers: await _authHeaders(),
        body: jsonEncode({'sessionId': sessionId, 'fullName': fullName}),
      );

      final data = jsonDecode(response.body);

      if (response.statusCode == 200 && data['success'] == true) {
        final responseData = data['data'];

        state = state.copyWith(
          isLoading: false,
          sessionId: responseData['sessionId'],
          expiresAt: DateTime.parse(responseData['expiresAt']),
        );

        return VerificationResult(
          success: true,
          message: data['message'] ?? 'Code renvoyé avec succès',
          data: responseData,
        );
      } else {
        final errorMessage = data['message'] ?? 'Erreur lors du renvoi du code';
        state = state.copyWith(isLoading: false, error: errorMessage);
        return VerificationResult(success: false, message: errorMessage);
      }
    } catch (e) {
      final errorMessage = 'Erreur réseau: $e';
      state = state.copyWith(isLoading: false, error: errorMessage);
      return VerificationResult(success: false, message: errorMessage);
    }
  }

  /// Récupère le statut de vérification d'un utilisateur
  Future<VerificationResult> getUserVerificationStatus(String userId) async {
    try {
      final response = await http.get(
        Uri.parse('${AppConfig.apiBaseUrl}/verification/user/$userId/status'),
        headers: await _authHeaders(),
      );

      final data = jsonDecode(response.body);

      if (response.statusCode == 200 && data['success'] == true) {
        final responseData = data['data'];

        state = state.copyWith(
          isVerified:
              responseData['emailVerified'] == true ||
              responseData['phoneVerified'] == true,
        );

        return VerificationResult(
          success: true,
          message: 'Statut récupéré',
          data: responseData,
        );
      } else {
        return VerificationResult(
          success: false,
          message: data['message'] ?? 'Erreur',
        );
      }
    } catch (e) {
      return VerificationResult(success: false, message: 'Erreur réseau: $e');
    }
  }

  /// Réinitialise l'état
  void reset() {
    state = const VerificationState();
  }

  /// Efface l'erreur
  void clearError() {
    state = state.copyWith(error: null);
  }
}
