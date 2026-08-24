import 'dart:async';
import '../../core/utils/app_logger.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/payment_method_model.dart';
import '../models/subscription_model.dart';
import '../models/mobile_money_provider.dart' as mm_provider;
import '../config/payment_config.dart';
import 'payment_service.dart';
import 'mobile_money_api_service.dart';
import 'bank_card_api_service.dart';
import 'bank_transfer_service.dart';
import 'cash_payment_service.dart';
import 'payment_integration_status.dart';

/// Service unifié qui orchestre tous les types de paiement pour les abonnements Premium
/// Fournit une interface unique pour gérer Mobile Money, Cartes, Virements et Espèces
class UnifiedPaymentService {
  static final UnifiedPaymentService _instance =
      UnifiedPaymentService._internal();
  factory UnifiedPaymentService() => _instance;
  UnifiedPaymentService._internal();

  final PaymentService _paymentService = PaymentService();
  final MobileMoneyApiService _mobileMoneyService = MobileMoneyApiService();
  final BankCardApiService _bankCardService = BankCardApiService();
  final BankTransferService _bankTransferService = BankTransferService();
  final CashPaymentService _cashPaymentService = CashPaymentService();
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  /// Traiter un paiement d'abonnement avec n'importe quelle méthode
  Future<UnifiedPaymentResult> processSubscriptionPayment({
    required String userId,
    required PaymentMethodModel paymentMethod,
    required SubscriptionPlan plan,
    required bool isYearly,
    Map<String, dynamic>? metadata,
  }) async {
    try {
      if (!PaymentIntegrations.isOperational(PaymentIntegrations.mobileMoney)) {
        return UnifiedPaymentResult(
          success: false,
          paymentType: paymentMethod.type,
          errorMessage: const PaymentIntegrationUnavailableException(
            'Les paiements Premium',
          ).toString(),
          transactionId: null,
          nextAction: null,
        );
      }

      // Calculer le montant total
      final baseAmount = isYearly ? plan.yearlyPrice : plan.monthlyPrice;
      final vatAmount = baseAmount * PaymentConfig.vatRate;
      final totalAmount = baseAmount + vatAmount;

      // Créer l'ID d'abonnement
      final subscriptionId = 'sub_${DateTime.now().millisecondsSinceEpoch}';

      // Traiter selon le type de méthode de paiement
      switch (paymentMethod.type) {
        case PaymentMethodType.mobileMoney:
          return await _processMobileMoneyPayment(
            userId: userId,
            paymentMethod: paymentMethod,
            amount: totalAmount,
            currency: plan.currency,
            subscriptionId: subscriptionId,
            plan: plan,
            isYearly: isYearly,
            metadata: metadata,
          );

        case PaymentMethodType.bankCard:
          return await _processBankCardPayment(
            userId: userId,
            paymentMethod: paymentMethod,
            amount: totalAmount,
            currency: plan.currency,
            subscriptionId: subscriptionId,
            plan: plan,
            isYearly: isYearly,
            metadata: metadata,
          );

        case PaymentMethodType.bankTransfer:
          return await _processBankTransferPayment(
            userId: userId,
            paymentMethod: paymentMethod,
            amount: totalAmount,
            currency: plan.currency,
            subscriptionId: subscriptionId,
            plan: plan,
            isYearly: isYearly,
            metadata: metadata,
          );

        case PaymentMethodType.cash:
          return await _processCashPayment(
            userId: userId,
            paymentMethod: paymentMethod,
            amount: totalAmount,
            currency: plan.currency,
            subscriptionId: subscriptionId,
            plan: plan,
            isYearly: isYearly,
            metadata: metadata,
          );
      }
    } catch (e) {
      AppLogger.info('Erreur lors du traitement du paiement unifié: $e');
      return UnifiedPaymentResult(
        success: false,
        paymentType: paymentMethod.type,
        errorMessage: 'Erreur technique: $e',
        transactionId: null,
        nextAction: null,
      );
    }
  }

