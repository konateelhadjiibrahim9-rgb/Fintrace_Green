import 'dart:async';
import '../../core/utils/app_logger.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/subscription_model.dart';
import '../models/payment_method_model.dart';

class SubscriptionService {
  static final SubscriptionService _instance = SubscriptionService._internal();
  factory SubscriptionService() => _instance;
  SubscriptionService._internal();

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // Références aux collections
  CollectionReference get _subscriptionsCollection =>
      _firestore.collection('subscriptions');

  CollectionReference get _paymentTransactionsCollection =>
      _firestore.collection('payment_transactions');

  // Obtenir l'abonnement actuel de l'utilisateur
  Future<SubscriptionModel?> getCurrentSubscription(String userId) async {
    try {
      final snapshot = await _subscriptionsCollection
          .where('userId', isEqualTo: userId)
          .orderBy('createdAt', descending: true)
          .limit(1)
          .get();

      if (snapshot.docs.isEmpty) {
        // Créer un abonnement gratuit par défaut
        return await _createDefaultSubscription(userId);
      }

      final subscription = SubscriptionModel.fromFirestore(snapshot.docs.first);

      // Vérifier si l'abonnement est expiré et le mettre à jour
      if (subscription.isExpired &&
          subscription.status != SubscriptionStatus.expired) {
        final updatedSubscription = subscription.copyWith(
          status: SubscriptionStatus.expired,
          updatedAt: DateTime.now(),
        );
        await _updateSubscription(updatedSubscription);
        return updatedSubscription;
      }

      return subscription;
    } catch (e) {
      AppLogger.info('Erreur lors de la récupération de l\'abonnement: $e');
      return null;
    }
  }

  // Créer un abonnement gratuit par défaut
  Future<SubscriptionModel> _createDefaultSubscription(String userId) async {
    final now = DateTime.now();
    final subscription = SubscriptionModel(
      id: _subscriptionsCollection.doc().id,
      userId: userId,
      tier: SubscriptionTier.free,
      status: SubscriptionStatus.active,
      startDate: now,
      price: 0,
      currency: 'XOF',
      autoRenew: false,
      features: SubscriptionPlan.getAvailablePlans()
          .firstWhere((plan) => plan.tier == SubscriptionTier.free)
          .featureFlags,
      createdAt: now,
      updatedAt: now,
    );

    await _subscriptionsCollection
        .doc(subscription.id)
        .set(subscription.toFirestore());
    return subscription;
  }

  // Mettre à jour un abonnement
  Future<void> _updateSubscription(SubscriptionModel subscription) async {
    try {
      await _subscriptionsCollection
          .doc(subscription.id)
          .update(subscription.toFirestore());
    } catch (e) {
      AppLogger.info('Erreur lors de la mise à jour de l\'abonnement: $e');
      rethrow;
    }
  }

  // Souscrire à un plan Premium
  Future<SubscriptionModel> subscribeToPlan({
    required String userId,
    required SubscriptionTier tier,
    required bool isYearly,
    required PaymentMethodModel paymentMethod,
  }) async {
    try {
      final plan = SubscriptionPlan.getAvailablePlans().firstWhere(
        (p) => p.tier == tier,
      );

      final price = isYearly ? plan.yearlyPrice : plan.monthlyPrice;
      final now = DateTime.now();

      // Calculer la date de fin
      DateTime endDate;
      if (tier == SubscriptionTier.free) {
        endDate = now.add(
          const Duration(days: 365 * 100),
        ); // Essentiellement illimité
      } else {
        endDate = isYearly
            ? now.add(const Duration(days: 365))
            : now.add(const Duration(days: 30));
      }

      // Créer la transaction de paiement
      final transaction = await _createPaymentTransaction(
        userId: userId,
        paymentMethodId: paymentMethod.id,
        amount: price,
        currency: plan.currency,
        description:
            'Abonnement ${plan.name} (${isYearly ? 'Annuel' : 'Mensuel'})',
      );

      // Désactiver les anciens abonnements
      await _deactivatePreviousSubscriptions(userId);

      // Créer le nouvel abonnement
      final subscription = SubscriptionModel(
        id: _subscriptionsCollection.doc().id,
        userId: userId,
        tier: tier,
        status: SubscriptionStatus.active,
        startDate: now,
        endDate: endDate,
        price: price,
        currency: plan.currency,
        paymentMethod: paymentMethod.displayName,
        transactionId: transaction.id,
        autoRenew: true,
        features: plan.featureFlags,
        createdAt: now,
        updatedAt: now,
      );

      await _subscriptionsCollection
          .doc(subscription.id)
          .set(subscription.toFirestore());

      // Mettre à jour le statut de la transaction
      await _updateTransactionStatus(transaction.id, PaymentStatus.completed);

      return subscription;
    } catch (e) {
      AppLogger.info('Erreur lors de la souscription: $e');
      rethrow;
    }
  }

