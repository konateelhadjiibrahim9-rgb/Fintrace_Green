import 'dart:convert';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;
import '../../core/config/app_config.dart';
import '../../data/services/payment_integration_status.dart';

/// État de la vérification d'ajout de compte Mobile Money
class MMVerificationState {
  final String? sessionId;
  final String? phoneNumber;
  final String? provider;
  final Map<String, dynamic>? accountData;
  final bool isLoading;
  final String? error;
  final bool isVerified;
  final int attempts;
  final int maxAttempts;
  final DateTime? expiresAt;

  const MMVerificationState({
    this.sessionId,
    this.phoneNumber,
    this.provider,
    this.accountData,
    this.isLoading = false,
    this.error,
    this.isVerified = false,
    this.attempts = 0,
    this.maxAttempts = 3,
    this.expiresAt,
  });

  MMVerificationState copyWith({
    String? sessionId,
    String? phoneNumber,
    String? provider,
    Map<String, dynamic>? accountData,
    bool? isLoading,
    String? error,
    bool? isVerified,
    int? attempts,
    int? maxAttempts,
    DateTime? expiresAt,
  }) {
    return MMVerificationState(
      sessionId: sessionId ?? this.sessionId,
      phoneNumber: phoneNumber ?? this.phoneNumber,
      provider: provider ?? this.provider,
      accountData: accountData ?? this.accountData,
      isLoading: isLoading ?? this.isLoading,
      error: error,
      isVerified: isVerified ?? this.isVerified,
      attempts: attempts ?? this.attempts,
      maxAttempts: maxAttempts ?? this.maxAttempts,
      expiresAt: expiresAt ?? this.expiresAt,
    );
  }

  int get remainingAttempts => maxAttempts - attempts;
  bool get isExpired => expiresAt != null && DateTime.now().isAfter(expiresAt!);
}

/// Résultat d'une opération de vérification
class MMVerificationResult {
  final bool success;
  final String message;
  final Map<String, dynamic>? data;

  const MMVerificationResult({
    required this.success,
    required this.message,
    this.data,
  });
}

/// Notifier pour la vérification d'ajout de compte Mobile Money
class MMVerificationNotifier extends StateNotifier<MMVerificationState> {
  MMVerificationNotifier() : super(const MMVerificationState());

  MMVerificationResult _pendingIntegration() {
    const message =
        'La vérification Mobile Money est en attente de l’intégration réelle du fournisseur.';
    state = const MMVerificationState(error: message);
    return const MMVerificationResult(success: false, message: message);
  }

  /// Envoie un code OTP pour vérifier l'ajout d'un compte
  Future<MMVerificationResult> sendVerificationCode({
    required String userId,
    required String phoneNumber,
    required String provider,
    required Map<String, dynamic> accountData,
    String? idToken,
  }) async {
    if (!PaymentIntegrations.isOperational(PaymentIntegrations.mobileMoney)) {
      return _pendingIntegration();
    }
    state = state.copyWith(isLoading: true, error: null);

    try {
      final response = await http.post(
        Uri.parse('${AppConfig.apiBaseUrl}/mobile-money-verification/send-otp'),
        headers: {
          'Content-Type': 'application/json',
          if (idToken != null) 'Authorization': 'Bearer $idToken',
        },
        body: jsonEncode({
          'userId': userId,
          'phoneNumber': phoneNumber,
          'provider': provider,
          'accountData': accountData,
        }),
      );

      final data = jsonDecode(response.body);

      if (response.statusCode == 200 && data['success'] == true) {
        final responseData = data['data'];
        final expiresAt = DateTime.parse(responseData['expiresAt']);

        state = state.copyWith(
          isLoading: false,
          sessionId: responseData['sessionId'],
          phoneNumber: phoneNumber,
          provider: provider,
          accountData: accountData,
          expiresAt: expiresAt,
          attempts: 0,
        );

        return MMVerificationResult(
          success: true,
          message: data['message'] ?? 'Code de vérification envoyé',
          data: responseData,
        );
      } else {
        final errorMessage =
            data['message'] ?? 'Erreur lors de l\'envoi du code';
        state = state.copyWith(isLoading: false, error: errorMessage);
        return MMVerificationResult(success: false, message: errorMessage);
      }
    } catch (e) {
      final errorMessage = 'Erreur réseau: $e';
      state = state.copyWith(isLoading: false, error: errorMessage);
      return MMVerificationResult(success: false, message: errorMessage);
    }
  }