  /// Confirmer un paiement (pour Mobile Money principalement)
  Future<UnifiedPaymentResult> confirmPayment({
    required String transactionId,
    required String otp,
    required PaymentMethodType paymentType,
    required mm_provider.MobileMoneyProvider provider,
  }) async {
    try {
      switch (paymentType) {
        case PaymentMethodType.mobileMoney:
          final result = await _mobileMoneyService.confirmPayment(
            provider: provider,
            transactionId: transactionId,
            otp: otp,
          );

          if (result['success'] == true) {
            return UnifiedPaymentResult(
              success: true,
              paymentType: paymentType,
              transactionId: transactionId,
              message: 'Paiement confirmé avec succès',
              nextAction: PaymentNextAction.activateSubscription,
            );
          } else {
            return UnifiedPaymentResult(
              success: false,
              paymentType: paymentType,
              transactionId: transactionId,
              errorMessage: result['errorMessage'] ?? 'Erreur de confirmation',
              nextAction: PaymentNextAction.retryPayment,
            );
          }

        default:
          return UnifiedPaymentResult(
            success: false,
            paymentType: paymentType,
            transactionId: transactionId,
            errorMessage:
                'Ce type de paiement ne nécessite pas de confirmation OTP',
            nextAction: null,
          );
      }
    } catch (e) {
      AppLogger.info('Erreur lors de la confirmation du paiement: $e');
      return UnifiedPaymentResult(
        success: false,
        paymentType: paymentType,
        transactionId: transactionId,
        errorMessage: 'Erreur technique: $e',
        nextAction: PaymentNextAction.retryPayment,
      );
    }
  }

  /// Vérifier le statut d'un paiement
  Future<UnifiedPaymentStatus> checkPaymentStatus({
    required String transactionId,
    required PaymentMethodType paymentType,
  }) async {
    try {
      switch (paymentType) {
        case PaymentMethodType.mobileMoney:
          final result = await _mobileMoneyService.checkPaymentStatus(
            provider: mm_provider.MobileMoneyProvider.orangeMoney, // À adapter
            transactionId: transactionId,
          );

          return UnifiedPaymentStatus(
            status: _mapPaymentStatus(result['status'] ?? 'unknown'),
            message: result['message'] ?? 'Statut inconnu',
            isCompleted: result['isCompleted'] ?? false,
            isFailed: result['isFailed'] ?? false,
          );

        case PaymentMethodType.bankCard:
          final result = await _bankCardService.checkPaymentStatus(
            transactionId: transactionId,
          );

          return UnifiedPaymentStatus(
            status: _mapPaymentStatus(result.status),
            message: result.errorMessage ?? 'Statut inconnu',
            isCompleted: result.success,
            isFailed: !result.success,
          );

        case PaymentMethodType.bankTransfer:
          final status = await _bankTransferService.checkTransferStatus(
            transactionId,
          );

          return UnifiedPaymentStatus(
            status: _mapTransferStatus(status.status),
            message: status.message,
            isCompleted: status.status == TransferStatus.completed,
            isFailed: status.status == TransferStatus.failed,
          );

        case PaymentMethodType.cash:
          // Pour les paiements en espèces, on vérifie simplement si la transaction existe
          final transactionDoc = await _firestore
              .collection('payment_transactions')
              .doc(transactionId)
              .get();

          if (!transactionDoc.exists) {
            return UnifiedPaymentStatus(
              status: PaymentStatus.failed,
              message: 'Transaction non trouvée',
              isCompleted: false,
              isFailed: true,
            );
          }

          final data = transactionDoc.data() as Map<String, dynamic>;
          final status = PaymentStatus.values.firstWhere(
            (e) => e.name == data['status'],
            orElse: () => PaymentStatus.pending,
          );

          return UnifiedPaymentStatus(
            status: _mapCashStatus(status),
            message: 'Paiement en espèces en attente de confirmation',
            isCompleted: status == PaymentStatus.completed,
            isFailed: status == PaymentStatus.failed,
          );
      }
    } catch (e) {
      AppLogger.info('Erreur lors de la vérification du statut: $e');
      return UnifiedPaymentStatus(
        status: PaymentStatus.failed,
        message: 'Erreur technique: $e',
        isCompleted: false,
        isFailed: true,
      );
    }
  }

