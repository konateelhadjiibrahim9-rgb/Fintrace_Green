import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fin_trace/data/models/subscription_model.dart';
import 'package:fin_trace/core/utils/app_logger.dart';

class SubscriptionRepository {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  Future<SubscriptionModel?> getUserSubscription(String userId) async {
    try {
      final querySnapshot = await _firestore
          .collection('subscriptions')
          .where('userId', isEqualTo: userId)
          .get();

      if (querySnapshot.docs.isEmpty) {
        return null;
      }

      // Convertir et filtrer les abonnements actifs ou en essai
      final activeSubscriptions = querySnapshot.docs
          .map((doc) => SubscriptionModel.fromFirestore(doc))
          .where(
            (sub) =>
                sub.status == SubscriptionStatus.active ||
                sub.status == SubscriptionStatus.trial,
          )
          .toList();

      if (activeSubscriptions.isEmpty) {
        return null;
      }

      // Trier par createdAt descendant et retourner le plus récent
      activeSubscriptions.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      return activeSubscriptions.first;
    } catch (e) {
      AppLogger.error('Erreur lors de la récupération de l\'abonnement', e);
      return null;
    }
  }

  Stream<SubscriptionModel?> watchUserSubscription(String userId) {
    return _firestore
        .collection('subscriptions')
        .where('userId', isEqualTo: userId)
        .snapshots()
        .map((snapshot) {
          if (snapshot.docs.isEmpty) {
            AppLogger.info(
              'Aucun abonnement trouvé pour l\'utilisateur: $userId',
            );
            return null;
          }

          final subscriptions = snapshot.docs
              .map((doc) => SubscriptionModel.fromFirestore(doc))
              .toList();

          AppLogger.info('Abonnements trouvés: ${subscriptions.length}');
          for (final sub in subscriptions) {
            AppLogger.info(
              '  - Tier: ${sub.tier.name}, Status: ${sub.status.name}',
            );
          }

          // Filtrer pour ne garder que les abonnements actifs ou en essai
          final activeSubscriptions = subscriptions
              .where(
                (sub) =>
                    sub.status == SubscriptionStatus.active ||
                    sub.status == SubscriptionStatus.trial,
              )
              .toList();

          AppLogger.info('Abonnements actifs: ${activeSubscriptions.length}');

          if (activeSubscriptions.isEmpty) {
            AppLogger.info('Aucun abonnement actif → retourne null');
            return null;
          }

          activeSubscriptions.sort(
            (a, b) => b.createdAt.compareTo(a.createdAt),
          );

          final result = activeSubscriptions.first;
          AppLogger.info(
            'Abonnement retourné: Tier=${result.tier.name}, Status=${result.status.name}, isPremium=${result.isPremium}',
          );

          return result;
        });
  }

  Future<SubscriptionModel> createSubscription({
    required String userId,
    required SubscriptionTier tier,
    required double price,
    required String currency,
    required String paymentMethodId,
    required String transactionId,
    bool isYearly = false,
  }) async {
    try {
      final now = DateTime.now();
      final endDate = isYearly
          ? now.add(const Duration(days: 365))
          : now.add(const Duration(days: 30));

      final plan = SubscriptionPlan.getAvailablePlans().firstWhere(
        (p) => p.tier == tier,
      );

      final subscription = SubscriptionModel(
        id: '',
        userId: userId,
        tier: tier,
        status: SubscriptionStatus.active,
        startDate: now,
        endDate: endDate,
        trialEndDate: null,
        price: price,
        currency: currency,
        paymentMethod: paymentMethodId,
        transactionId: transactionId,
        autoRenew: true,
        features: plan.featureFlags,
        createdAt: now,
        updatedAt: now,
      );

      final docRef = await _firestore
          .collection('subscriptions')
          .add(subscription.toFirestore());

      AppLogger.info('Abonnement créé: ${docRef.id}');
      return subscription.copyWith(id: docRef.id);
    } catch (e) {
      AppLogger.error('Erreur lors de la création de l\'abonnement', e);
      rethrow;
    }
  }

  Future<void> updateSubscription(SubscriptionModel subscription) async {
    try {
      await _firestore
          .collection('subscriptions')
          .doc(subscription.id)
          .update(
            subscription.copyWith(updatedAt: DateTime.now()).toFirestore(),
          );

      AppLogger.info('Abonnement mis à jour: ${subscription.id}');
    } catch (e) {
      AppLogger.error('Erreur lors de la mise à jour de l\'abonnement', e);
      rethrow;
    }
  }

