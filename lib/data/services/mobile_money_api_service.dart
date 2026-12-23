import 'package:fin_trace/data/models/mobile_money_provider.dart';

import 'payment_integration_status.dart';

/// Point d'extension réservé aux futurs adaptateurs Mobile Money côté backend.
///
/// Aucun endpoint opérateur, PIN, OTP ou paiement n'est appelé depuis l'app
/// tant que les contrats réels, secrets et webhooks vérifiés ne sont pas prêts.
class MobileMoneyApiService {
  static const integrationStatus = PaymentIntegrations.mobileMoney;

  Never _unavailable() {
    throw const PaymentIntegrationUnavailableException('Mobile Money');
  }

  Future<String?> authenticate({
    required MobileMoneyProvider provider,
    required String phoneNumber,
    required String pin,
  }) async => _unavailable();

  Future<List<Map<String, dynamic>>> fetchTransactions({
    required MobileMoneyProvider provider,
    required String token,
    required String phoneNumber,
    DateTime? startDate,
    DateTime? endDate,
    int limit = 100,
  }) async => _unavailable();

  Future<double?> getBalance({
    required MobileMoneyProvider provider,
    required String token,
    required String phoneNumber,
  }) async => _unavailable();

  Future<Map<String, dynamic>> initiatePayment({
    required MobileMoneyProvider provider,
    required String phoneNumber,
    required double amount,
    required String currency,
    required String description,
    String? otp,
  }) async => _unavailable();

  Future<Map<String, dynamic>> confirmPayment({
    required MobileMoneyProvider provider,
    required String transactionId,
    required String otp,
  }) async => _unavailable();

  Future<Map<String, dynamic>> checkPaymentStatus({
    required MobileMoneyProvider provider,
    required String transactionId,
  }) async => _unavailable();
}