  /// Annuler un paiement
  Future<UnifiedPaymentResult> cancelPayment({
    required String transactionId,
    required PaymentMethodType paymentType,
    String? reason,
  }) async {
    try {
      switch (paymentType) {
        case PaymentMethodType.mobileMoney:
          // Pour Mobile Money, on met simplement à jour le statut dans Firestore
          await _firestore
              .collection('payment_transactions')
              .doc(transactionId)
              .update({'status': 'cancelled', 'cancelledAt': Timestamp.now()});

          return UnifiedPaymentResult(
            success: true,
            paymentType: paymentType,
            transactionId: transactionId,
            message: 'Paiement Mobile Money annulé',
            nextAction: null,
          );

        case PaymentMethodType.bankTransfer:
          final result = await _bankTransferService.cancelTransfer(
            transferId: transactionId,
            reason: reason ?? 'Annulation utilisateur',
          );

          return UnifiedPaymentResult(
            success: result.success,
            paymentType: paymentType,
            transactionId: transactionId,
            message: result.message ?? 'Virement annulé',
            nextAction: null,
          );

        case PaymentMethodType.cash:
          final result = await _cashPaymentService.cancelCashPayment(
            paymentId: transactionId,
            reason: reason ?? 'Annulation utilisateur',
          );

          return UnifiedPaymentResult(
            success: result.success,
            paymentType: paymentType,
            transactionId: transactionId,
            message: result.message ?? 'Paiement annulé',
            nextAction: null,
          );

        default:
          return UnifiedPaymentResult(
            success: false,
            paymentType: paymentType,
            transactionId: transactionId,
            errorMessage: 'Ce type de paiement ne peut pas être annulé',
            nextAction: null,
          );
      }
    } catch (e) {
      AppLogger.info('Erreur lors de l\'annulation du paiement: $e');
      return UnifiedPaymentResult(
        success: false,
        paymentType: paymentType,
        transactionId: transactionId,
        errorMessage: 'Erreur technique: $e',
        nextAction: null,
      );
    }
  }

  /// Obtenir les méthodes de paiement disponibles pour un utilisateur
  Future<List<PaymentMethodInfo>> getAvailablePaymentMethods(
    String userId,
  ) async {
    try {
      final userMethods = await _paymentService.getUserPaymentMethods(userId);

      return userMethods.map((method) {
        final config = _getPaymentMethodConfig(method);
        return PaymentMethodInfo(
          method: method,
          config: config,
          isAvailable: _checkMethodAvailability(method),
          fees: _calculateMethodFees(method),
          processingTime: config.processingTime,
        );
      }).toList();
    } catch (e) {
      AppLogger.info(
        'Erreur lors de la récupération des méthodes de paiement: $e',
      );
      return [];
    }
  }

