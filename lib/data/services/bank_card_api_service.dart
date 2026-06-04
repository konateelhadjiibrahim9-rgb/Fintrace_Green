import 'dart:async';
import 'dart:convert';
import 'package:http/http.dart' as http;
import '../config/payment_config.dart';
import '../../core/utils/app_logger.dart';

/// Service d'intégration pour les paiements par carte bancaire
/// Supporte Visa, Mastercard et UnionPay avec validation et tokenisation
class BankCardApiService {
  static final BankCardApiService _instance = BankCardApiService._internal();
  factory BankCardApiService() => _instance;
  BankCardApiService._internal();

  // URLs des APIs (en production, utiliser les URLs réelles)
  static const String _stripeUrl = 'https://api.stripe.com/v1';
  static const String _paystackUrl = 'https://api.paystack.co';

  // Clés API (en production, utiliser les clés réelles et stocker de manière sécurisée)
  static const String _stripeSecretKey = 'sk_test_...'; // Clé de test Stripe
  static const String _paystackSecretKey =
      'sk_test_...'; // Clé de test Paystack

  // Utiliser Paystack pour l'Afrique (plus adapté pour le Sénégal)
  bool get _usePaystack => true;

  /// Valider une carte bancaire
  CardValidationResult validateCard({
    required String cardNumber,
    required String expiryDate,
    required String cvv,
    required String cardHolderName,
  }) {
    // Nettoyer le numéro de carte
    final cleanCardNumber = cardNumber.replaceAll(RegExp(r'[\s-]'), '');

    // Validation du numéro de carte
    if (!_isValidCardNumber(cleanCardNumber)) {
      return CardValidationResult(
        isValid: false,
        errors: ['Numéro de carte invalide'],
        cardType: null,
      );
    }

    // Détection du type de carte
    final cardType = _detectCardType(cleanCardNumber);
    if (cardType == null) {
      return CardValidationResult(
        isValid: false,
        errors: ['Type de carte non supporté'],
        cardType: null,
      );
    }

    // Validation de la date d'expiration
    final expiryResult = _validateExpiryDate(expiryDate);
    if (!expiryResult.isValid) {
      return CardValidationResult(
        isValid: false,
        errors: expiryResult.errors,
        cardType: cardType,
      );
    }

    // Validation du CVV
    final cvvResult = _validateCVV(cvv, cardType);
    if (!cvvResult.isValid) {
      return CardValidationResult(
        isValid: false,
        errors: cvvResult.errors,
        cardType: cardType,
      );
    }

    // Validation du nom du titulaire
    if (cardHolderName.trim().length < 3) {
      return CardValidationResult(
        isValid: false,
        errors: ['Nom du titulaire invalide'],
        cardType: cardType,
      );
    }

    return CardValidationResult(
      isValid: true,
      errors: [],
      cardType: cardType,
      lastFourDigits: cleanCardNumber.substring(cleanCardNumber.length - 4),
      expiryMonth: expiryResult.month!,
      expiryYear: expiryResult.year!,
    );
  }

  /// Tokeniser une carte bancaire (pour la sécurité)
  Future<CardTokenizationResult> tokenizeCard({
    required String cardNumber,
    required String expiryMonth,
    required String expiryYear,
    required String cvv,
    required String cardHolderName,
  }) async {
    try {
      if (_usePaystack) {
        return await _tokenizeWithPaystack(
          cardNumber: cardNumber,
          expiryMonth: expiryMonth,
          expiryYear: expiryYear,
          cvv: cvv,
          cardHolderName: cardHolderName,
        );
      } else {
        return await _tokenizeWithStripe(
          cardNumber: cardNumber,
          expiryMonth: expiryMonth,
          expiryYear: expiryYear,
          cvv: cvv,
          cardHolderName: cardHolderName,
        );
      }
    } catch (e) {
      AppLogger.error('Erreur lors de la tokenisation: $e');
      return CardTokenizationResult(
        success: false,
        errorMessage: 'Erreur technique: $e',
        token: null,
      );
    }
  }

