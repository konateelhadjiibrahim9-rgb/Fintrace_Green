import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fin_trace/data/models/subscription_model.dart';
import 'package:fin_trace/core/utils/app_logger.dart';
import 'package:fin_trace/data/services/payment_integration_status.dart';
import 'package:fin_trace/data/services/subscription_api_service.dart';

/// Client repository for subscription reads and backend-mediated mutations.
class SubscriptionRepository {
  SubscriptionRepository({SubscriptionApiService? apiService})
    : _apiService = apiService ?? SubscriptionApiService();

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final SubscriptionApiService _apiService;

  Future<SubscriptionModel?> getUserSubscription(String userId) async {
    try {
      final snapshot = await _firestore
          .collection('subscriptions')
          .where('userId', isEqualTo: userId)
          .get();
      final subscriptions = snapshot.docs
          .map((doc) => SubscriptionModel.fromFirestore(doc))
          .where(
            (subscription) =>
                (subscription.status == SubscriptionStatus.active ||
                    subscription.status == SubscriptionStatus.trial) &&
                !subscription.isExpired,
          )
          .toList();
      if (subscriptions.isEmpty) return null;
      subscriptions.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      return subscriptions.first;
    } catch (e) {
      AppLogger.error('Erreur lors de la récupération de l’abonnement', e);
      return null;
    }
  }

  Stream<SubscriptionModel?> watchUserSubscription(String userId) {
    return _firestore
        .collection('subscriptions')
        .where('userId', isEqualTo: userId)
        .snapshots()
        .map((snapshot) {
          final subscriptions = snapshot.docs
              .map((doc) => SubscriptionModel.fromFirestore(doc))
              .where(
                (subscription) =>
                    (subscription.status == SubscriptionStatus.active ||
                        subscription.status == SubscriptionStatus.trial) &&
                    !subscription.isExpired,
              )
              .toList();
          if (subscriptions.isEmpty) return null;
          subscriptions.sort((a, b) => b.createdAt.compareTo(a.createdAt));
          return subscriptions.first;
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
    throw const PaymentIntegrationUnavailableException(
      'L’activation Premium doit être validée par le backend',
    );
  }

  Future<void> updateSubscription(SubscriptionModel subscription) async {
    throw const PaymentIntegrationUnavailableException(
      'La modification d’un abonnement doit être validée par le backend',
    );
  }

  Future<void> cancelSubscription(String subscriptionId) async {
    await _apiService.cancelCurrentSubscription();
  }

  Future<void> unsubscribeAndReturnToFree(String userId) async {
    await _apiService.cancelCurrentSubscription();
  }

  Future<SubscriptionModel> startTrial(
    String userId,
    SubscriptionTier tier,
  ) async {
    throw const PaymentIntegrationUnavailableException(
      'Les essais Premium doivent être accordés par le backend',
    );
  }

  Future<bool> hasFeatureAccess(String userId, String featureName) async {
    final subscription = await getUserSubscription(userId);
    return subscription?.features[featureName] == true;
  }

  Future<void> checkAndUpdateExpiredSubscriptions() async {}
}