  /// Valider une méthode de paiement avant utilisation
  Future<PaymentValidationResult> validatePaymentMethod({
    required PaymentMethodModel paymentMethod,
    double? amount,
  }) async {
    try {
      switch (paymentMethod.type) {
        case PaymentMethodType.mobileMoney:
          if (paymentMethod.phoneNumber == null) {
            return PaymentValidationResult(
              isValid: false,
              errors: ['Numéro de téléphone non configuré'],
            );
          }

          final provider = paymentMethod.mobileMoneyProvider;
          if (provider == null) {
            return PaymentValidationResult(
              isValid: false,
              errors: ['Provider Mobile Money non spécifié'],
            );
          }

          final config = MobileMoneyConfig.providers[provider];
          if (config != null &&
              amount != null &&
              (amount < config.minAmount || amount > config.maxAmount)) {
            return PaymentValidationResult(
              isValid: false,
              errors: [
                'Montant invalide. Min: ${config.minAmount}, Max: ${config.maxAmount}',
              ],
            );
          }

          return PaymentValidationResult(isValid: true, errors: []);

        case PaymentMethodType.bankCard:
          if (paymentMethod.cardLastFourDigits == null) {
            return PaymentValidationResult(
              isValid: false,
              errors: ['Carte bancaire non configurée'],
            );
          }

          if (amount != null &&
              (amount < BankCardConfig.minAmount ||
                  amount > BankCardConfig.maxAmount)) {
            return PaymentValidationResult(
              isValid: false,
              errors: [
                'Montant invalide. Min: ${BankCardConfig.minAmount}, Max: ${BankCardConfig.maxAmount}',
              ],
            );
          }

          return PaymentValidationResult(isValid: true, errors: []);

        case PaymentMethodType.bankTransfer:
          if (amount != null &&
              (amount < BankTransferConfig.minAmount ||
                  amount > BankTransferConfig.maxAmount)) {
            return PaymentValidationResult(
              isValid: false,
              errors: [
                'Montant invalide. Min: ${BankTransferConfig.minAmount}, Max: ${BankTransferConfig.maxAmount}',
              ],
            );
          }

          return PaymentValidationResult(isValid: true, errors: []);

        case PaymentMethodType.cash:
          if (amount != null &&
              (amount < CashPaymentConfig.minAmount ||
                  amount > CashPaymentConfig.maxAmount)) {
            return PaymentValidationResult(
              isValid: false,
              errors: [
                'Montant invalide. Min: ${CashPaymentConfig.minAmount}, Max: ${CashPaymentConfig.maxAmount}',
              ],
            );
          }

          return PaymentValidationResult(isValid: true, errors: []);
      }
    } catch (e) {
      AppLogger.info(
        'Erreur lors de la validation de la méthode de paiement: $e',
      );
      return PaymentValidationResult(
        isValid: false,
        errors: ['Erreur technique: $e'],
      );
    }
  }

  // Méthodes privées

  Future<UnifiedPaymentResult> _processMobileMoneyPayment({
    required String userId,
    required PaymentMethodModel paymentMethod,
    required double amount,
    required String currency,
    required String subscriptionId,
    required SubscriptionPlan plan,
    required bool isYearly,
    Map<String, dynamic>? metadata,
  }) async {
    final provider =
        paymentMethod.mobileMoneyProvider ??
        mm_provider.MobileMoneyProvider.orangeMoney;

    final result = await _mobileMoneyService.initiatePayment(
      provider: mm_provider.MobileMoneyProvider.values.firstWhere(
        (e) => e.name == provider.name,
        orElse: () => mm_provider.MobileMoneyProvider.orangeMoney,
      ),
      phoneNumber: paymentMethod.phoneNumber!,
      amount: amount,
      currency: currency,
      description:
          'Abonnement ${plan.name} (${isYearly ? 'Annuel' : 'Mensuel'})',
    );

    if (result['success'] == true) {
      return UnifiedPaymentResult(
        success: true,
        paymentType: PaymentMethodType.mobileMoney,
        transactionId: result['transactionId'],
        externalTransactionId: result['transactionId'],
        message: result['message'],
        requiresOTP: result['requiresOTP'] ?? false,
        otp: result['otp'],
        nextAction: PaymentNextAction.confirmOTP,
        metadata: {
          'provider': provider.name,
          'phoneNumber': paymentMethod.phoneNumber,
          'subscriptionId': subscriptionId,
          'planName': plan.name,
          'isYearly': isYearly,
          ...?metadata,
        },
      );
    } else {
      return UnifiedPaymentResult(
        success: false,
        paymentType: PaymentMethodType.mobileMoney,
        errorMessage:
            result['errorMessage'] ??
            'Erreur lors de l\'initiation du paiement',
        nextAction: PaymentNextAction.retryPayment,
      );
    }
  }

