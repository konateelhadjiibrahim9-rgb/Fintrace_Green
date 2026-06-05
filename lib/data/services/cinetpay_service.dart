import 'dart:async';
import 'package:cinetpay/cinetpay.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../core/utils/app_logger.dart';
import '../models/subscription_model.dart';

/// Service pour gérer les paiements via CinetPay
class CinetPayService {
  static final CinetPayService _instance = CinetPayService._internal();
  factory CinetPayService() => _instance;
  CinetPayService._internal();

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // Configuration CinetPay (à remplacer par vos vraies clés)
  static const String _apiKey = 'YOUR_API_KEY'; // Clé API Sandbox
  static const String _siteId = 'YOUR_SITE_ID'; // Site ID Sandbox
  static const String _notifyUrl = 'YOUR_WEBHOOK_URL'; // URL Webhook

  // Opérateurs disponibles
  static const List<Map<String, String>> operators = [
    {'name': 'Orange Money', 'code': 'orange', 'icon': '🟠'},
    {'name': 'MTN Mobile Money', 'code': 'mtn', 'icon': '🟡'},
    {'name': 'Wave', 'code': 'wave', 'icon': '🌊'},
    {'name': 'Moov', 'code': 'moov', 'icon': '🟣'},
  ];

  /// Initialiser une transaction de paiement
  Future<Map<String, dynamic>> initiatePayment({
    required String userId,
    required double amount,
    required String currency,
    required String description,
    required String operatorCode,
    String? phoneNumber,
  }) async {
    try {
      AppLogger.info('💳 CinetPay: Initialisation paiement');
      AppLogger.info('   - Montant: $amount $currency');
      AppLogger.info('   - Opérateur: $operatorCode');

      // Générer un ID de transaction unique
      final transactionId = 'TXN_${DateTime.now().millisecondsSinceEpoch}';

      // Créer la transaction dans Firestore
      final transactionData = {
        'transactionId': transactionId,
        'userId': userId,
        'amount': amount,
        'currency': currency,
        'description': description,
        'operatorCode': operatorCode,
        'phoneNumber': phoneNumber,
        'status': 'pending',
        'createdAt': Timestamp.fromDate(DateTime.now()),
      };

      await _firestore
          .collection('cinetpay_transactions')
          .doc(transactionId)
          .set(transactionData);

      // Configuration du paiement CinetPay
      final paymentData = {
        'apikey': _apiKey,
        'site_id': _siteId,
        'transaction_id': transactionId,
        'amount': amount,
        'currency': currency,
        'description': description,
        'return_url': 'fintrace://payment/success',
        'notify_url': _notifyUrl,
        'channels': 'ALL',
        'metadata': {
          'userId': userId,
          'operatorCode': operatorCode,
        },
      };

      AppLogger.info('✅ CinetPay: Transaction créée avec ID: $transactionId');

      return {
        'success': true,
        'transactionId': transactionId,
        'paymentData': paymentData,
      };
    } catch (e) {
      AppLogger.error('❌ CinetPay: Erreur initialisation - $e');
      return {
        'success': false,
        'error': e.toString(),
      };
    }
  }

  /// Lancer le checkout CinetPay
  Future<bool> launchCheckout({
    required String transactionId,
    required double amount,
    required String currency,
    required String description,
  }) async {
    try {
      AppLogger.info('🚀 CinetPay: Lancement checkout');

      final paymentData = {
        'apikey': _apiKey,
        'site_id': _siteId,
        'transaction_id': transactionId,
        'amount': amount,
        'currency': currency,
        'description': description,
        'return_url': 'fintrace://payment/success',
        'notify_url': _notifyUrl,
        'channels': 'ALL',
      };

      // Lancer le checkout CinetPay
      final result = await CinetPayCheckout(
        title: 'FinTrace Green',
        config: paymentData,
        waitingTime: 30,
      ).pay();

      if (result['status'] == 'ACCEPTED') {
        AppLogger.info('✅ CinetPay: Paiement accepté');
        await _updateTransactionStatus(transactionId, 'completed');
        return true;
      } else {
        AppLogger.error('❌ CinetPay: Paiement refusé - ${result['status']}');
        await _updateTransactionStatus(transactionId, 'failed');
        return false;
      }
    } catch (e) {
      AppLogger.error('❌ CinetPay: Erreur checkout - $e');
      await _updateTransactionStatus(transactionId, 'error');
      return false;
    }
  }

