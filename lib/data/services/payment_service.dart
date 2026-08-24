import 'dart:async';
import 'dart:math';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/payment_method_model.dart'
    show
        PaymentMethodModel,
        PaymentMethodType,
        PaymentStatus,
        PaymentTransaction;
import '../models/mobile_money_provider.dart';
import 'mobile_money_api_service.dart';
import 'payment_integration_status.dart';
import 'package:fin_trace/core/utils/app_logger.dart';

class PaymentService {
  static final PaymentService _instance = PaymentService._internal();
  factory PaymentService() => _instance;
  PaymentService._internal();

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final MobileMoneyApiService _mobileMoneyService = MobileMoneyApiService();

  // Références aux collections
  CollectionReference get _paymentTransactionsCollection =>
      _firestore.collection('payment_transactions');

  CollectionReference get _paymentMethodsCollection =>
      _firestore.collection('payment_methods');

  // Traiter un paiement pour abonnement
  Future<PaymentResult> processSubscriptionPayment({
    required String userId,
    required PaymentMethodModel paymentMethod,
    required double amount,
    required String currency,
    required String subscriptionId,
    required bool isYearly,
  }) async {
    try {
      // No premium payment may be recorded or completed locally. Provider
      // adapters are present only as preparation until server-side, verified
      // payment integrations are delivered.
      if (!PaymentIntegrations.isOperational(PaymentIntegrations.mobileMoney)) {
        return PaymentResult(
          success: false,
          status: PaymentStatus.failed,
          errorMessage: const PaymentIntegrationUnavailableException(
            'Les paiements Premium',
          ).toString(),
          transactionId: null,
        );
      }

      // Créer la transaction initiale
      final transaction = await _createPaymentTransaction(
        userId: userId,
        paymentMethodId: paymentMethod.id,
        amount: amount,
        currency: currency,
        description: 'Abonnement Premium (${isYearly ? 'Annuel' : 'Mensuel'})',
        subscriptionId: subscriptionId,
      );

      // Traiter le paiement selon la méthode
      PaymentResult result;
      switch (paymentMethod.type) {
        case PaymentMethodType.mobileMoney:
          result = await _processMobileMoneyPayment(transaction, paymentMethod);
          break;
        case PaymentMethodType.bankCard:
          result = await _processBankCardPayment(transaction, paymentMethod);
          break;
        case PaymentMethodType.bankTransfer:
          result = await _processBankTransferPayment(
            transaction,
            paymentMethod,
          );
          break;
        case PaymentMethodType.cash:
          result = await _processCashPayment(transaction, paymentMethod);
          break;
      }

      // Mettre à jour le statut de la transaction
      await _updateTransactionStatus(
        transaction.id,
        result.status,
        result.errorMessage,
      );

      return result;
    } catch (e) {
      AppLogger.info('Erreur lors du traitement du paiement: $e');
      return PaymentResult(
        success: false,
        status: PaymentStatus.failed,
        errorMessage: 'Erreur lors du traitement du paiement: $e',
        transactionId: null,
      );
    }
  }

  // Traiter un paiement Mobile Money
  Future<PaymentResult> _processMobileMoneyPayment(
    PaymentTransaction transaction,
    PaymentMethodModel paymentMethod,
  ) async {
    try {
      // Générer un OTP pour la validation
      final otp = _generateOTP();
      final phoneNumber = paymentMethod.phoneNumber;

      if (phoneNumber == null) {
        return PaymentResult(
          success: false,
          status: PaymentStatus.failed,
          errorMessage: 'Numéro de téléphone non configuré',
          transactionId: transaction.id,
        );
      }

      // Envoyer la demande de paiement Mobile Money
      final mobileMoneyResult = await _mobileMoneyService.initiatePayment(
        provider: MobileMoneyProvider.orangeMoney, // Provider par défaut
        phoneNumber: phoneNumber,
        amount: transaction.amount,
        currency: transaction.currency,
        description: transaction.description,
      );

      if (mobileMoneyResult['success'] == true) {
        // Mettre à jour la transaction avec l'ID externe
        await _paymentTransactionsCollection.doc(transaction.id).update({
          'externalTransactionId': mobileMoneyResult['transactionId'],
          'status': PaymentStatus.processing.name,
        });

        return PaymentResult(
          success: true,
          status: PaymentStatus.processing,
          transactionId: transaction.id,
          externalTransactionId: mobileMoneyResult['transactionId'],
          requiresOTP: true,
          otp: otp,
          message:
              'Veuillez valider le paiement sur votre téléphone Mobile Money',
        );
      } else {
        return PaymentResult(
          success: false,
          status: PaymentStatus.failed,
          errorMessage: mobileMoneyResult['errorMessage']?.toString(),
          transactionId: transaction.id,
        );
      }
    } catch (e) {
      AppLogger.info('Erreur lors du paiement Mobile Money: $e');
      return PaymentResult(
        success: false,
        status: PaymentStatus.failed,
        errorMessage: 'Erreur lors du paiement Mobile Money: $e',
        transactionId: transaction.id,
      );
    }
  }

