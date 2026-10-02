import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:dio/dio.dart';
import 'package:fin_trace/data/models/payment_method_model.dart';
import 'package:fin_trace/core/utils/app_logger.dart';
import 'package:fin_trace/data/services/api_client.dart';
import 'package:fin_trace/data/services/payment_integration_status.dart';

/// Repository for user-owned payment method metadata and read-only history.
///
/// Payment transactions are a backend-owned ledger. This repository never
/// creates or mutates a payment transaction from Flutter.
class PaymentMethodRepository {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final ApiClient _apiClient = ApiClient();

  CollectionReference get _paymentMethodsCollection =>
      _firestore.collection('paymentMethods');

  CollectionReference get _paymentTransactionsCollection =>
      _firestore.collection('payment_transactions');

  Future<Options> _authorizedOptions() => _apiClient.authenticatedOptions();

  Map<String, dynamic> _responseData(Response<dynamic> response) {
    final body = response.data;
    if (body is Map && body['success'] == true && body['data'] is Map) {
      return Map<String, dynamic>.from(body['data'] as Map);
    }
    throw StateError('Réponse moyen de paiement backend invalide.');
  }

  Map<String, dynamic> _apiPayload(PaymentMethodModel method) {
    return {
      'type': method.type.name,
      'name': method.name,
      'isDefault': method.isDefault,
      if (method.mobileMoneyProvider != null)
        'mobileMoneyProvider': method.mobileMoneyProvider!.name,
      // The backend stores only masked identifiers. No card number, CVV,
      // token or unmasked account number is ever sent from Flutter.
      if (method.phoneNumber != null) 'phoneNumber': method.phoneNumber,
      if (method.cardLastFourDigits != null)
        'cardLastFourDigits': method.cardLastFourDigits,
      if (method.cardBrand != null) 'cardBrand': method.cardBrand,
      if (method.cardHolderName != null)
        'cardHolderName': method.cardHolderName,
      if (method.bankName != null) 'bankName': method.bankName,
      if (method.accountNumber != null) 'accountNumber': method.accountNumber,
      if (method.accountHolderName != null)
        'accountHolderName': method.accountHolderName,
    };
  }

  Future<List<PaymentMethodModel>> getUserPaymentMethods(String userId) async {
    try {
      final snapshot = await _paymentMethodsCollection
          .where('userId', isEqualTo: userId)
          .where('isActive', isEqualTo: true)
          .get();

      final methods = snapshot.docs
          .map((doc) => PaymentMethodModel.fromFirestore(doc))
          .toList();
      methods.sort((a, b) {
        if (a.isDefault != b.isDefault) return a.isDefault ? -1 : 1;
        return b.createdAt.compareTo(a.createdAt);
      });
      return methods;
    } catch (e) {
      AppLogger.error(
        'Erreur lors de la récupération des moyens de paiement',
        e,
      );
      return [];
    }
  }

  Stream<List<PaymentMethodModel>> watchUserPaymentMethods(String userId) {
    return _paymentMethodsCollection
        .where('userId', isEqualTo: userId)
        .where('isActive', isEqualTo: true)
        .snapshots()
        .map((snapshot) {
          final methods = snapshot.docs
              .map((doc) => PaymentMethodModel.fromFirestore(doc))
              .toList();
          methods.sort((a, b) {
            if (a.isDefault != b.isDefault) return a.isDefault ? -1 : 1;
            return b.createdAt.compareTo(a.createdAt);
          });
          return methods;
        });
  }

  Future<PaymentMethodModel?> getDefaultPaymentMethod(String userId) async {
    try {
      final snapshot = await _paymentMethodsCollection
          .where('userId', isEqualTo: userId)
          .where('isDefault', isEqualTo: true)
          .where('isActive', isEqualTo: true)
          .limit(1)
          .get();
      if (snapshot.docs.isEmpty) return null;
      return PaymentMethodModel.fromFirestore(snapshot.docs.first);
    } catch (e) {
      AppLogger.error(
        'Erreur lors de la récupération du moyen de paiement par défaut',
        e,
      );
      return null;
    }
  }

  Future<PaymentMethodModel> addPaymentMethod(
    PaymentMethodModel paymentMethod,
  ) async {
    final response = await _apiClient.post(
      '/payments/methods/user',
      data: _apiPayload(paymentMethod),
      options: await _authorizedOptions(),
    );
    return PaymentMethodModel.fromJson(_responseData(response));
  }

  Future<void> updatePaymentMethod(PaymentMethodModel paymentMethod) async {
    final response = await _apiClient.put(
      '/payments/methods/user/${paymentMethod.id}',
      data: _apiPayload(paymentMethod),
      options: await _authorizedOptions(),
    );
    _responseData(response);
  }

  Future<void> deletePaymentMethod(String paymentMethodId) async {
    await _apiClient.delete(
      '/payments/methods/user/$paymentMethodId',
      options: await _authorizedOptions(),
    );
  }

  Future<void> setDefaultPaymentMethod(
    String userId,
    String paymentMethodId,
  ) async {
    final response = await _apiClient.post(
      '/payments/methods/user/$paymentMethodId/default',
      options: await _authorizedOptions(),
    );
    _responseData(response);
  }

  Future<PaymentTransaction> createPaymentTransaction({
    required String userId,
    required String paymentMethodId,
    required double amount,
    required String currency,
    required String description,
    String? subscriptionId,
    String? partnerId,
  }) async {
    throw const PaymentIntegrationUnavailableException(
      'Les écritures de paiement doivent passer par le backend',
    );
  }

  Future<void> updatePaymentTransactionStatus({
    required String transactionId,
    required PaymentStatus status,
    String? externalTransactionId,
    String? failureReason,
  }) async {
    throw const PaymentIntegrationUnavailableException(
      'La mise à jour des paiements doit passer par le backend',
    );
  }

  Future<List<PaymentTransaction>> getUserPaymentTransactions(
    String userId,
  ) async {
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
      AppLogger.error(
        'Erreur lors de la récupération des transactions de paiement',
        e,
      );
      return [];
    }
  }

  Future<PaymentTransaction?> getPaymentTransaction(
    String transactionId,
  ) async {
    try {
      final doc = await _paymentTransactionsCollection.doc(transactionId).get();
      if (!doc.exists) return null;
      return PaymentTransaction.fromFirestore(doc);
    } catch (e) {
      AppLogger.error(
        'Erreur lors de la récupération de la transaction de paiement',
        e,
      );
      return null;
    }
  }

  Future<Map<String, dynamic>> processPayment({
    required PaymentMethodModel paymentMethod,
    required double amount,
    required String description,
  }) async {
    final capability = PaymentIntegrations.forMethod(paymentMethod.type);
    return {
      'success': false,
      'message': PaymentIntegrationUnavailableException(
        'Le paiement doit passer par le backend (${capability.reason})',
      ).toString(),
    };
  }
}