  Future<UnifiedPaymentResult> _processBankCardPayment({
    required String userId,
    required PaymentMethodModel paymentMethod,
    required double amount,
    required String currency,
    required String subscriptionId,
    required SubscriptionPlan plan,
    required bool isYearly,
    Map<String, dynamic>? metadata,
  }) async {
    // Pour les cartes bancaires, nous aurions besoin du token de la carte
    // En production, la carte serait tokenisée lors de l'ajout

    final result = await _bankCardService.initiatePayment(
      cardToken: 'stored_card_token_${paymentMethod.id}', // Token stocké
      amount: amount,
      currency: currency,
      description:
          'Abonnement ${plan.name} (${isYearly ? 'Annuel' : 'Mensuel'})',
      email: 'user@example.com', // À récupérer depuis le profil utilisateur
      metadata: {
        'subscriptionId': subscriptionId,
        'planName': plan.name,
        'isYearly': isYearly,
        ...?metadata,
      },
    );

    if (result.success) {
      return UnifiedPaymentResult(
        success: true,
        paymentType: PaymentMethodType.bankCard,
        transactionId: result.transactionId,
        externalTransactionId: result.transactionId,
        message: result.success
            ? 'Paiement par carte effectué avec succès'
            : result.errorMessage ?? 'Erreur lors du paiement',
        nextAction: PaymentNextAction.activateSubscription,
        metadata: {
          'cardBrand': paymentMethod.cardBrand,
          'lastFourDigits': paymentMethod.cardLastFourDigits,
          'subscriptionId': subscriptionId,
          'planName': plan.name,
          'isYearly': isYearly,
          ...?metadata,
        },
      );
    } else {
      return UnifiedPaymentResult(
        success: false,
        paymentType: PaymentMethodType.bankCard,
        errorMessage:
            result.errorMessage ?? 'Erreur lors du paiement par carte',
        nextAction: PaymentNextAction.retryPayment,
      );
    }
  }

  Future<UnifiedPaymentResult> _processBankTransferPayment({
    required String userId,
    required PaymentMethodModel paymentMethod,
    required double amount,
    required String currency,
    required String subscriptionId,
    required SubscriptionPlan plan,
    required bool isYearly,
    Map<String, dynamic>? metadata,
  }) async {
    final result = await _bankTransferService.initiateTransfer(
      userId: userId,
      amount: amount,
      currency: currency,
      description:
          'Abonnement ${plan.name} (${isYearly ? 'Annuel' : 'Mensuel'})',
      subscriptionId: subscriptionId,
      selectedBankId: paymentMethod.bankName,
    );

    if (result.success) {
      return UnifiedPaymentResult(
        success: true,
        paymentType: PaymentMethodType.bankTransfer,
        transactionId: result.transferId,
        reference: result.reference,
        message: result.message,
        bankDetails: result.bankDetails,
        instructions: result.instructions,
        nextAction: PaymentNextAction.waitConfirmation,
        metadata: {
          'bankName': paymentMethod.bankName,
          'accountNumber': paymentMethod.accountNumber,
          'subscriptionId': subscriptionId,
          'planName': plan.name,
          'isYearly': isYearly,
          ...?metadata,
        },
      );
    } else {
      return UnifiedPaymentResult(
        success: false,
        paymentType: PaymentMethodType.bankTransfer,
        errorMessage:
            result.errorMessage ?? 'Erreur lors de l\'initiation du virement',
        nextAction: PaymentNextAction.retryPayment,
      );
    }
  }