  /// Initier un paiement par carte
  Future<BankCardPaymentResult> initiatePayment({
    required String cardToken,
    required double amount,
    required String currency,
    required String description,
    required String email,
    Map<String, dynamic>? metadata,
  }) async {
    try {
      // Validation du montant
      if (amount < BankCardConfig.minAmount ||
          amount > BankCardConfig.maxAmount) {
        return BankCardPaymentResult(
          success: false,
          errorMessage:
              'Montant invalide. Min: ${BankCardConfig.minAmount}, Max: ${BankCardConfig.maxAmount}',
          transactionId: null,
          status: 'failed',
        );
      }

      if (_usePaystack) {
        return await _payWithPaystack(
          cardToken: cardToken,
          amount: amount,
          currency: currency,
          description: description,
          email: email,
          metadata: metadata,
        );
      } else {
        return await _payWithStripe(
          cardToken: cardToken,
          amount: amount,
          currency: currency,
          description: description,
          email: email,
          metadata: metadata,
        );
      }
    } catch (e) {
      AppLogger.error('Erreur lors du paiement par carte: $e');
      return BankCardPaymentResult(
        success: false,
        errorMessage: 'Erreur technique: $e',
        transactionId: null,
        status: 'failed',
      );
    }
  }

  /// Vérifier le statut d'une transaction
  Future<BankCardPaymentResult> checkPaymentStatus({
    required String transactionId,
  }) async {
    try {
      if (_usePaystack) {
        return await _checkPaystackStatus(transactionId);
      } else {
        return await _checkStripeStatus(transactionId);
      }
    } catch (e) {
      AppLogger.error('Erreur lors de la vérification du statut: $e');
      return BankCardPaymentResult(
        success: false,
        errorMessage: 'Erreur technique: $e',
        transactionId: transactionId,
        status: 'unknown',
      );
    }
  }

  /// Rembourser une transaction
  Future<BankCardRefundResult> refundPayment({
    required String transactionId,
    required double amount,
    String? reason,
  }) async {
    try {
      if (_usePaystack) {
        return await _refundWithPaystack(
          transactionId: transactionId,
          amount: amount,
          reason: reason,
        );
      } else {
        return await _refundWithStripe(
          transactionId: transactionId,
          amount: amount,
          reason: reason,
        );
      }
    } catch (e) {
      AppLogger.error('Erreur lors du remboursement: $e');
      return BankCardRefundResult(
        success: false,
        errorMessage: 'Erreur technique: $e',
        refundId: null,
      );
    }
  }

  // Méthodes privées

  bool _isValidCardNumber(String cardNumber) {
    // Algorithme de Luhn pour la validation des cartes
    if (cardNumber.length < 13 || cardNumber.length > 19) {
      return false;
    }

    int sum = 0;
    bool isEven = false;

    for (int i = cardNumber.length - 1; i >= 0; i--) {
      int digit = int.parse(cardNumber[i]);

      if (isEven) {
        digit *= 2;
        if (digit > 9) {
          digit -= 9;
        }
      }

      sum += digit;
      isEven = !isEven;
    }

    return sum % 10 == 0;
  }

  BankCardType? _detectCardType(String cardNumber) {
    for (final entry in BankCardConfig.cardTypes.entries) {
      if (RegExp(entry.value.pattern).hasMatch(cardNumber)) {
        return entry.key;
      }
    }
    return null;
  }

  ExpiryValidationResult _validateExpiryDate(String expiryDate) {
    // Format: MM/YY ou MM/YYYY
    final parts = expiryDate.split('/');
    if (parts.length != 2) {
      return ExpiryValidationResult(
        isValid: false,
        errors: ['Format invalide (MM/YY ou MM/YYYY)'],
      );
    }

    final month = int.tryParse(parts[0]);
    final year = int.tryParse(parts[1]);

    if (month == null || year == null) {
      return ExpiryValidationResult(isValid: false, errors: ['Date invalide']);
    }

    if (month < 1 || month > 12) {
      return ExpiryValidationResult(isValid: false, errors: ['Mois invalide']);
    }

    // Ajuster l'année si elle est sur 2 chiffres
    final fullYear = year < 100 ? 2000 + year : year;
    final now = DateTime.now();
    final expiry = DateTime(fullYear, month + 1, 0); // Dernier jour du mois

    if (expiry.isBefore(now)) {
      return ExpiryValidationResult(isValid: false, errors: ['Carte expirée']);
    }

    return ExpiryValidationResult(
      isValid: true,
      errors: [],
      month: month,
      year: fullYear,
    );
  }