  Future<void> cancelSubscription(String subscriptionId) async {
    try {
      await _firestore.collection('subscriptions').doc(subscriptionId).update({
        'status': SubscriptionStatus.cancelled.name,
        'autoRenew': false,
        'updatedAt': Timestamp.fromDate(DateTime.now()),
      });

      AppLogger.info('Abonnement annulé: $subscriptionId');
    } catch (e) {
      AppLogger.error('Erreur lors de l\'annulation de l\'abonnement', e);
      rethrow;
    }
  }

  /// Désabonne complètement l'utilisateur et le fait revenir au mode gratuit
  /// Supprime l'abonnement actuel (Premium ou essai)
  Future<void> unsubscribeAndReturnToFree(String userId) async {
    try {
      AppLogger.info('🔄 Début du désabonnement pour l\'utilisateur: $userId');

      // Récupérer l'abonnement actuel
      final querySnapshot = await _firestore
          .collection('subscriptions')
          .where('userId', isEqualTo: userId)
          .where(
            'status',
            whereIn: [
              SubscriptionStatus.active.name,
              SubscriptionStatus.trial.name,
            ],
          )
          .get();

      if (querySnapshot.docs.isEmpty) {
        AppLogger.info(
          '⚠️ Aucun abonnement actif trouvé pour l\'utilisateur: $userId',
        );
        return;
      }

      AppLogger.info(
        '📋 ${querySnapshot.docs.length} abonnement(s) actif(s) trouvé(s)',
      );

      // Annuler tous les abonnements actifs
      for (final doc in querySnapshot.docs) {
        final data = doc.data();
        AppLogger.info(
          '  Avant: ID=${doc.id}, Status=${data['status']}, Tier=${data['tier']}',
        );

        await doc.reference.update({
          'status': SubscriptionStatus.cancelled.name,
          'autoRenew': false,
          'endDate': Timestamp.fromDate(DateTime.now()),
          'updatedAt': Timestamp.fromDate(DateTime.now()),
        });

        AppLogger.info('  ✅ Abonnement ${doc.id} marqué comme cancelled');
      }

      AppLogger.info('✅ Utilisateur $userId est revenu au mode gratuit');
    } catch (e) {
      AppLogger.error('❌ Erreur lors du désabonnement', e);
      rethrow;
    }
  }

  Future<SubscriptionModel> startTrial(
    String userId,
    SubscriptionTier tier,
  ) async {
    try {
      final now = DateTime.now();
      final trialEndDate = now.add(const Duration(days: 15));

      final plan = SubscriptionPlan.getAvailablePlans().firstWhere(
        (p) => p.tier == tier,
      );

      final subscription = SubscriptionModel(
        id: '',
        userId: userId,
        tier: tier,
        status: SubscriptionStatus.trial,
        startDate: now,
        trialEndDate: trialEndDate,
        price: 0,
        currency: 'XOF',
        autoRenew: false,
        features: plan.featureFlags,
        createdAt: now,
        updatedAt: now,
      );

      final docRef = await _firestore
          .collection('subscriptions')
          .add(subscription.toFirestore());

      AppLogger.info('Période d\'essai démarrée: ${docRef.id}');
      return subscription.copyWith(id: docRef.id);
    } catch (e) {
      AppLogger.error('Erreur lors du démarrage de la période d\'essai', e);
      rethrow;
    }
  }

  Future<bool> hasFeatureAccess(String userId, String featureName) async {
    try {
      final subscription = await getUserSubscription(userId);
      if (subscription == null) return false;

      return subscription.features[featureName] == true;
    } catch (e) {
      AppLogger.error(
        'Erreur lors de la vérification de l\'accès à la fonctionnalité',
        e,
      );
      return false;
    }
  }

  Future<void> checkAndUpdateExpiredSubscriptions() async {
    try {
      final now = DateTime.now();
      final querySnapshot = await _firestore
          .collection('subscriptions')
          .where('status', isEqualTo: SubscriptionStatus.active.name)
          .where('endDate', isLessThan: Timestamp.fromDate(now))
          .get();

      for (var doc in querySnapshot.docs) {
        await doc.reference.update({
          'status': SubscriptionStatus.expired.name,
          'updatedAt': Timestamp.fromDate(now),
        });
      }

      if (querySnapshot.docs.isNotEmpty) {
        AppLogger.info(
          '${querySnapshot.docs.length} abonnements expirés mis à jour',
        );
      }
    } catch (e) {
      AppLogger.error(
        'Erreur lors de la vérification des abonnements expirés',
        e,
      );
    }
  }
}