  Future<UnifiedPaymentResult> _processCashPayment({
    required String userId,
    required PaymentMethodModel paymentMethod,
    required double amount,
    required String currency,
    required String subscriptionId,
    required SubscriptionPlan plan,
    required bool isYearly,
    Map<String, dynamic>? metadata,
  }) async {
    final result = await _cashPaymentService.initiateCashPayment(
      userId: userId,
      amount: amount,
      currency: currency,
      description:
          'Abonnement ${plan.name} (${isYearly ? 'Annuel' : 'Mensuel'})',
      subscriptionId: subscriptionId,
    );

    if (result.success) {
      return UnifiedPaymentResult(
        success: true,
        paymentType: PaymentMethodType.cash,
        transactionId: result.paymentId,
        reference: result.reference,
        message: result.message,
        paymentPoint: result.paymentPoint,
        instructions: result.instructions,
        nextAction: PaymentNextAction.waitConfirmation,
        metadata: {
          'subscriptionId': subscriptionId,
          'planName': plan.name,
          'isYearly': isYearly,
          ...?metadata,
        },
      );
    } else {
      return UnifiedPaymentResult(
        success: false,
        paymentType: PaymentMethodType.cash,
        errorMessage:
            result.errorMessage ??
            'Erreur lors de l\'initiation du paiement en espèces',
        nextAction: PaymentNextAction.retryPayment,
      );
    }
  }

  PaymentMethodConfig _getPaymentMethodConfig(PaymentMethodModel method) {
    switch (method.type) {
      case PaymentMethodType.mobileMoney:
        final provider =
            method.mobileMoneyProvider ?? MobileMoneyProvider.orangeMoney;
        final config = MobileMoneyConfig.providers[provider]!;
        return PaymentMethodConfig(
          name: config.displayName,
          description: config.description,
          processingTime: config.processingTime,
          minAmount: config.minAmount,
          maxAmount: config.maxAmount,
          fees: config.fees,
        );

      case PaymentMethodType.bankCard:
        return PaymentMethodConfig(
          name: 'Carte bancaire',
          description: 'Paiement rapide et sécurisé par carte bancaire',
          processingTime: BankCardConfig.processingTime,
          minAmount: BankCardConfig.minAmount,
          maxAmount: BankCardConfig.maxAmount,
          fees: BankCardConfig.fees,
        );

      case PaymentMethodType.bankTransfer:
        return PaymentMethodConfig(
          name: 'Virement bancaire',
          description: 'Virement bancaire traditionnel',
          processingTime: BankTransferConfig.processingTime,
          minAmount: BankTransferConfig.minAmount,
          maxAmount: BankTransferConfig.maxAmount,
          fees: BankTransferConfig.fees,
        );

      case PaymentMethodType.cash:
        return PaymentMethodConfig(
          name: 'Paiement en espèces',
          description: 'Paiement dans nos points de service',
          processingTime: CashPaymentConfig.processingTime,
          minAmount: CashPaymentConfig.minAmount,
          maxAmount: CashPaymentConfig.maxAmount,
          fees: CashPaymentConfig.fees,
        );
    }
  }

  bool _checkMethodAvailability(PaymentMethodModel method) {
    // Vérifier si la méthode est active et disponible
    if (!method.isActive) return false;

    switch (method.type) {
      case PaymentMethodType.mobileMoney:
        return method.phoneNumber != null && method.mobileMoneyProvider != null;
      case PaymentMethodType.bankCard:
        return method.cardLastFourDigits != null &&
            method.cardExpiryDate != null &&
            method.cardExpiryDate!.isAfter(DateTime.now());
      case PaymentMethodType.bankTransfer:
        return method.bankName != null && method.accountNumber != null;
      case PaymentMethodType.cash:
        return true; // Toujours disponible
    }
  }