  CVVValidationResult _validateCVV(String cvv, BankCardType cardType) {
    final expectedLength = BankCardConfig.cardTypes[cardType]?.cvvLength ?? 3;

    if (cvv.length != expectedLength) {
      return CVVValidationResult(
        isValid: false,
        errors: ['CVV doit contenir $expectedLength chiffres'],
      );
    }

    if (!RegExp(r'^\d{$expectedLength}$').hasMatch(cvv)) {
      return CVVValidationResult(isValid: false, errors: ['CVV invalide']);
    }

    return CVVValidationResult(isValid: true, errors: []);
  }

  Future<CardTokenizationResult> _tokenizeWithPaystack({
    required String cardNumber,
    required String expiryMonth,
    required String expiryYear,
    required String cvv,
    required String cardHolderName,
  }) async {
    // En mode développement, simuler la tokenisation
    if (_isDevelopment) {
      await Future.delayed(const Duration(seconds: 1));
      final token = 'tok_paystack_${DateTime.now().millisecondsSinceEpoch}';
      return CardTokenizationResult(
        success: true,
        token: token,
        errorMessage: null,
      );
    }

    final response = await http.post(
      Uri.parse('$_paystackUrl/charge/token'),
      headers: {
        'Authorization': 'Bearer $_paystackSecretKey',
        'Content-Type': 'application/json',
      },
      body: json.encode({
        'card': {
          'number': cardNumber,
          'expiry_month': expiryMonth,
          'expiry_year': expiryYear,
          'cvv': cvv,
        },
        'email': 'customer@fintracegreen.com',
      }),
    );

    final data = json.decode(response.body);
    if (response.statusCode == 200 && data['status']) {
      return CardTokenizationResult(
        success: true,
        token: data['data']['token'],
        errorMessage: null,
      );
    } else {
      return CardTokenizationResult(
        success: false,
        token: null,
        errorMessage: data['message'] ?? 'Erreur de tokenisation',
      );
    }
  }

  Future<CardTokenizationResult> _tokenizeWithStripe({
    required String cardNumber,
    required String expiryMonth,
    required String expiryYear,
    required String cvv,
    required String cardHolderName,
  }) async {
    // En mode développement, simuler la tokenisation
    if (_isDevelopment) {
      await Future.delayed(const Duration(seconds: 1));
      final token = 'tok_stripe_${DateTime.now().millisecondsSinceEpoch}';
      return CardTokenizationResult(
        success: true,
        token: token,
        errorMessage: null,
      );
    }

    final response = await http.post(
      Uri.parse('$_stripeUrl/tokens'),
      headers: {
        'Authorization': 'Bearer $_stripeSecretKey',
        'Content-Type': 'application/x-www-form-urlencoded',
      },
      body: {
        'card[number]': cardNumber,
        'card[exp_month]': expiryMonth,
        'card[exp_year]': expiryYear,
        'card[cvc]': cvv,
        'card[name]': cardHolderName,
      },
    );

    final data = json.decode(response.body);
    if (response.statusCode == 200 && data['id'] != null) {
      return CardTokenizationResult(
        success: true,
        token: data['id'],
        errorMessage: null,
      );
    } else {
      return CardTokenizationResult(
        success: false,
        token: null,
        errorMessage: data['error']['message'] ?? 'Erreur de tokenisation',
      );
    }
  }

  Future<BankCardPaymentResult> _payWithPaystack({
    required String cardToken,
    required double amount,
    required String currency,
    required String description,
    required String email,
    Map<String, dynamic>? metadata,
  }) async {
    if (_isDevelopment) {
      await Future.delayed(const Duration(seconds: 2));
      final transactionId =
          'txn_paystack_${DateTime.now().millisecondsSinceEpoch}';
      return BankCardPaymentResult(
        success: true,
        transactionId: transactionId,
        status: 'success',
        errorMessage: null,
        amount: amount,
        currency: currency,
      );
    }

    final response = await http.post(
      Uri.parse('$_paystackUrl/charge'),
      headers: {
        'Authorization': 'Bearer $_paystackSecretKey',
        'Content-Type': 'application/json',
      },
      body: json.encode({
        'card': cardToken,
        'email': email,
        'amount': (amount * 100).round(), // Paystack utilise les centimes
        'currency': currency.toLowerCase(),
        'reference': 'fintrace_${DateTime.now().millisecondsSinceEpoch}',
        'metadata': metadata ?? {},
      }),
    );

    final data = json.decode(response.body);
    if (response.statusCode == 200 && data['status']) {
      return BankCardPaymentResult(
        success: true,
        transactionId: data['data']['reference'],
        status: data['data']['status'],
        errorMessage: null,
        amount: amount,
        currency: currency,
      );
    } else {
      return BankCardPaymentResult(
        success: false,
        transactionId: null,
        status: 'failed',
        errorMessage: data['message'] ?? 'Erreur de paiement',
        amount: amount,
        currency: currency,
      );
    }
  }