  // Désactiver les abonnements précédents
  Future<void> _deactivatePreviousSubscriptions(String userId) async {
    try {
      final snapshot = await _subscriptionsCollection
          .where('userId', isEqualTo: userId)
          .where(
            'status',
            whereIn: [
              SubscriptionStatus.active.name,
              SubscriptionStatus.trial.name,
            ],
          )
          .get();

      for (final doc in snapshot.docs) {
        await _subscriptionsCollection.doc(doc.id).update({
          'status': SubscriptionStatus.cancelled.name,
          'updatedAt': Timestamp.fromDate(DateTime.now()),
        });
      }
    } catch (e) {
      AppLogger.info(
        'Erreur lors de la désactivation des abonnements précédents: $e',
      );
    }
  }

  // Créer une transaction de paiement
  Future<PaymentTransaction> _createPaymentTransaction({
    required String userId,
    required String paymentMethodId,
    required double amount,
    required String currency,
    required String description,
  }) async {
    final now = DateTime.now();
    final transaction = PaymentTransaction(
      id: _paymentTransactionsCollection.doc().id,
      userId: userId,
      paymentMethodId: paymentMethodId,
      amount: amount,
      currency: currency,
      description: description,
      status: PaymentStatus.pending,
      createdAt: now,
    );

    await _paymentTransactionsCollection
        .doc(transaction.id)
        .set(transaction.toFirestore());
    return transaction;
  }

  // Mettre à jour le statut d'une transaction
  Future<void> _updateTransactionStatus(
    String transactionId,
    PaymentStatus status,
  ) async {
    try {
      await _paymentTransactionsCollection.doc(transactionId).update({
        'status': status.name,
        'completedAt': status == PaymentStatus.completed
            ? Timestamp.fromDate(DateTime.now())
            : null,
        'updatedAt': Timestamp.fromDate(DateTime.now()),
      });
    } catch (e) {
      AppLogger.info(
        'Erreur lors de la mise à jour du statut de la transaction: $e',
      );
    }
  }

  // Annuler un abonnement
  Future<void> cancelSubscription(String subscriptionId) async {
    try {
      await _subscriptionsCollection.doc(subscriptionId).update({
        'status': SubscriptionStatus.cancelled.name,
        'autoRenew': false,
        'updatedAt': Timestamp.fromDate(DateTime.now()),
      });
    } catch (e) {
      AppLogger.info('Erreur lors de l\'annulation de l\'abonnement: $e');
      rethrow;
    }
  }

  // Activer/désactiver le renouvellement automatique
  Future<void> toggleAutoRenew(String subscriptionId, bool autoRenew) async {
    try {
      await _subscriptionsCollection.doc(subscriptionId).update({
        'autoRenew': autoRenew,
        'updatedAt': Timestamp.fromDate(DateTime.now()),
      });
    } catch (e) {
      AppLogger.info(
        'Erreur lors de la modification du renouvellement automatique: $e',
      );
      rethrow;
    }
  }

  // Démarrer un essai gratuit
  Future<SubscriptionModel> startFreeTrial(String userId) async {
    try {
      final now = DateTime.now();
      final trialEndDate = now.add(
        const Duration(days: 14),
      ); // 14 jours d'essai

      // Désactiver les abonnements précédents
      await _deactivatePreviousSubscriptions(userId);

      final plan = SubscriptionPlan.getAvailablePlans().firstWhere(
        (p) => p.tier == SubscriptionTier.premium,
      );

      final subscription = SubscriptionModel(
        id: _subscriptionsCollection.doc().id,
        userId: userId,
        tier: SubscriptionTier.premium,
        status: SubscriptionStatus.trial,
        startDate: now,
        endDate: trialEndDate,
        trialEndDate: trialEndDate,
        price: 0,
        currency: 'XOF',
        autoRenew: false,
        features: plan.featureFlags,
        createdAt: now,
        updatedAt: now,
      );

      await _subscriptionsCollection
          .doc(subscription.id)
          .set(subscription.toFirestore());
      return subscription;
    } catch (e) {
      AppLogger.info('Erreur lors du démarrage de l\'essai gratuit: $e');
      rethrow;
    }
  }

  // Vérifier si l'utilisateur peut démarrer un essai gratuit
  Future<bool> canStartFreeTrial(String userId) async {
    try {
      final snapshot = await _subscriptionsCollection
          .where('userId', isEqualTo: userId)
          .where('status', isEqualTo: SubscriptionStatus.trial.name)
          .get();

      return snapshot.docs.isEmpty;
    } catch (e) {
      AppLogger.info(
        'Erreur lors de la vérification de l\'éligibilité à l\'essai: $e',
      );
      return false;
    }
  }

