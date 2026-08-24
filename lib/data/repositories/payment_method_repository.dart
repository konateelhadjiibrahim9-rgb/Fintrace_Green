import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fin_trace/data/models/payment_method_model.dart';
import 'package:fin_trace/core/utils/app_logger.dart';
import 'package:fin_trace/data/services/payment_integration_status.dart';

class PaymentMethodRepository {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  Future<List<PaymentMethodModel>> getUserPaymentMethods(String userId) async {
    try {
      final querySnapshot = await _firestore
          .collection('paymentMethods')
          .where('userId', isEqualTo: userId)
          .where('isActive', isEqualTo: true)
          .get();

      final paymentMethods = querySnapshot.docs
          .map((doc) => PaymentMethodModel.fromFirestore(doc))
          .toList();

      paymentMethods.sort((a, b) {
        if (a.isDefault != b.isDefault) {
          return a.isDefault ? -1 : 1;
        }
        return b.createdAt.compareTo(a.createdAt);
      });

      return paymentMethods;
    } catch (e) {
      AppLogger.error(
        'Erreur lors de la récupération des moyens de paiement',
        e,
      );
      return [];
    }
  }

  Stream<List<PaymentMethodModel>> watchUserPaymentMethods(String userId) {
    return _firestore
        .collection('paymentMethods')
        .where('userId', isEqualTo: userId)
        .where('isActive', isEqualTo: true)
        .snapshots()
        .map((snapshot) {
          final paymentMethods = snapshot.docs
              .map((doc) => PaymentMethodModel.fromFirestore(doc))
              .toList();

          paymentMethods.sort((a, b) {
            if (a.isDefault != b.isDefault) {
              return a.isDefault ? -1 : 1;
            }
            return b.createdAt.compareTo(a.createdAt);
          });

          return paymentMethods;
        });
  }