  Future<BankCardPaymentResult> _payWithStripe({
    required String cardToken,
    required double amount,
    required String currency,
    required String description,
    required String email,
    Map<String, dynamic>? metadata,
  }) async {
    if (_isDevelopment) {
      await Future.delayed(const Duration(seconds: 2));
      final transactionId =
          'txn_stripe_${DateTime.now().millisecondsSinceEpoch}';
      return BankCardPaymentResult(
        success: true,
        transactionId: transactionId,
        status: 'succeeded',
        errorMessage: null,
        amount: amount,
        currency: currency,
      );
    }

    // Créer un charge avec Stripe
    final response = await http.post(
      Uri.parse('$_stripeUrl/charges'),
      headers: {
        'Authorization': 'Bearer $_stripeSecretKey',
        'Content-Type': 'application/x-www-form-urlencoded',
      },
      body: {
        'amount': (amount * 100).round(), // Stripe utilise les centimes
        'currency': currency.toLowerCase(),
        'source': cardToken,
        'description': description,
        'metadata': metadata?.map((k, v) => MapEntry(k, v.toString())) ?? {},
      },
    );

    final data = json.decode(response.body);
    if (response.statusCode == 200 && data['paid']) {
      return BankCardPaymentResult(
        success: true,
        transactionId: data['id'],
        status: data['status'],
        errorMessage: null,
        amount: amount,
        currency: currency,
      );
    } else {
      return BankCardPaymentResult(
        success: false,
        transactionId: null,
        status: 'failed',
        errorMessage: data['error']['message'] ?? 'Erreur de paiement',
        amount: amount,
        currency: currency,
      );
    }
  }

  Future<BankCardPaymentResult> _checkPaystackStatus(
    String transactionId,
  ) async {
    if (_isDevelopment) {
      await Future.delayed(const Duration(milliseconds: 500));
      return BankCardPaymentResult(
        success: true,
        transactionId: transactionId,
        status: 'success',
        errorMessage: null,
      );
    }

    final response = await http.get(
      Uri.parse('$_paystackUrl/charge/$transactionId'),
      headers: {'Authorization': 'Bearer $_paystackSecretKey'},
    );

    final data = json.decode(response.body);
    if (response.statusCode == 200 && data['status']) {
      return BankCardPaymentResult(
        success: data['data']['status'] == 'success',
        transactionId: transactionId,
        status: data['data']['status'],
        errorMessage: null,
      );
    } else {
      return BankCardPaymentResult(
        success: false,
        transactionId: transactionId,
        status: 'unknown',
        errorMessage: 'Erreur de vérification',
      );
    }
  }

  Future<BankCardPaymentResult> _checkStripeStatus(String transactionId) async {
    if (_isDevelopment) {
      await Future.delayed(const Duration(milliseconds: 500));
      return BankCardPaymentResult(
        success: true,
        transactionId: transactionId,
        status: 'succeeded',
        errorMessage: null,
      );
    }

    final response = await http.get(
      Uri.parse('$_stripeUrl/charges/$transactionId'),
      headers: {'Authorization': 'Bearer $_stripeSecretKey'},
    );

    final data = json.decode(response.body);
    if (response.statusCode == 200) {
      return BankCardPaymentResult(
        success: data['paid'],
        transactionId: transactionId,
        status: data['status'],
        errorMessage: null,
      );
    } else {
      return BankCardPaymentResult(
        success: false,
        transactionId: transactionId,
        status: 'unknown',
        errorMessage: 'Erreur de vérification',
      );
    }
  }

  Future<BankCardRefundResult> _refundWithPaystack({
    required String transactionId,
    required double amount,
    String? reason,
  }) async {
    if (_isDevelopment) {
      await Future.delayed(const Duration(seconds: 1));
      final refundId = 'ref_paystack_${DateTime.now().millisecondsSinceEpoch}';
      return BankCardRefundResult(
        success: true,
        refundId: refundId,
        errorMessage: null,
      );
    }

    final response = await http.post(
      Uri.parse('$_paystackUrl/refund'),
      headers: {
        'Authorization': 'Bearer $_paystackSecretKey',
        'Content-Type': 'application/json',
      },
      body: json.encode({
        'transaction': transactionId,
        'amount': (amount * 100).round(),
        'reason': reason ?? 'Refund requested',
      }),
    );

    final data = json.decode(response.body);
    if (response.statusCode == 200 && data['status']) {
      return BankCardRefundResult(
        success: true,
        refundId: data['data']['id'],
        errorMessage: null,
      );
    } else {
      return BankCardRefundResult(
        success: false,
        refundId: null,
        errorMessage: data['message'] ?? 'Erreur de remboursement',
      );
    }
  }