  /// Vérifie le code OTP saisi
  Future<MMVerificationResult> verifyCode({
    required String code,
    String? idToken,
  }) async {
    if (!PaymentIntegrations.isOperational(PaymentIntegrations.mobileMoney)) {
      return _pendingIntegration();
    }
    if (state.sessionId == null) {
      return const MMVerificationResult(
        success: false,
        message: 'Session de vérification introuvable',
      );
    }

    state = state.copyWith(isLoading: true, error: null);

    try {
      final response = await http.post(
        Uri.parse(
          '${AppConfig.apiBaseUrl}/mobile-money-verification/verify-otp',
        ),
        headers: {
          'Content-Type': 'application/json',
          if (idToken != null) 'Authorization': 'Bearer $idToken',
        },
        body: jsonEncode({'sessionId': state.sessionId, 'code': code}),
      );

      final data = jsonDecode(response.body);

      if (response.statusCode == 200 && data['success'] == true) {
        state = state.copyWith(
          isLoading: false,
          isVerified: true,
          attempts: state.attempts + 1,
        );

        return MMVerificationResult(
          success: true,
          message: data['message'] ?? 'Compte vérifié avec succès',
          data: data['data'],
        );
      } else {
        final remainingAttempts = data['data']?['remainingAttempts'] ?? 0;
        final errorMessage = data['message'] ?? 'Code incorrect';

        state = state.copyWith(
          isLoading: false,
          error: errorMessage,
          attempts: state.attempts + 1,
        );

        return MMVerificationResult(
          success: false,
          message: errorMessage,
          data: {'remainingAttempts': remainingAttempts},
        );
      }
    } catch (e) {
      final errorMessage = 'Erreur réseau: $e';
      state = state.copyWith(isLoading: false, error: errorMessage);
      return MMVerificationResult(success: false, message: errorMessage);
    }
  }

  /// Renvoie un nouveau code OTP
  Future<MMVerificationResult> resendCode({String? idToken}) async {
    if (!PaymentIntegrations.isOperational(PaymentIntegrations.mobileMoney)) {
      return _pendingIntegration();
    }
    if (state.sessionId == null) {
      return const MMVerificationResult(
        success: false,
        message: 'Session de vérification introuvable',
      );
    }

    state = state.copyWith(isLoading: true, error: null);

    try {
      final response = await http.post(
        Uri.parse(
          '${AppConfig.apiBaseUrl}/mobile-money-verification/resend-otp',
        ),
        headers: {
          'Content-Type': 'application/json',
          if (idToken != null) 'Authorization': 'Bearer $idToken',
        },
        body: jsonEncode({'sessionId': state.sessionId}),
      );

      final data = jsonDecode(response.body);

      if (response.statusCode == 200 && data['success'] == true) {
        final responseData = data['data'];
        final newExpiresAt = DateTime.parse(responseData['expiresAt']);

        state = state.copyWith(
          isLoading: false,
          expiresAt: newExpiresAt,
          attempts: 0, // Réinitialiser les tentatives
        );

        return MMVerificationResult(
          success: true,
          message: data['message'] ?? 'Nouveau code envoyé',
          data: responseData,
        );
      } else {
        final errorMessage = data['message'] ?? 'Erreur lors du renvoi du code';
        state = state.copyWith(isLoading: false, error: errorMessage);
        return MMVerificationResult(success: false, message: errorMessage);
      }
    } catch (e) {
      final errorMessage = 'Erreur réseau: $e';
      state = state.copyWith(isLoading: false, error: errorMessage);
      return MMVerificationResult(success: false, message: errorMessage);
    }
  }

  /// Récupère le statut de la session
  Future<MMVerificationResult> getStatus({String? idToken}) async {
    if (!PaymentIntegrations.isOperational(PaymentIntegrations.mobileMoney)) {
      return _pendingIntegration();
    }
    if (state.sessionId == null) {
      return const MMVerificationResult(
        success: false,
        message: 'Session de vérification introuvable',
      );
    }

    try {
      final response = await http.get(
        Uri.parse(
          '${AppConfig.apiBaseUrl}/mobile-money-verification/status/${state.sessionId}',
        ),
        headers: {
          'Content-Type': 'application/json',
          if (idToken != null) 'Authorization': 'Bearer $idToken',
        },
      );

      final data = jsonDecode(response.body);

      if (response.statusCode == 200 && data['success'] == true) {
        return MMVerificationResult(
          success: true,
          message: 'Statut récupéré',
          data: data['data'],
        );
      } else {
        return MMVerificationResult(
          success: false,
          message:
              data['message'] ?? 'Erreur lors de la récupération du statut',
        );
      }
    } catch (e) {
      return MMVerificationResult(success: false, message: 'Erreur réseau: $e');
    }
  }

  /// Réinitialise l'état
  void reset() {
    state = const MMVerificationState();
  }
}

/// Provider pour la vérification d'ajout de compte Mobile Money
final mobileMoneyVerificationProvider =
    StateNotifierProvider<MMVerificationNotifier, MMVerificationState>((ref) {
      return MMVerificationNotifier();
    });