  /// Mettre à jour le statut d'une transaction
  Future<void> _updateTransactionStatus(
    String transactionId,
    String status,
  ) async {
    try {
      await _firestore.collection('cinetpay_transactions').doc(transactionId).update({
        'status': status,
        'updatedAt': Timestamp.fromDate(DateTime.now()),
      });
    } catch (e) {
      AppLogger.error('❌ CinetPay: Erreur mise à jour statut - $e');
    }
  }

  /// Gérer le webhook de notification CinetPay
  Future<void> handleWebhook(Map<String, dynamic> webhookData) async {
    try {
      final transactionId = webhookData['cpm_trans_id'] as String?;
      final status = webhookData['cpm_trans_status'] as String?;

      if (transactionId == null || status == null) {
        AppLogger.error('❌ CinetPay: Webhook invalide');
        return;
      }

      AppLogger.info('📬 CinetPay: Webhook reçu');
      AppLogger.info('   - Transaction ID: $transactionId');
      AppLogger.info('   - Statut: $status');

      // Mettre à jour le statut de la transaction
      await _updateTransactionStatus(transactionId, status);

      // Si le paiement est réussi, mettre à jour l'abonnement
      if (status == 'ACCEPTED') {
        await _activateSubscription(transactionId);
      }
    } catch (e) {
      AppLogger.error('❌ CinetPay: Erreur webhook - $e');
    }
  }

  /// Activer l'abonnement après paiement réussi
  Future<void> _activateSubscription(String transactionId) async {
    try {
      // Récupérer la transaction
      final transactionDoc = await _firestore
          .collection('cinetpay_transactions')
          .doc(transactionId)
          .get();

      if (!transactionDoc.exists) {
        AppLogger.error('❌ CinetPay: Transaction non trouvée');
        return;
      }

      final transactionData = transactionDoc.data() as Map<String, dynamic>;
      final userId = transactionData['userId'] as String;
      final amount = transactionData['amount'] as double;

      // Mettre à jour l'abonnement utilisateur
      final subscriptionsSnapshot = await _firestore
          .collection('subscriptions')
          .where('userId', isEqualTo: userId)
          .where('status', whereIn: ['active', 'trial'])
          .get();

      // Désactiver les abonnements actifs
      for (final doc in subscriptionsSnapshot.docs) {
        await doc.reference.update({
          'status': 'cancelled',
          'updatedAt': Timestamp.fromDate(DateTime.now()),
        });
      }

      // Créer le nouvel abonnement Premium
      final now = DateTime.now();
      final endDate = now.add(const Duration(days: 30)); // 1 mois par défaut

      await _firestore.collection('subscriptions').add({
        'userId': userId,
        'tier': 'premium',
        'status': 'active',
        'startDate': Timestamp.fromDate(now),
        'endDate': Timestamp.fromDate(endDate),
        'price': amount,
        'currency': 'XOF',
        'paymentMethod': 'CinetPay',
        'transactionId': transactionId,
        'autoRenew': true,
        'createdAt': Timestamp.fromDate(now),
        'updatedAt': Timestamp.fromDate(now),
      });

      AppLogger.info('✅ CinetPay: Abonnement activé pour utilisateur $userId');
    } catch (e) {
      AppLogger.error('❌ CinetPay: Erreur activation abonnement - $e');
    }
  }

  /// Obtenir l'historique des transactions d'un utilisateur
  Future<List<Map<String, dynamic>>> getUserTransactions(String userId) async {
    try {
      final snapshot = await _firestore
          .collection('cinetpay_transactions')
          .where('userId', isEqualTo: userId)
          .orderBy('createdAt', descending: true)
          .get();

      return snapshot.docs
          .map((doc) => doc.data() as Map<String, dynamic>)
          .toList();
    } catch (e) {
      AppLogger.error('❌ CinetPay: Erreur récupération transactions - $e');
      return [];
    }
  }
}
