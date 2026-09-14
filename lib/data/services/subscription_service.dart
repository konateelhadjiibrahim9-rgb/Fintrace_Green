import 'dart:math' as math;
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../core/utils/app_logger.dart';
import '../models/subscription_model.dart';
import '../models/payment_method_model.dart';
import 'payment_integration_status.dart';

/// Read-only client subscription view and non-entitlement referral metadata.
///
/// Subscription and payment mutations are deliberately backend-only.
class SubscriptionService {
  static final SubscriptionService _instance = SubscriptionService._internal();
  factory SubscriptionService() => _instance;
  SubscriptionService._internal();

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  CollectionReference get _subscriptionsCollection =>
      _firestore.collection('subscriptions');

  CollectionReference get _paymentTransactionsCollection =>
      _firestore.collection('payment_transactions');

  Future<SubscriptionModel?> getCurrentSubscription(String userId) async {
    try {
      final snapshot = await _subscriptionsCollection
          .where('userId', isEqualTo: userId)
          .orderBy('createdAt', descending: true)
          .limit(1)
          .get();
      if (snapshot.docs.isEmpty) return null;

      final subscription = SubscriptionModel.fromFirestore(snapshot.docs.first);
      if (subscription.isExpired &&
          subscription.status != SubscriptionStatus.expired) {
        return subscription.copyWith(
          status: SubscriptionStatus.expired,
          updatedAt: DateTime.now(),
        );
      }
      return subscription;
    } catch (e) {
      AppLogger.info('Erreur lors de la récupération de l’abonnement: $e');
      return null;
    }
  }

  Future<SubscriptionModel> subscribeToPlan({
    required String userId,
    required SubscriptionTier tier,
    required bool isYearly,
    required PaymentMethodModel paymentMethod,
  }) async {
    throw const PaymentIntegrationUnavailableException(
      'L’activation Premium doit être validée par le backend',
    );
  }

  Future<void> cancelSubscription(String subscriptionId) async {
    throw const PaymentIntegrationUnavailableException(
      'La suspension d’un abonnement doit être validée par le backend',
    );
  }

  Future<void> toggleAutoRenew(String subscriptionId, bool autoRenew) async {
    throw const PaymentIntegrationUnavailableException(
      'La modification d’un abonnement doit être validée par le backend',
    );
  }

  Future<SubscriptionModel> startFreeTrial(String userId) async {
    throw const PaymentIntegrationUnavailableException(
      'Les essais Premium doivent être accordés par le backend',
    );
  }

  Future<bool> canStartFreeTrial(String userId) async => false;

  Future<List<PaymentTransaction>> getPaymentTransactions(String userId) async {
    try {
      final snapshot = await _paymentTransactionsCollection
          .where('userId', isEqualTo: userId)
          .orderBy('createdAt', descending: true)
          .limit(50)
          .get();
      return snapshot.docs
          .map((doc) => PaymentTransaction.fromFirestore(doc))
          .toList();
    } catch (e) {
      AppLogger.info('Erreur lors de la récupération des transactions: $e');
      return [];
    }
  }

  Future<void> checkAndUpdateExpiredSubscriptions() async {}

  /// Admin statistics are served by the authenticated backend analytics API.
  Future<Map<String, dynamic>> getSubscriptionStats() async => {};

  Future<String> generateReferralCode(String userId) async {
    final code = _generateRandomCode(8);
    await _firestore.collection('referral_codes').doc(code).set({
      'userId': userId,
      'code': code,
      'createdAt': Timestamp.fromDate(DateTime.now()),
      'used': false,
    });
    await _firestore.collection('users').doc(userId).update({
      'referralCode': code,
    });
    return code;
  }

  String _generateRandomCode(int length) {
    const chars = 'ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789';
    final random = math.Random();
    return List.generate(length, (_) => chars[random.nextInt(chars.length)])
        .join();
  }

  /// Referral rewards require an atomic server-side entitlement operation.
  Future<bool> applyReferralCode(String userId, String referralCode) async => false;

  Future<String?> getUserReferralCode(String userId) async {
    try {
      final userDoc = await _firestore.collection('users').doc(userId).get();
      if (!userDoc.exists) return null;
      return (userDoc.data() as Map<String, dynamic>)['referralCode'] as String?;
    } catch (e) {
      AppLogger.error('Erreur récupération code parrainage: $e');
      return null;
    }
  }

  Future<Map<String, dynamic>> getReferralStats(String userId) async {
    try {
      final referrals = await _firestore
          .collection('referrals')
          .where('referrerId', isEqualTo: userId)
          .get();
      return {
        'referralCount': referrals.docs.length,
        'hasReferralBonus': await getCurrentSubscription(userId) != null,
      };
    } catch (e) {
      AppLogger.error('Erreur récupération stats parrainage: $e');
      return {'referralCount': 0, 'hasReferralBonus': false};
    }
  }
}
