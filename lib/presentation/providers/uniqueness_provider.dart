import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import '../../core/config/app_config.dart';

/// État de validation d'unicité
class UniquenessState {
  final Map<String, bool> emailStatus; // email -> isTaken
  final Map<String, bool> phoneStatus; // phone -> isTaken
  final Map<String, String> emailMessages;
  final Map<String, String> phoneMessages;
  final bool isLoading;
  final String? error;

  const UniquenessState({
    this.emailStatus = const {},
    this.phoneStatus = const {},
    this.emailMessages = const {},
    this.phoneMessages = const {},
    this.isLoading = false,
    this.error,
  });

  UniquenessState copyWith({
    Map<String, bool>? emailStatus,
    Map<String, bool>? phoneStatus,
    Map<String, String>? emailMessages,
    Map<String, String>? phoneMessages,
    bool? isLoading,
    String? error,
  }) {
    return UniquenessState(
      emailStatus: emailStatus ?? this.emailStatus,
      phoneStatus: phoneStatus ?? this.phoneStatus,
      emailMessages: emailMessages ?? this.emailMessages,
      phoneMessages: phoneMessages ?? this.phoneMessages,
      isLoading: isLoading ?? this.isLoading,
      error: error,
    );
  }

  bool isEmailTaken(String email) =>
      emailStatus[email.toLowerCase().trim()] ?? false;
  bool isPhoneTaken(String phone) =>
      phoneStatus[phone.replaceAll(RegExp(r'[\s\-\(\)]'), '')] ?? false;
  String? getEmailMessage(String email) =>
      emailMessages[email.toLowerCase().trim()];
  String? getPhoneMessage(String phone) =>
      phoneMessages[phone.replaceAll(RegExp(r'[\s\-\(\)]'), '')];
}

/// Notifier pour la validation d'unicité
class UniquenessNotifier extends StateNotifier<UniquenessState> {
  UniquenessNotifier() : super(const UniquenessState());

  Timer? _emailDebounce;
  Timer? _phoneDebounce;

  /// Vérifie si un email est déjà utilisé (avec debounce)
  void checkEmail(String email) {
    // Annuler le debounce précédent
    _emailDebounce?.cancel();

    // Normaliser l'email
    final normalizedEmail = email.toLowerCase().trim();

    // Validation basique
    if (normalizedEmail.isEmpty) {
      state = state.copyWith(
        emailStatus: {...state.emailStatus}..remove(normalizedEmail),
        emailMessages: {...state.emailMessages}..remove(normalizedEmail),
      );
      return;
    }

    // Validation format email
    final emailRegex = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$');
    if (!emailRegex.hasMatch(normalizedEmail)) {
      state = state.copyWith(
        emailStatus: {...state.emailStatus}..[normalizedEmail] = false,
        emailMessages: {...state.emailMessages}
          ..[normalizedEmail] = 'Format d\'email invalide',
      );
      return;
    }

    // Debounce de 500ms pour éviter trop de requêtes
    _emailDebounce = Timer(const Duration(milliseconds: 500), () {
      _performEmailCheck(normalizedEmail);
    });
  }

  /// Effectue la vérification réelle de l'email
  Future<void> _performEmailCheck(String email) async {
    state = state.copyWith(isLoading: true, error: null);

    try {
      final response = await http.get(
        Uri.parse(
          '${AppConfig.apiBaseUrl}/uniqueness/check-email?email=$email',
        ),
        headers: {'Content-Type': 'application/json'},
      );

      final data = jsonDecode(response.body);

      if (response.statusCode == 200 && data['success'] == true) {
        final result = data['data'];
        state = state.copyWith(
          isLoading: false,
          emailStatus: {...state.emailStatus}..[email] = result['isTaken'],
          emailMessages: {...state.emailMessages}..[email] = result['message'],
        );
      } else {
        state = state.copyWith(
          isLoading: false,
          error: data['message'] ?? 'Erreur lors de la vérification',
        );
      }
    } catch (e) {
      state = state.copyWith(isLoading: false, error: 'Erreur réseau: $e');
    }
  }

