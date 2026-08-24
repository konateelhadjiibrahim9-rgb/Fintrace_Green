/// Etat des connecteurs de paiement externes.
///
/// Les adaptateurs ne deviennent opérationnels qu'après configuration des
/// secrets côté backend et mise en place de webhooks signés.
enum PaymentIntegrationStatus { pendingIntegration, operational }

class PaymentIntegrationUnavailableException implements Exception {
  final String provider;

  const PaymentIntegrationUnavailableException(this.provider);

  @override
  String toString() =>
      '$provider est en attente d’intégration réelle. Aucun paiement n’a été déclenché.';
}

abstract final class PaymentIntegrations {
  static const mobileMoney = PaymentIntegrationStatus.pendingIntegration;
  static const cinetPay = PaymentIntegrationStatus.pendingIntegration;

  static bool isOperational(PaymentIntegrationStatus status) =>
      status == PaymentIntegrationStatus.operational;
}