  // Obtenir l'historique des transactions de paiement
  Future<List<PaymentTransaction>> getPaymentTransactions(String userId) async {
    try {
      final snapshot = await _paymentTransactionsCollection
          .where('userId', isEqualTo: userId)
          .orderBy('createdAt', descending: true)
          .get();

      return snapshot.docs
          .map((doc) => PaymentTransaction.fromFirestore(doc))
          .toList();
    } catch (e) {
      AppLogger.info('Erreur lors de la récupération des transactions: $e');
      return [];
    }
  }

  // Vérifier les abonnements expirés et les mettre à jour (tâche planifiée)
  Future<void> checkAndUpdateExpiredSubscriptions() async {
    try {
      final now = DateTime.now();
      final snapshot = await _subscriptionsCollection
          .where(
            'status',
            whereIn: [
              SubscriptionStatus.active.name,
              SubscriptionStatus.trial.name,
            ],
          )
          .where('endDate', isLessThan: Timestamp.fromDate(now))
          .get();

      for (final doc in snapshot.docs) {
        await _subscriptionsCollection.doc(doc.id).update({
          'status': SubscriptionStatus.expired.name,
          'updatedAt': Timestamp.fromDate(now),
        });
      }
    } catch (e) {
      AppLogger.info(
        'Erreur lors de la vérification des abonnements expirés: $e',
      );
    }
  }

  // Obtenir les statistiques d'abonnement pour l'admin
  Future<Map<String, dynamic>> getSubscriptionStats() async {
    try {
      final snapshot = await _subscriptionsCollection.get();

      final stats = <String, int>{};
      for (final tier in SubscriptionTier.values) {
        stats[tier.name] = 0;
      }

      for (final status in SubscriptionStatus.values) {
        stats[status.name] = 0;
      }

      for (final doc in snapshot.docs) {
        final data = doc.data() as Map<String, dynamic>;
        final tier = data['tier'] as String? ?? 'free';
        final status = data['status'] as String? ?? 'expired';

        stats[tier] = (stats[tier] ?? 0) + 1;
        stats[status] = (stats[status] ?? 0) + 1;
      }

      return stats;
    } catch (e) {
      AppLogger.info('Erreur lors de la récupération des statistiques: $e');
      return {};
    }
  }

  // SIMULATION: Activer Premium sans paiement réel (pour tests)
  Future<SubscriptionModel> simulatePremiumSubscription({
    required String userId,
    required bool isYearly,
  }) async {
    try {
      AppLogger.info('🧪 SIMULATION: Activation Premium pour tests');

      final plan = SubscriptionPlan.getAvailablePlans().firstWhere(
        (p) => p.tier == SubscriptionTier.premium,
      );

      final price = isYearly ? plan.yearlyPrice : plan.monthlyPrice;
      final now = DateTime.now();

      // Date de fin (1 mois ou 1 an)
      final endDate = isYearly
          ? now.add(const Duration(days: 365))
          : now.add(const Duration(days: 30));

      // Désactiver les anciens abonnements
      await _deactivatePreviousSubscriptions(userId);

      // Créer un ID de transaction simulée
      final simulatedTransactionId = 'SIMULATED_${now.millisecondsSinceEpoch}';

      // Créer l'abonnement Premium simulé
      final subscription = SubscriptionModel(
        id: _subscriptionsCollection.doc().id,
        userId: userId,
        tier: SubscriptionTier.premium,
        status: SubscriptionStatus.active,
        startDate: now,
        endDate: endDate,
        price: price,
        currency: plan.currency,
        paymentMethod: 'SIMULATION (Test)',
        transactionId: simulatedTransactionId,
        autoRenew: false, // Pas de renouvellement auto en simulation
        features: plan.featureFlags,
        createdAt: now,
        updatedAt: now,
      );

      await _subscriptionsCollection
          .doc(subscription.id)
          .set(subscription.toFirestore());

      // Créer une transaction simulée "complétée" (optionnel - ne bloque pas si échec)
      try {
        final transaction = PaymentTransaction(
          id: simulatedTransactionId,
          userId: userId,
          paymentMethodId: 'simulation',
          amount: price,
          currency: plan.currency,
          description:
              '[SIMULATION] Abonnement ${plan.name} (${isYearly ? 'Annuel' : 'Mensuel'})',
          status: PaymentStatus.completed,
          createdAt: now,
          completedAt: now,
        );

        await _paymentTransactionsCollection
            .doc(transaction.id)
            .set(transaction.toFirestore());
      } catch (e) {
        // Ignorer l'erreur de permission - l'abonnement est déjà créé
        AppLogger.info(
          '⚠️ SIMULATION: Transaction non sauvegardée (permission) - $e',
        );
      }

      AppLogger.info('✅ SIMULATION: Premium activé avec succès!');
      AppLogger.info('   - ID Abonnement: ${subscription.id}');
      AppLogger.info('   - Valide jusqu\'au: $endDate');

      return subscription;
    } catch (e) {
      AppLogger.info('❌ SIMULATION: Erreur - $e');
      rethrow;
    }
  }
}
