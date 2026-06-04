import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fin_trace/data/models/payment_method_model.dart';
import 'package:fin_trace/data/repositories/payment_method_repository.dart';
import 'package:fin_trace/presentation/providers/firebase_auth_provider.dart';

final paymentMethodRepositoryProvider = Provider<PaymentMethodRepository>((
  ref,
) {
  return PaymentMethodRepository();
});

final userPaymentMethodsProvider =
    StreamProvider.autoDispose<List<PaymentMethodModel>>((ref) {
      final authState = ref.watch(firebaseAuthProvider);

      return authState.when(
        data: (user) {
          if (user == null) return Stream.value([]);
          final repository = ref.watch(paymentMethodRepositoryProvider);
          return repository.watchUserPaymentMethods(user.uid);
        },
        loading: () => Stream.value([]),
        error: (error, stackTrace) => Stream.value([]),
      );
    });

final defaultPaymentMethodProvider =
    FutureProvider.autoDispose<PaymentMethodModel?>((ref) async {
      final authState = ref.watch(firebaseAuthProvider);

      return authState.when(
        data: (user) async {
          if (user == null) return null;
          final repository = ref.watch(paymentMethodRepositoryProvider);
          return await repository.getDefaultPaymentMethod(user.uid);
        },
        loading: () => null,
        error: (error, stackTrace) => null,
      );
    });

final userPaymentTransactionsProvider =
    FutureProvider.autoDispose<List<PaymentTransaction>>((ref) async {
      final authState = ref.watch(firebaseAuthProvider);

      return authState.when(
        data: (user) async {
          if (user == null) return [];
          final repository = ref.watch(paymentMethodRepositoryProvider);
          return await repository.getUserPaymentTransactions(user.uid);
        },
        loading: () => [],
        error: (error, stackTrace) => [],
      );
    });

class PaymentMethodNotifier
    extends StateNotifier<AsyncValue<List<PaymentMethodModel>>> {
  final PaymentMethodRepository _repository;
  final String userId;

  PaymentMethodNotifier(this._repository, this.userId)
    : super(const AsyncValue.loading()) {
    _loadPaymentMethods();
  }

  Future<void> _loadPaymentMethods() async {
    state = const AsyncValue.loading();
    try {
      final paymentMethods = await _repository.getUserPaymentMethods(userId);
      state = AsyncValue.data(paymentMethods);
    } catch (e, stack) {
      state = AsyncValue.error(e, stack);
    }
  }

  Future<void> addPaymentMethod(PaymentMethodModel paymentMethod) async {
    try {
      await _repository.addPaymentMethod(paymentMethod);
      await _loadPaymentMethods();
    } catch (e, stack) {
      state = AsyncValue.error(e, stack);
      rethrow;
    }
  }

  Future<void> updatePaymentMethod(PaymentMethodModel paymentMethod) async {
    try {
      await _repository.updatePaymentMethod(paymentMethod);
      await _loadPaymentMethods();
    } catch (e, stack) {
      state = AsyncValue.error(e, stack);
      rethrow;
    }
  }

  Future<void> deletePaymentMethod(String paymentMethodId) async {
    try {
      await _repository.deletePaymentMethod(paymentMethodId);
      await _loadPaymentMethods();
    } catch (e, stack) {
      state = AsyncValue.error(e, stack);
      rethrow;
    }
  }

  Future<void> setDefaultPaymentMethod(String paymentMethodId) async {
    try {
      await _repository.setDefaultPaymentMethod(userId, paymentMethodId);
      await _loadPaymentMethods();
    } catch (e, stack) {
      state = AsyncValue.error(e, stack);
      rethrow;
    }
  }

  Future<Map<String, dynamic>> processPayment({
    required PaymentMethodModel paymentMethod,
    required double amount,
    required String description,
    String? subscriptionId,
    String? partnerId,
  }) async {
    try {
      final transaction = await _repository.createPaymentTransaction(
        userId: userId,
        paymentMethodId: paymentMethod.id,
        amount: amount,
        currency: 'XOF',
        description: description,
        subscriptionId: subscriptionId,
        partnerId: partnerId,
      );

      await _repository.updatePaymentTransactionStatus(
        transactionId: transaction.id,
        status: PaymentStatus.processing,
      );

      final result = await _repository.processPayment(
        paymentMethod: paymentMethod,
        amount: amount,
        description: description,
      );

      if (result['success'] == true) {
        await _repository.updatePaymentTransactionStatus(
          transactionId: transaction.id,
          status: PaymentStatus.completed,
          externalTransactionId: result['transactionId'],
        );
      } else {
        await _repository.updatePaymentTransactionStatus(
          transactionId: transaction.id,
          status: PaymentStatus.failed,
          failureReason: result['message'],
        );
      }

      return {...result, 'transactionId': transaction.id};
    } catch (e, stack) {
      state = AsyncValue.error(e, stack);
      return {
        'success': false,
        'message': 'Erreur lors du traitement du paiement',
      };
    }
  }

  Future<void> refresh() async {
    await _loadPaymentMethods();
  }
}

final paymentMethodNotifierProvider =
    StateNotifierProvider.family<
      PaymentMethodNotifier,
      AsyncValue<List<PaymentMethodModel>>,
      String
    >((ref, userId) {
      final repository = ref.watch(paymentMethodRepositoryProvider);
      return PaymentMethodNotifier(repository, userId);
    });
