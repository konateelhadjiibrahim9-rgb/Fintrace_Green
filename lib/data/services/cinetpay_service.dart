import 'payment_integration_status.dart';

/// Contrat préparatoire pour CinetPay.
///
/// La création de transaction, le checkout, le webhook et l'activation d'un
/// abonnement devront être exécutés par le backend après vérification de la
/// signature CinetPay. Ce service ne simule aucun de ces flux.
class CinetPayService {
  static final CinetPayService _instance = CinetPayService._internal();
  factory CinetPayService() => _instance;
  CinetPayService._internal();

  static const integrationStatus = PaymentIntegrations.cinetPay;

  static const List<Map<String, String>> operators = [
    {'name': 'Orange Money', 'code': 'orange', 'icon': '🟠'},
    {'name': 'MTN Mobile Money', 'code': 'mtn', 'icon': '🟡'},
    {'name': 'Wave', 'code': 'wave', 'icon': '🌊'},
    {'name': 'Moov', 'code': 'moov', 'icon': '🟣'},
  ];

  Never _unavailable() {
    throw const PaymentIntegrationUnavailableException('CinetPay');
  }

  Future<Map<String, dynamic>> initiatePayment({
    required String userId,
    required double amount,
    required String currency,
    required String description,
    required String operatorCode,
    String? phoneNumber,
  }) async => _unavailable();

  Future<bool> launchCheckout({
    required String transactionId,
    required double amount,
    required String currency,
    required String description,
  }) async => _unavailable();

  Future<void> handleWebhook(Map<String, dynamic> webhookData) async =>
      _unavailable();

  Future<List<Map<String, dynamic>>> getUserTransactions(String userId) async =>
      _unavailable();
}