  // Traiter un paiement par carte bancaire
  Future<PaymentResult> _processBankCardPayment(
    PaymentTransaction transaction,
    PaymentMethodModel paymentMethod,
  ) async {
    try {
      // Simuler l'intégration avec un service de paiement par carte
      // Dans un environnement réel, vous utiliseriez Stripe, Paystack, etc.

      // Pour la démo, nous simulerons un succès immédiat
      await Future.delayed(const Duration(seconds: 2));

      final externalTransactionId =
          'card_${DateTime.now().millisecondsSinceEpoch}';

      await _paymentTransactionsCollection.doc(transaction.id).update({
        'externalTransactionId': externalTransactionId,
        'status': PaymentStatus.completed.name,
        'completedAt': Timestamp.fromDate(DateTime.now()),
      });

      return PaymentResult(
        success: true,
        status: PaymentStatus.completed,
        transactionId: transaction.id,
        externalTransactionId: externalTransactionId,
        message: 'Paiement par carte effectué avec succès',
      );
    } catch (e) {
      AppLogger.info('Erreur lors du paiement par carte: $e');
      return PaymentResult(
        success: false,
        status: PaymentStatus.failed,
        errorMessage: 'Erreur lors du paiement par carte: $e',
        transactionId: transaction.id,
      );
    }
  }

  // Traiter un paiement par virement bancaire
  Future<PaymentResult> _processBankTransferPayment(
    PaymentTransaction transaction,
    PaymentMethodModel paymentMethod,
  ) async {
    try {
      // Pour les virements bancaires, nous marquons comme en attente de confirmation
      await _paymentTransactionsCollection.doc(transaction.id).update({
        'status': PaymentStatus.pending.name,
      });

      return PaymentResult(
        success: true,
        status: PaymentStatus.pending,
        transactionId: transaction.id,
        message:
            'Veuillez effectuer le virement bancaire et nous confirmerons dès réception',
        bankDetails: BankTransferDetails(
          bankName: paymentMethod.bankName ?? 'Banque par défaut',
          accountNumber: paymentMethod.accountNumber ?? 'N/A',
          accountHolderName: paymentMethod.accountHolderName ?? 'N/A',
          amount: transaction.amount,
          currency: transaction.currency,
          reference: transaction.id,
        ),
      );
    } catch (e) {
      AppLogger.info('Erreur lors du traitement du virement bancaire: $e');
      return PaymentResult(
        success: false,
        status: PaymentStatus.failed,
        errorMessage: 'Erreur lors du traitement du virement bancaire: $e',
        transactionId: transaction.id,
      );
    }
  }

  // Traiter un paiement en espèces
  Future<PaymentResult> _processCashPayment(
    PaymentTransaction transaction,
    PaymentMethodModel paymentMethod,
  ) async {
    try {
      // Pour les paiements en espèces, nous marquons comme en attente de confirmation
      await _paymentTransactionsCollection.doc(transaction.id).update({
        'status': PaymentStatus.pending.name,
      });

      return PaymentResult(
        success: true,
        status: PaymentStatus.pending,
        transactionId: transaction.id,
        message:
            'Veuillez vous rendre dans un point de service pour payer en espèces',
        cashPaymentDetails: CashPaymentDetails(
          amount: transaction.amount,
          currency: transaction.currency,
          reference: transaction.id,
          paymentPoints: [
            'Agence principale - Dakar',
            'Agence de Pikine',
            'Agence de Thiès',
            'Partenaire Expresso',
          ],
        ),
      );
    } catch (e) {
      AppLogger.info('Erreur lors du traitement du paiement en espèces: $e');
      return PaymentResult(
        success: false,
        status: PaymentStatus.failed,
        errorMessage: 'Erreur lors du traitement du paiement en espèces: $e',
        transactionId: transaction.id,
      );
    }
  }

