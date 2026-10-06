import 'package:flutter_test/flutter_test.dart';
import 'package:fin_trace/data/models/subscription_model.dart';

SubscriptionModel _subscription({
  required SubscriptionTier tier,
  required SubscriptionStatus status,
}) {
  final now = DateTime.now();
  return SubscriptionModel(
    id: 'subscription-test',
    userId: 'user-test',
    tier: tier,
    status: status,
    startDate: now.subtract(const Duration(days: 1)),
    price: tier == SubscriptionTier.free ? 0 : 2500,
    currency: 'XOF',
    autoRenew: false,
    features: const {},
    createdAt: now,
    updatedAt: now,
  );
}

void main() {
  group('Subscription entitlement contract', () {
    test('un abonnement gratuit ne donne pas les droits Premium', () {
      final subscription = _subscription(
        tier: SubscriptionTier.free,
        status: SubscriptionStatus.active,
      );

      expect(subscription.isActive, isTrue);
      expect(subscription.isPremium, isFalse);
    });

    test('un abonnement Premium actif est reconnu comme Premium', () {
      final subscription = _subscription(
        tier: SubscriptionTier.premium,
        status: SubscriptionStatus.active,
      );

      expect(subscription.isActive, isTrue);
      expect(subscription.isPremium, isTrue);
    });

    test('un abonnement Premium annulé ou expiré ne donne pas les droits', () {
      for (final status in [
        SubscriptionStatus.cancelled,
        SubscriptionStatus.expired,
      ]) {
        final subscription = _subscription(
          tier: SubscriptionTier.premium,
          status: status,
        );

        expect(subscription.isActive, isFalse);
        expect(subscription.isPremium, isFalse);
      }
    });

    test('le scénario ne déclenche aucune activation côté client', () {
      final subscription = _subscription(
        tier: SubscriptionTier.premium,
        status: SubscriptionStatus.active,
      );

      // Le test ne manipule ni Firebase ni l’état d’abonnement : il vérifie
      // uniquement l’interprétation d’un état déjà fourni par le serveur.
      expect(subscription.transactionId, isNull);
    });
  });
}
