import '../config/payment_config.dart';
import 'payment_integration_status.dart';

/// Façade de préparation carte bancaire.
///
/// La tokenisation et le débit doivent être réalisés par un backend certifié.
/// Aucune donnée carte complète, clé fournisseur ou requête réseau ne doit
/// être traitée par l’application Flutter.
class BankCardApiService {
  static final BankCardApiService _instance = BankCardApiService._internal();
  factory BankCardApiService() => _instance;
  BankCardApiService._internal();

  CardValidationResult validateCard({
    required String cardNumber,
    required String expiryDate,
    required String cvv,
    required String cardHolderName,
  }) {
    final clean = cardNumber.replaceAll(RegExp(r'[\s-]'), '');
    final errors = <String>[];
    final cardType = _detectCardType(clean);
    if (!_isValidLuhn(clean)) errors.add('Numéro de carte invalide');
    if (cardType == null) errors.add('Type de carte non supporté');
    final expiry = _parseExpiry(expiryDate);
    if (expiry == null) errors.add('Date d’expiration invalide');
    if (cardType != null && cvv.length != 3) {
      errors.add('CVV invalide');
    }
    if (cardHolderName.trim().length < 3)
      errors.add('Nom du titulaire invalide');

    return CardValidationResult(
      isValid: errors.isEmpty,
      errors: errors,
      cardType: cardType,
      lastFourDigits: clean.length >= 4
          ? clean.substring(clean.length - 4)
          : null,
      expiryMonth: expiry?.$1,
      expiryYear: expiry?.$2,
    );
  }

  Future<CardTokenizationResult> tokenizeCard({
    required String cardNumber,
    required String expiryMonth,
    required String expiryYear,
    required String cvv,
    required String cardHolderName,
  }) async => CardTokenizationResult(
    success: false,
    errorMessage: const PaymentIntegrationUnavailableException(
      'Le connecteur carte bancaire',
    ).toString(),
  );

  Future<BankCardPaymentResult> initiatePayment({
    required String cardToken,
    required double amount,
    required String currency,
    required String description,
    required String email,
    Map<String, dynamic>? metadata,
  }) async => _unavailablePayment();

  Future<BankCardPaymentResult> checkPaymentStatus({
    required String transactionId,
  }) async => _unavailablePayment(transactionId);

  Future<BankCardRefundResult> refundPayment({
    required String transactionId,
    required double amount,
    String? reason,
  }) async => BankCardRefundResult(
    success: false,
    errorMessage: const PaymentIntegrationUnavailableException(
      'Le connecteur carte bancaire',
    ).toString(),
  );

  BankCardPaymentResult _unavailablePayment([String? transactionId]) =>
      BankCardPaymentResult(
        success: false,
        transactionId: transactionId,
        status: 'unavailable',
        errorMessage: const PaymentIntegrationUnavailableException(
          'Le connecteur carte bancaire',
        ).toString(),
      );

  BankCardInfo? getCardInfo(BankCardType cardType) =>
      BankCardConfig.cardTypes[cardType];

  double calculateFees(double amount) => amount * BankCardConfig.fees;

  String formatCardNumber(String cardNumber) {
    final clean = cardNumber.replaceAll(RegExp(r'[\s-]'), '');
    final groups = <String>[];
    for (var index = 0; index < clean.length; index += 4) {
      final end = (index + 4).clamp(0, clean.length);
      groups.add(clean.substring(index, end));
    }
    return groups.join(' ');
  }

  String maskCardNumber(String cardNumber) {
    final clean = cardNumber.replaceAll(RegExp(r'[\s-]'), '');
    if (clean.length <= 4) return clean;
    return formatCardNumber(
      '*' * (clean.length - 4) + clean.substring(clean.length - 4),
    );
  }

  bool _isValidLuhn(String value) {
    if (value.length < 12 || int.tryParse(value) == null) return false;
    var sum = 0;
    var alternate = false;
    for (var index = value.length - 1; index >= 0; index--) {
      var digit = int.parse(value[index]);
      if (alternate) {
        digit *= 2;
        if (digit > 9) digit -= 9;
      }
      sum += digit;
      alternate = !alternate;
    }
    return sum % 10 == 0;
  }

  BankCardType? _detectCardType(String value) {
    for (final entry in BankCardConfig.cardTypes.entries) {
      if (RegExp(entry.value.pattern).hasMatch(value)) return entry.key;
    }
    return null;
  }

  (int, int)? _parseExpiry(String value) {
    final match = RegExp(r'^(\d{2})[/-](\d{2,4})$').firstMatch(value.trim());
    if (match == null) return null;
    final month = int.tryParse(match.group(1)!);
    var year = int.tryParse(match.group(2)!);
    if (month == null || year == null || month < 1 || month > 12) return null;
    if (year < 100) year += 2000;
    final lastDay = DateTime(year, month + 1, 0);
    if (lastDay.isBefore(DateTime.now())) return null;
    return (month, year);
  }
}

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