  Future<BankCardRefundResult> _refundWithStripe({
    required String transactionId,
    required double amount,
    String? reason,
  }) async {
    if (_isDevelopment) {
      await Future.delayed(const Duration(seconds: 1));
      final refundId = 'ref_stripe_${DateTime.now().millisecondsSinceEpoch}';
      return BankCardRefundResult(
        success: true,
        refundId: refundId,
        errorMessage: null,
      );
    }

    final response = await http.post(
      Uri.parse('$_stripeUrl/refunds'),
      headers: {
        'Authorization': 'Bearer $_stripeSecretKey',
        'Content-Type': 'application/x-www-form-urlencoded',
      },
      body: {
        'charge': transactionId,
        'amount': (amount * 100).round(),
        'reason': reason ?? 'requested_by_customer',
      },
    );

    final data = json.decode(response.body);
    if (response.statusCode == 200) {
      return BankCardRefundResult(
        success: true,
        refundId: data['id'],
        errorMessage: null,
      );
    } else {
      return BankCardRefundResult(
        success: false,
        refundId: null,
        errorMessage: data['error']['message'] ?? 'Erreur de remboursement',
      );
    }
  }

  bool get _isDevelopment => true; // À changer en production

  /// Obtenir les informations d'un type de carte
  BankCardInfo? getCardInfo(BankCardType cardType) {
    return BankCardConfig.cardTypes[cardType];
  }

  /// Calculer les frais de transaction
  double calculateFees(double amount) {
    return amount * BankCardConfig.fees;
  }

  /// Formater le numéro de carte pour l'affichage
  String formatCardNumber(String cardNumber) {
    final clean = cardNumber.replaceAll(RegExp(r'[\s-]'), '');
    if (clean.length <= 4) return clean;

    final groups = <String>[];
    for (int i = 0; i < clean.length; i += 4) {
      final end = (i + 4).clamp(0, clean.length);
      groups.add(clean.substring(i, end));
    }

    return groups.join(' ');
  }

  /// Masquer le numéro de carte (sauf les 4 derniers chiffres)
  String maskCardNumber(String cardNumber) {
    final clean = cardNumber.replaceAll(RegExp(r'[\s-]'), '');
    if (clean.length <= 4) return clean;

    final lastFour = clean.substring(clean.length - 4);
    final masked = '*' * (clean.length - 4);
    return formatCardNumber(masked + lastFour);
  }
}

// Classes de résultat

class CardValidationResult {
  final bool isValid;
  final List<String> errors;
  final BankCardType? cardType;
  final String? lastFourDigits;
  final int? expiryMonth;
  final int? expiryYear;

  CardValidationResult({
    required this.isValid,
    required this.errors,
    this.cardType,
    this.lastFourDigits,
    this.expiryMonth,
    this.expiryYear,
  });
}

class ExpiryValidationResult {
  final bool isValid;
  final List<String> errors;
  final int? month;
  final int? year;

  ExpiryValidationResult({
    required this.isValid,
    required this.errors,
    this.month,
    this.year,
  });
}

class CVVValidationResult {
  final bool isValid;
  final List<String> errors;

  CVVValidationResult({required this.isValid, required this.errors});
}

class CardTokenizationResult {
  final bool success;
  final String? token;
  final String? errorMessage;

  CardTokenizationResult({
    required this.success,
    this.token,
    this.errorMessage,
  });
}

class BankCardPaymentResult {
  final bool success;
  final String? transactionId;
  final String status;
  final String? errorMessage;
  final double? amount;
  final String? currency;

  BankCardPaymentResult({
    required this.success,
    this.transactionId,
    required this.status,
    this.errorMessage,
    this.amount,
    this.currency,
  });
}

class BankCardRefundResult {
  final bool success;
  final String? refundId;
  final String? errorMessage;

  BankCardRefundResult({
    required this.success,
    this.refundId,
    this.errorMessage,
  });
}