  // Confirmer un paiement Mobile Money avec OTP
  Future<PaymentResult> confirmMobileMoneyPayment({
    required String transactionId,
    required String otp,
  }) async {
    try {
      final transactionDoc = await _paymentTransactionsCollection
          .doc(transactionId)
          .get();
      if (!transactionDoc.exists) {
        return PaymentResult(
          success: false,
          status: PaymentStatus.failed,
          errorMessage: 'Transaction non trouvée',
          transactionId: transactionId,
        );
      }

      final transaction = PaymentTransaction.fromFirestore(transactionDoc);

      // Confirmer le paiement avec le service Mobile Money
      final result = await _mobileMoneyService.confirmPayment(
        provider: MobileMoneyProvider.orangeMoney, // Provider par défaut
        transactionId: transaction.externalTransactionId ?? '',
        otp: otp,
      );

      if (result['success'] == true) {
        await _paymentTransactionsCollection.doc(transactionId).update({
          'status': PaymentStatus.completed.name,
          'completedAt': Timestamp.fromDate(DateTime.now()),
        });

        return PaymentResult(
          success: true,
          status: PaymentStatus.completed,
          transactionId: transactionId,
          message: 'Paiement confirmé avec succès',
        );
      } else {
        await _paymentTransactionsCollection.doc(transactionId).update({
          'status': PaymentStatus.failed.name,
          'failureReason': result['errorMessage'] ?? 'Erreur inconnue',
        });

        return PaymentResult(
          success: false,
          status: PaymentStatus.failed,
          errorMessage: result['errorMessage'] ?? 'Erreur inconnue',
          transactionId: transactionId,
        );
      }
    } catch (e) {
      AppLogger.info('Erreur lors de la confirmation du paiement: $e');
      return PaymentResult(
        success: false,
        status: PaymentStatus.failed,
        errorMessage: 'Erreur lors de la confirmation du paiement: $e',
        transactionId: transactionId,
      );
    }
  }

  // Vérifier le statut d'une transaction
  Future<PaymentStatus> checkTransactionStatus(String transactionId) async {
    try {
      final transactionDoc = await _paymentTransactionsCollection
          .doc(transactionId)
          .get();
      if (!transactionDoc.exists) {
        return PaymentStatus.failed;
      }

      final transaction = PaymentTransaction.fromFirestore(transactionDoc);

      // Si c'est une transaction Mobile Money en cours, vérifier le statut externe
      if (transaction.status == PaymentStatus.processing &&
          transaction.externalTransactionId != null) {
        final externalStatus = await _mobileMoneyService.checkPaymentStatus(
          provider: MobileMoneyProvider.orangeMoney, // Provider par défaut
          transactionId: transaction.externalTransactionId!,
        );

        if (externalStatus['isCompleted'] == true) {
          await _paymentTransactionsCollection.doc(transactionId).update({
            'status': PaymentStatus.completed.name,
            'completedAt': Timestamp.fromDate(DateTime.now()),
          });
          return PaymentStatus.completed;
        } else if (externalStatus['isFailed'] == true) {
          await _paymentTransactionsCollection.doc(transactionId).update({
            'status': PaymentStatus.failed.name,
            'failureReason':
                externalStatus['errorMessage'] ?? 'Paiement échoué',
          });
          return PaymentStatus.failed;
        }
      }

      return transaction.status;
    } catch (e) {
      AppLogger.info('Erreur lors de la vérification du statut: $e');
      return PaymentStatus.failed;
    }
  }

