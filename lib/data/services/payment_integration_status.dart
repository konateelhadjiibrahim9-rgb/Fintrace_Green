import '../models/payment_method_model.dart';

/// Etat fonctionnel exposé à l'interface. Il ne remplace jamais le contrôle
/// serveur, qui reste l'autorité pour toute opération sensible.
enum PaymentMethodAvailability {
  available,
  prepared,
  temporarilyUnavailable,
}

class PaymentMethodCapability {
  final PaymentMethodAvailability availability;
  final String reason;

  const PaymentMethodCapability(this.availability, this.reason);

  bool get canInitiate => availability == PaymentMethodAvailability.available;
}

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

  static const capabilities = <PaymentMethodType, PaymentMethodCapability>{
    PaymentMethodType.mobileMoney: PaymentMethodCapability(
      PaymentMethodAvailability.prepared,
      'Intégration fournisseur en attente',
    ),
    PaymentMethodType.bankCard: PaymentMethodCapability(
      PaymentMethodAvailability.temporarilyUnavailable,
      'Connecteur serveur non configuré',
    ),
    PaymentMethodType.bankTransfer: PaymentMethodCapability(
      PaymentMethodAvailability.temporarilyUnavailable,
      'Réconciliation manuelle indisponible',
    ),
    PaymentMethodType.cash: PaymentMethodCapability(
      PaymentMethodAvailability.temporarilyUnavailable,
      'Réconciliation manuelle indisponible',
    ),
  };

  static PaymentMethodCapability forMethod(PaymentMethodType type) =>
      capabilities[type]!;
}