  Future<PaymentMethodModel?> getDefaultPaymentMethod(String userId) async {
    try {
      final querySnapshot = await _firestore
          .collection('paymentMethods')
          .where('userId', isEqualTo: userId)
          .where('isDefault', isEqualTo: true)
          .where('isActive', isEqualTo: true)
          .limit(1)
          .get();

      if (querySnapshot.docs.isEmpty) return null;

      return PaymentMethodModel.fromFirestore(querySnapshot.docs.first);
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
    try {
      if (paymentMethod.isDefault) {
        await _unsetAllDefaultPaymentMethods(paymentMethod.userId);
      }

      final docRef = await _firestore
          .collection('paymentMethods')
          .add(paymentMethod.toFirestore());

      AppLogger.info('Moyen de paiement ajouté: ${docRef.id}');
      return paymentMethod.copyWith(id: docRef.id);
    } catch (e) {
      AppLogger.error('Erreur lors de l\'ajout du moyen de paiement', e);
      rethrow;
    }
  }

  Future<void> updatePaymentMethod(PaymentMethodModel paymentMethod) async {
    try {
      if (paymentMethod.isDefault) {
        await _unsetAllDefaultPaymentMethods(paymentMethod.userId);
      }

      await _firestore
          .collection('paymentMethods')
          .doc(paymentMethod.id)
          .update(
            paymentMethod.copyWith(updatedAt: DateTime.now()).toFirestore(),
          );

      AppLogger.info('Moyen de paiement mis à jour: ${paymentMethod.id}');
    } catch (e) {
      AppLogger.error('Erreur lors de la mise à jour du moyen de paiement', e);
      rethrow;
    }
  }

  Future<void> deletePaymentMethod(String paymentMethodId) async {
    try {
      await _firestore.collection('paymentMethods').doc(paymentMethodId).update(
        {'isActive': false, 'updatedAt': Timestamp.fromDate(DateTime.now())},
      );

      AppLogger.info('Moyen de paiement supprimé: $paymentMethodId');
    } catch (e) {
      AppLogger.error('Erreur lors de la suppression du moyen de paiement', e);
      rethrow;
    }
  }

  Future<void> setDefaultPaymentMethod(
    String userId,
    String paymentMethodId,
  ) async {
    try {
      await _unsetAllDefaultPaymentMethods(userId);

      await _firestore.collection('paymentMethods').doc(paymentMethodId).update(
        {'isDefault': true, 'updatedAt': Timestamp.fromDate(DateTime.now())},
      );

      AppLogger.info('Moyen de paiement par défaut défini: $paymentMethodId');
    } catch (e) {
      AppLogger.error(
        'Erreur lors de la définition du moyen de paiement par défaut',
        e,
      );
      rethrow;
    }
  }

  Future<void> _unsetAllDefaultPaymentMethods(String userId) async {
    final querySnapshot = await _firestore
        .collection('paymentMethods')
        .where('userId', isEqualTo: userId)
        .where('isDefault', isEqualTo: true)
        .get();

    for (var doc in querySnapshot.docs) {
      await doc.reference.update({'isDefault': false});
    }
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
    try {
      final transaction = PaymentTransaction(
        id: '',
        userId: userId,
        paymentMethodId: paymentMethodId,
        amount: amount,
        currency: currency,
        description: description,
        status: PaymentStatus.pending,
        subscriptionId: subscriptionId,
        partnerId: partnerId,
        createdAt: DateTime.now(),
      );

      final docRef = await _firestore
          .collection('paymentTransactions')
          .add(transaction.toFirestore());

      AppLogger.info('Transaction de paiement créée: ${docRef.id}');
      return PaymentTransaction(
        id: docRef.id,
        userId: transaction.userId,
        paymentMethodId: transaction.paymentMethodId,
        amount: transaction.amount,
        currency: transaction.currency,
        description: transaction.description,
        status: transaction.status,
        subscriptionId: transaction.subscriptionId,
        partnerId: transaction.partnerId,
        createdAt: transaction.createdAt,
      );
    } catch (e) {
      AppLogger.error(
        'Erreur lors de la création de la transaction de paiement',
        e,
      );
      rethrow;
    }
  }

  Future<void> updatePaymentTransactionStatus({
    required String transactionId,
    required PaymentStatus status,
    String? externalTransactionId,
    String? failureReason,
  }) async {
    try {
      final updateData = {
        'status': status.name,
        'updatedAt': Timestamp.fromDate(DateTime.now()),
      };

      if (status == PaymentStatus.completed) {
        updateData['completedAt'] = Timestamp.fromDate(DateTime.now());
      }

      if (externalTransactionId != null) {
        updateData['externalTransactionId'] = externalTransactionId;
      }

      if (failureReason != null) {
        updateData['failureReason'] = failureReason;
      }

      await _firestore
          .collection('paymentTransactions')
          .doc(transactionId)
          .update(updateData);

      AppLogger.info(
        'Statut de transaction mis à jour: $transactionId -> ${status.name}',
      );
    } catch (e) {
      AppLogger.error(
        'Erreur lors de la mise à jour du statut de transaction',
        e,
      );
      rethrow;
    }
  }

  Future<List<PaymentTransaction>> getUserPaymentTransactions(
    String userId,
  ) async {
    try {
      final querySnapshot = await _firestore
          .collection('paymentTransactions')
          .where('userId', isEqualTo: userId)
          .orderBy('createdAt', descending: true)
          .limit(50)
          .get();

      return querySnapshot.docs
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
      final doc = await _firestore
          .collection('paymentTransactions')
          .doc(transactionId)
          .get();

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
    if (!PaymentIntegrations.isOperational(PaymentIntegrations.mobileMoney)) {
      return {
        'success': false,
        'message': const PaymentIntegrationUnavailableException(
          'Le traitement des paiements',
        ).toString(),
      };
    }
    try {
      await Future.delayed(const Duration(seconds: 2));

      final random = DateTime.now().millisecond % 10;
      final success = random > 1;

      if (success) {
        return {
          'success': true,
          'transactionId': 'TXN${DateTime.now().millisecondsSinceEpoch}',
          'message': 'Paiement effectué avec succès',
        };
      } else {
        return {
          'success': false,
          'message': 'Échec du paiement. Veuillez réessayer.',
        };
      }
    } catch (e) {
      AppLogger.error('Erreur lors du traitement du paiement', e);
      return {
        'success': false,
        'message': 'Erreur lors du traitement du paiement',
      };
    }
  }
}