  // Créer une transaction de paiement
  Future<PaymentTransaction> _createPaymentTransaction({
    required String userId,
    required String paymentMethodId,
    required double amount,
    required String currency,
    required String description,
    String? subscriptionId,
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
      subscriptionId: subscriptionId,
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
    String? errorMessage,
  ) async {
    try {
      final updateData = {
        'status': status.name,
        'updatedAt': Timestamp.fromDate(DateTime.now()),
      };

      if (status == PaymentStatus.completed) {
        updateData['completedAt'] = Timestamp.fromDate(DateTime.now());
      }

      if (errorMessage != null) {
        updateData['failureReason'] = errorMessage;
      }

      await _paymentTransactionsCollection
          .doc(transactionId)
          .update(updateData);
    } catch (e) {
      AppLogger.info('Erreur lors de la mise à jour du statut: $e');
    }
  }

  // Générer un OTP à 6 chiffres
  String _generateOTP() {
    final random = Random();
    return (100000 + random.nextInt(900000)).toString();
  }

  // Obtenir les méthodes de paiement d'un utilisateur
  Future<List<PaymentMethodModel>> getUserPaymentMethods(String userId) async {
    try {
      final snapshot = await _paymentMethodsCollection
          .where('userId', isEqualTo: userId)
          .where('isActive', isEqualTo: true)
          .orderBy('isDefault', descending: true)
          .orderBy('createdAt', descending: true)
          .get();

      return snapshot.docs
          .map((doc) => PaymentMethodModel.fromFirestore(doc))
          .toList();
    } catch (e) {
      AppLogger.info(
        'Erreur lors de la récupération des méthodes de paiement: $e',
      );
      return [];
    }
  }

  // Ajouter une méthode de paiement
  Future<PaymentMethodModel> addPaymentMethod({
    required String userId,
    required PaymentMethodType type,
    required String name,
    required bool isDefault,
    Map<String, dynamic>? additionalData,
  }) async {
    try {
      final now = DateTime.now();

      // Si c'est la méthode par défaut, désactiver les autres
      if (isDefault) {
        await _unsetDefaultPaymentMethods(userId);
      }

      final paymentMethod = PaymentMethodModel(
        id: _paymentMethodsCollection.doc().id,
        userId: userId,
        type: type,
        name: name,
        isDefault: isDefault,
        isActive: true,
        createdAt: now,
        updatedAt: now,
        mobileMoneyProvider: additionalData?['mobileMoneyProvider'],
        phoneNumber: additionalData?['phoneNumber'],
        cardLastFourDigits: additionalData?['cardLastFourDigits'],
        cardBrand: additionalData?['cardBrand'],
        cardHolderName: additionalData?['cardHolderName'],
        cardExpiryDate: additionalData?['cardExpiryDate'],
        bankName: additionalData?['bankName'],
        accountNumber: additionalData?['accountNumber'],
        accountHolderName: additionalData?['accountHolderName'],
      );

      await _paymentMethodsCollection
          .doc(paymentMethod.id)
          .set(paymentMethod.toFirestore());
      return paymentMethod;
    } catch (e) {
      AppLogger.info('Erreur lors de l\'ajout de la méthode de paiement: $e');
      rethrow;
    }
  }

  // Désactiver les méthodes de paiement par défaut
  Future<void> _unsetDefaultPaymentMethods(String userId) async {
    try {
      final snapshot = await _paymentMethodsCollection
          .where('userId', isEqualTo: userId)
          .where('isDefault', isEqualTo: true)
          .get();

      for (final doc in snapshot.docs) {
        await _paymentMethodsCollection.doc(doc.id).update({
          'isDefault': false,
          'updatedAt': Timestamp.fromDate(DateTime.now()),
        });
      }
    } catch (e) {
      AppLogger.info(
        'Erreur lors de la désactivation des méthodes par défaut: $e',
      );
    }
  }

  // Supprimer une méthode de paiement
  Future<void> deletePaymentMethod(String paymentMethodId) async {
    try {
      await _paymentMethodsCollection.doc(paymentMethodId).update({
        'isActive': false,
        'updatedAt': Timestamp.fromDate(DateTime.now()),
      });
    } catch (e) {
      AppLogger.info(
        'Erreur lors de la suppression de la méthode de paiement: $e',
      );
      rethrow;
    }
  }
}

// Classes de résultat pour les paiements
class PaymentResult {
  final bool success;
  final PaymentStatus status;
  final String? errorMessage;
  final String? transactionId;
  final String? externalTransactionId;
  final String? message;
  final bool requiresOTP;
  final String? otp;
  final BankTransferDetails? bankDetails;
  final CashPaymentDetails? cashPaymentDetails;

  PaymentResult({
    required this.success,
    required this.status,
    this.errorMessage,
    this.transactionId,
    this.externalTransactionId,
    this.message,
    this.requiresOTP = false,
    this.otp,
    this.bankDetails,
    this.cashPaymentDetails,
  });
}

class BankTransferDetails {
  final String bankName;
  final String accountNumber;
  final String accountHolderName;
  final double amount;
  final String currency;
  final String reference;

  BankTransferDetails({
    required this.bankName,
    required this.accountNumber,
    required this.accountHolderName,
    required this.amount,
    required this.currency,
    required this.reference,
  });
}

class CashPaymentDetails {
  final double amount;
  final String currency;
  final String reference;
  final List<String> paymentPoints;

  CashPaymentDetails({
    required this.amount,
    required this.currency,
    required this.reference,
    required this.paymentPoints,
  });
}
