import '../../core/utils/app_logger.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/subscription_model.dart';
import 'package:firebase_messaging/firebase_messaging.dart';

/// Service pour gérer les paiements manuels via Mobile Money
class ManualPaymentService {
  static final ManualPaymentService _instance = ManualPaymentService._internal();
  factory ManualPaymentService() => _instance;
  ManualPaymentService._internal();

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseMessaging _messaging = FirebaseMessaging.instance;

  // Numéros de Mobile Money officiels
  static const Map<String, String> mobileMoneyNumbers = {
    'MTN': '0554047121',
    'MOOV': '0171597355',
    'ORANGE / WAVE': '0788701817',
  };

  // Email de l'admin
  static const String adminEmail = 'konateelhadjiibrahim9@gmail.com';

  /// Crée une souscription en attente de validation manuelle
  Future<SubscriptionModel> createPendingSubscription({
    required String userId,
    required SubscriptionPlan plan,
    required bool isYearly,
    required String operator,
    required String transactionId,
  }) async {
    try {
      AppLogger.info('💰 Création souscription en attente pour utilisateur $userId');

      final price = isYearly ? plan.yearlyPrice : plan.monthlyPrice;
      final now = DateTime.now();

      // Date de fin (1 mois ou 1 an)
      final endDate = isYearly
          ? now.add(const Duration(days: 365))
          : now.add(const Duration(days: 30));

      // Créer l'abonnement avec statut pending
      final subscription = SubscriptionModel(
        id: _firestore.collection('subscriptions').doc().id,
        userId: userId,
        tier: SubscriptionTier.premium,
        status: SubscriptionStatus.pending, // Statut pending
        startDate: now,
        endDate: endDate,
        price: price,
        currency: plan.currency,
        paymentMethod: operator,
        transactionId: transactionId,
        autoRenew: false,
        features: plan.featureFlags,
        createdAt: now,
        updatedAt: now,
      );

      await _firestore
          .collection('subscriptions')
          .doc(subscription.id)
          .set(subscription.toFirestore());

      // Enregistrer les détails du paiement manuel dans pending_payments
      await _firestore.collection('pending_payments').add({
        'subscriptionId': subscription.id,
        'userId': userId,
        'operator': operator,
        'transactionId': transactionId,
        'amount': price,
        'currency': plan.currency,
        'isYearly': isYearly,
        'status': 'pending',
        'timestamp': Timestamp.fromDate(now),
      });

      // Envoyer notification à l'admin
      await _notifyAdmin(subscription, operator, transactionId);

      AppLogger.info('✅ Souscription en attente créée avec succès');
      AppLogger.info('   - ID Abonnement: ${subscription.id}');
      AppLogger.info('   - Opérateur: $operator');
      AppLogger.info('   - Transaction ID: $transactionId');

      return subscription;
    } catch (e) {
      AppLogger.error('❌ Erreur création souscription en attente: $e');
      rethrow;
    }
  }

  /// Notifie l'admin d'une nouvelle demande d'activation
  Future<void> _notifyAdmin(
    SubscriptionModel subscription,
    String operator,
    String transactionId,
  ) async {
    try {
      // Récupérer l'utilisateur admin par email
      final adminSnapshot = await _firestore
          .collection('users')
          .where('email', isEqualTo: adminEmail)
          .limit(1)
          .get();

      if (adminSnapshot.docs.isEmpty) {
        AppLogger.error('❌ Admin non trouvé avec email $adminEmail');
        return;
      }

      final adminDoc = adminSnapshot.docs.first;
      final adminData = adminDoc.data() as Map<String, dynamic>;
      final adminFcmToken = adminData['fcmToken'] as String?;

      if (adminFcmToken == null || adminFcmToken.isEmpty) {
        AppLogger.error('❌ Token FCM admin non trouvé');
        return;
      }

      // Envoyer notification FCM
      await _messaging.sendMessage(
        to: adminFcmToken,
        data: {
          'type': 'pending_subscription',
          'subscriptionId': subscription.id,
          'userId': subscription.userId,
          'operator': operator,
          'transactionId': transactionId,
          'amount': subscription.price.toString(),
        },
      );

      AppLogger.info('📱 Notification envoyée à l\'admin ($adminEmail)');
    } catch (e) {
      AppLogger.error('❌ Erreur notification admin: $e');
    }
  }

  /// Récupère toutes les souscriptions en attente (pour l'admin)
  Future<List<Map<String, dynamic>>> getPendingPayments() async {
    try {
      final snapshot = await _firestore
          .collection('pending_payments')
          .where('status', isEqualTo: 'pending')
          .orderBy('timestamp', descending: true)
          .get();

      final payments = snapshot.docs.map((doc) {
        final data = doc.data();
        data['id'] = doc.id;
        return data;
      }).toList();

      AppLogger.info('📋 ${payments.length} paiements en attente');
      return payments;
    } catch (e) {
      AppLogger.error('❌ Erreur récupération paiements en attente: $e');
      return [];
    }
  }

