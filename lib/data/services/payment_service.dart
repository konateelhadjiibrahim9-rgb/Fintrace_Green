import '../models/payment_method_model.dart'
    show PaymentMethodModel, PaymentMethodType, PaymentStatus;
import '../repositories/payment_method_repository.dart';
import 'payment_integration_status.dart';

/// Client-side payment facade.
///
/// The client may manage display metadata for a saved payment method, but it
/// cannot create payment ledger entries, confirm providers, or grant Premium.
/// Those operations belong to the authenticated backend and verified
/// provider callbacks.
class PaymentService {
  static final PaymentService _instance = PaymentService._internal();
  factory PaymentService() => _instance;
  PaymentService._internal();

  final PaymentMethodRepository _paymentMethodRepository =
      PaymentMethodRepository();

  Future<PaymentResult> processSubscriptionPayment({
    required String userId,
    required PaymentMethodModel paymentMethod,
    required double amount,
    required String currency,
    required String subscriptionId,
    required bool isYearly,
  }) async {
    return PaymentResult(
      success: false,
      status: PaymentStatus.failed,
      errorMessage: const PaymentIntegrationUnavailableException(
        'Les paiements Premium doivent passer par le backend',
      ).toString(),
    );
  }

  Future<PaymentResult> confirmMobileMoneyPayment({
    required String transactionId,
    required String otp,
  }) async {
    return PaymentResult(
      success: false,
      status: PaymentStatus.failed,
      transactionId: transactionId,
      errorMessage: const PaymentIntegrationUnavailableException(
        'La confirmation Mobile Money doit passer par le backend',
      ).toString(),
    );
  }

  Future<PaymentStatus> checkTransactionStatus(String transactionId) async {
    return PaymentStatus.failed;
  }

  Future<List<PaymentMethodModel>> getUserPaymentMethods(String userId) async {
    return _paymentMethodRepository.getUserPaymentMethods(userId);
  }

  Future<PaymentMethodModel> addPaymentMethod({
    required String userId,
    required PaymentMethodType type,
    required String name,
    required bool isDefault,
    Map<String, dynamic>? additionalData,
  }) async {
    final now = DateTime.now();
    final paymentMethod = PaymentMethodModel(
      id: '',
      userId: userId,
      type: type,
      name: name,
      isDefault: isDefault,
      isActive: true,
      createdAt: now,
      updatedAt: now,
      mobileMoneyProvider: additionalData?['mobileMoneyProvider'],
      phoneNumber: additionalData?['phoneNumber'],
      cardLastFourDigits: additionalData?['cardLastFourDigits'],
      cardBrand: additionalData?['cardBrand'],
      cardHolderName: additionalData?['cardHolderName'],
      cardExpiryDate: additionalData?['cardExpiryDate'],
      bankName: additionalData?['bankName'],
      accountNumber: additionalData?['accountNumber'],
      accountHolderName: additionalData?['accountHolderName'],
    );
    return _paymentMethodRepository.addPaymentMethod(paymentMethod);
  }

  Future<void> deletePaymentMethod(String paymentMethodId) async {
    await _paymentMethodRepository.deletePaymentMethod(paymentMethodId);
  }
}

class PaymentResult {
  final bool success;
  final PaymentStatus status;
  final String? errorMessage;
  final String? transactionId;
  final String? externalTransactionId;
  final String? message;
  final bool requiresOTP;
  final String? otp;
  final BankTransferDetails? bankDetails;
  final CashPaymentDetails? cashPaymentDetails;

  PaymentResult({
    required this.success,
    required this.status,
    this.errorMessage,
    this.transactionId,
    this.externalTransactionId,
    this.message,
    this.requiresOTP = false,
    this.otp,
    this.bankDetails,
    this.cashPaymentDetails,
  });
}

class BankTransferDetails {
  final String bankName;
  final String accountNumber;
  final String accountHolderName;
  final double amount;
  final String currency;
  final String reference;

  BankTransferDetails({
    required this.bankName,
    required this.accountNumber,
    required this.accountHolderName,
    required this.amount,
    required this.currency,
    required this.reference,
  });
}

class CashPaymentDetails {
  final double amount;
  final String currency;
  final String reference;
  final List<String> paymentPoints;

  CashPaymentDetails({
    required this.amount,
    required this.currency,
    required this.reference,
    required this.paymentPoints,
  });
}