  double _calculateMethodFees(PaymentMethodModel method) {
    switch (method.type) {
      case PaymentMethodType.mobileMoney:
        final provider =
            method.mobileMoneyProvider ?? MobileMoneyProvider.orangeMoney;
        return MobileMoneyConfig.providers[provider]!.fees;
      case PaymentMethodType.bankCard:
        return BankCardConfig.fees;
      case PaymentMethodType.bankTransfer:
        return BankTransferConfig.fees;
      case PaymentMethodType.cash:
        return CashPaymentConfig.fees;
    }
  }

  PaymentStatus _mapPaymentStatus(String status) {
    switch (status.toLowerCase()) {
      case 'pending':
        return PaymentStatus.pending;
      case 'processing':
        return PaymentStatus.processing;
      case 'completed':
      case 'success':
        return PaymentStatus.completed;
      case 'failed':
      case 'error':
        return PaymentStatus.failed;
      default:
        return PaymentStatus.pending;
    }
  }

  PaymentStatus _mapTransferStatus(TransferStatus status) {
    switch (status) {
      case TransferStatus.pending:
        return PaymentStatus.pending;
      case TransferStatus.completed:
        return PaymentStatus.completed;
      case TransferStatus.cancelled:
        return PaymentStatus.cancelled;
      case TransferStatus.expired:
        return PaymentStatus.failed;
      case TransferStatus.failed:
        return PaymentStatus.failed;
    }
  }

  PaymentStatus _mapCashStatus(PaymentStatus status) {
    switch (status) {
      case PaymentStatus.pending:
        return PaymentStatus.pending;
      case PaymentStatus.completed:
        return PaymentStatus.completed;
      case PaymentStatus.cancelled:
        return PaymentStatus.cancelled;
      case PaymentStatus.failed:
        return PaymentStatus.failed;
      default:
        return PaymentStatus.pending;
    }
  }
}

// Classes de support pour le service unifié

class UnifiedPaymentResult {
  final bool success;
  final PaymentMethodType paymentType;
  final String? errorMessage;
  final String? transactionId;
  final String? externalTransactionId;
  final String? reference;
  final String? message;
  final bool requiresOTP;
  final String? otp;
  final BankAccount? bankDetails;
  final PaymentPoint? paymentPoint;
  final List<String>? instructions;
  final PaymentNextAction? nextAction;
  final Map<String, dynamic>? metadata;

  UnifiedPaymentResult({
    required this.success,
    required this.paymentType,
    this.errorMessage,
    this.transactionId,
    this.externalTransactionId,
    this.reference,
    this.message,
    this.requiresOTP = false,
    this.otp,
    this.bankDetails,
    this.paymentPoint,
    this.instructions,
    this.nextAction,
    this.metadata,
  });
}

class UnifiedPaymentStatus {
  final PaymentStatus status;
  final String message;
  final bool isCompleted;
  final bool isFailed;

  UnifiedPaymentStatus({
    required this.status,
    required this.message,
    required this.isCompleted,
    required this.isFailed,
  });
}

class PaymentMethodInfo {
  final PaymentMethodModel method;
  final PaymentMethodConfig config;
  final bool isAvailable;
  final double fees;
  final String processingTime;

  PaymentMethodInfo({
    required this.method,
    required this.config,
    required this.isAvailable,
    required this.fees,
    required this.processingTime,
  });
}

class PaymentMethodConfig {
  final String name;
  final String description;
  final String processingTime;
  final double minAmount;
  final double maxAmount;
  final double fees;

  PaymentMethodConfig({
    required this.name,
    required this.description,
    required this.processingTime,
    required this.minAmount,
    required this.maxAmount,
    required this.fees,
  });
}

class PaymentValidationResult {
  final bool isValid;
  final List<String> errors;

  PaymentValidationResult({required this.isValid, required this.errors});
}

enum PaymentNextAction {
  confirmOTP,
  waitConfirmation,
  activateSubscription,
  retryPayment,
  selectAnotherMethod,
}