  /// Valide une souscription en attente (admin uniquement)
  Future<bool> validateSubscription(String paymentId) async {
    try {
      AppLogger.info('✅ Validation du paiement $paymentId');

      // Récupérer les détails du paiement
      final paymentDoc = await _firestore
          .collection('pending_payments')
          .doc(paymentId)
          .get();

      if (!paymentDoc.exists) {
        AppLogger.error('❌ Paiement non trouvé');
        return false;
      }

      final paymentData = paymentDoc.data() as Map<String, dynamic>;
      final subscriptionId = paymentData['subscriptionId'] as String;

      // Mettre à jour le statut de la souscription à active
      await _firestore.collection('subscriptions').doc(subscriptionId).update({
        'status': 'active',
        'updatedAt': Timestamp.fromDate(DateTime.now()),
      });

      // Archiver le paiement (déplacer vers archived_payments)
      await _firestore.collection('archived_payments').add({
        ...paymentData,
        'status': 'validated',
        'validatedAt': Timestamp.fromDate(DateTime.now()),
      });

      // Supprimer le paiement de pending_payments
      await _firestore.collection('pending_payments').doc(paymentId).delete();

      // Récupérer les détails de la souscription pour notifier l'utilisateur
      final subscriptionDoc = await _firestore
          .collection('subscriptions')
          .doc(subscriptionId)
          .get();

      if (subscriptionDoc.exists) {
        final subscription = SubscriptionModel.fromFirestore(
          subscriptionDoc.data()!,
          subscriptionDoc.id,
        );

        // Envoyer notification de confirmation à l'utilisateur
        await _notifyUser(subscription);
      }

      AppLogger.info('✅ Paiement validé et archivé avec succès');
      return true;
    } catch (e) {
      AppLogger.error('❌ Erreur validation paiement: $e');
      return false;
    }
  }

  /// Notifie l'utilisateur que sa souscription a été validée
  Future<void> _notifyUser(SubscriptionModel subscription) async {
    try {
      // Récupérer le token FCM de l'utilisateur
      final userDoc = await _firestore
          .collection('users')
          .doc(subscription.userId)
          .get();

      if (!userDoc.exists) {
        AppLogger.error('❌ Utilisateur non trouvé');
        return;
      }

      final userData = userDoc.data() as Map<String, dynamic>;
      final userFcmToken = userData['fcmToken'] as String?;

      if (userFcmToken == null || userFcmToken.isEmpty) {
        AppLogger.error('❌ Token FCM utilisateur non trouvé');
        return;
      }

      // Envoyer notification FCM
      await _messaging.sendMessage(
        to: userFcmToken,
        data: {
          'type': 'subscription_validated',
          'subscriptionId': subscription.id,
          'tier': subscription.tier.toString(),
          'endDate': subscription.endDate.toIso8601String(),
        },
      );

      AppLogger.info('📱 Notification de confirmation envoyée à l\'utilisateur');
    } catch (e) {
      AppLogger.error('❌ Erreur notification utilisateur: $e');
    }
  }

  /// Rejette une souscription en attente (admin uniquement)
  Future<bool> rejectSubscription(String paymentId, String reason) async {
    try {
      AppLogger.info('❌ Rejet du paiement $paymentId');

      // Récupérer les détails du paiement
      final paymentDoc = await _firestore
          .collection('pending_payments')
          .doc(paymentId)
          .get();

      if (!paymentDoc.exists) {
        AppLogger.error('❌ Paiement non trouvé');
        return false;
      }

      final paymentData = paymentDoc.data() as Map<String, dynamic>;
      final subscriptionId = paymentData['subscriptionId'] as String;

      // Mettre à jour le statut de la souscription à cancelled
      await _firestore.collection('subscriptions').doc(subscriptionId).update({
        'status': 'cancelled',
        'updatedAt': Timestamp.fromDate(DateTime.now()),
        'rejectionReason': reason,
      });

      // Archiver le paiement (déplacer vers archived_payments)
      await _firestore.collection('archived_payments').add({
        ...paymentData,
        'status': 'rejected',
        'rejectedAt': Timestamp.fromDate(DateTime.now()),
        'rejectionReason': reason,
      });

      // Supprimer le paiement de pending_payments
      await _firestore.collection('pending_payments').doc(paymentId).delete();

      AppLogger.info('❌ Paiement rejeté et archivé');
      return true;
    } catch (e) {
      AppLogger.error('❌ Erreur rejet paiement: $e');
      return false;
    }
  }

  /// Vérifie si un utilisateur est l'admin
  Future<bool> isAdmin(String userId) async {
    try {
      final userDoc = await _firestore.collection('users').doc(userId).get();
      if (!userDoc.exists) return false;

      final userData = userDoc.data() as Map<String, dynamic>;
      final userEmail = userData['email'] as String?;
      
      return userEmail == adminEmail;
    } catch (e) {
      AppLogger.error('❌ Erreur vérification admin: $e');
      return false;
    }
  }
}