  /// Vérifie si un numéro de téléphone est déjà utilisé (avec debounce)
  void checkPhone(String phone) {
    // Annuler le debounce précédent
    _phoneDebounce?.cancel();

    // Normaliser le téléphone
    final normalizedPhone = phone.replaceAll(RegExp(r'[\s\-\(\)]'), '');

    // Validation basique
    if (normalizedPhone.isEmpty) {
      state = state.copyWith(
        phoneStatus: {...state.phoneStatus}..remove(normalizedPhone),
        phoneMessages: {...state.phoneMessages}..remove(normalizedPhone),
      );
      return;
    }

    // Validation format téléphone (au moins 10 chiffres)
    if (normalizedPhone.length < 10 ||
        !RegExp(r'^\d+$').hasMatch(normalizedPhone)) {
      state = state.copyWith(
        phoneStatus: {...state.phoneStatus}..[normalizedPhone] = false,
        phoneMessages: {...state.phoneMessages}
          ..[normalizedPhone] = 'Format de numéro invalide',
      );
      return;
    }

    // Debounce de 500ms
    _phoneDebounce = Timer(const Duration(milliseconds: 500), () {
      _performPhoneCheck(normalizedPhone);
    });
  }

  /// Effectue la vérification réelle du téléphone
  Future<void> _performPhoneCheck(String phone) async {
    state = state.copyWith(isLoading: true, error: null);

    try {
      final response = await http.get(
        Uri.parse(
          '${AppConfig.apiBaseUrl}/uniqueness/check-phone?phoneNumber=$phone',
        ),
        headers: {'Content-Type': 'application/json'},
      );

      final data = jsonDecode(response.body);

      if (response.statusCode == 200 && data['success'] == true) {
        final result = data['data'];
        state = state.copyWith(
          isLoading: false,
          phoneStatus: {...state.phoneStatus}..[phone] = result['isTaken'],
          phoneMessages: {...state.phoneMessages}..[phone] = result['message'],
        );
      } else {
        state = state.copyWith(
          isLoading: false,
          error: data['message'] ?? 'Erreur lors de la vérification',
        );
      }
    } catch (e) {
      state = state.copyWith(isLoading: false, error: 'Erreur réseau: $e');
    }
  }

  /// Vérifie simultanément email et téléphone
  Future<Map<String, dynamic>> checkBoth({
    String? email,
    String? phoneNumber,
  }) async {
    state = state.copyWith(isLoading: true, error: null);

    try {
      final response = await http.post(
        Uri.parse('${AppConfig.apiBaseUrl}/uniqueness/check-both'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'email': email, 'phoneNumber': phoneNumber}),
      );

      final data = jsonDecode(response.body);

      if (response.statusCode == 200 && data['success'] == true) {
        final results = data['data'];

        // Mettre à jour l'état
        final newEmailStatus = Map<String, bool>.from(state.emailStatus);
        final newPhoneStatus = Map<String, bool>.from(state.phoneStatus);
        final newEmailMessages = Map<String, String>.from(state.emailMessages);
        final newPhoneMessages = Map<String, String>.from(state.phoneMessages);

        if (email != null) {
          final normalizedEmail = email.toLowerCase().trim();
          newEmailStatus[normalizedEmail] = results['email']['isTaken'];
          newEmailMessages[normalizedEmail] = results['email']['message'];
        }

        if (phoneNumber != null) {
          final normalizedPhone = phoneNumber.replaceAll(
            RegExp(r'[\s\-\(\)]'),
            '',
          );
          newPhoneStatus[normalizedPhone] = results['phoneNumber']['isTaken'];
          newPhoneMessages[normalizedPhone] = results['phoneNumber']['message'];
        }

        state = state.copyWith(
          isLoading: false,
          emailStatus: newEmailStatus,
          phoneStatus: newPhoneStatus,
          emailMessages: newEmailMessages,
          phoneMessages: newPhoneMessages,
        );

        return results;
      } else {
        state = state.copyWith(
          isLoading: false,
          error: data['message'] ?? 'Erreur lors de la vérification',
        );
        return {};
      }
    } catch (e) {
      state = state.copyWith(isLoading: false, error: 'Erreur réseau: $e');
      return {};
    }
  }

  /// Réinitialise l'état
  void reset() {
    _emailDebounce?.cancel();
    _phoneDebounce?.cancel();
    state = const UniquenessState();
  }

  @override
  void dispose() {
    _emailDebounce?.cancel();
    _phoneDebounce?.cancel();
    super.dispose();
  }
}

/// Provider pour la validation d'unicité
final uniquenessProvider =
    StateNotifierProvider<UniquenessNotifier, UniquenessState>((ref) {
      return UniquenessNotifier();
    });
