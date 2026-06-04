import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fin_trace/data/models/subscription_model.dart';
import 'package:fin_trace/data/models/payment_method_model.dart';
import 'package:fin_trace/data/repositories/subscription_repository.dart';
import 'package:fin_trace/data/services/subscription_service.dart';
import 'package:fin_trace/data/services/payment_service.dart';
import 'package:fin_trace/data/services/firebase_service.dart';
import 'package:fin_trace/presentation/providers/firebase_auth_provider.dart';
import 'package:fin_trace/core/utils/app_logger.dart';

// Providers pour les services
final subscriptionServiceProvider = Provider<SubscriptionService>((ref) {
  return SubscriptionService();
});

final paymentServiceProvider = Provider<PaymentService>((ref) {
  return PaymentService();
});

final firebaseServiceProvider = Provider<FirebaseService>((ref) {
  return FirebaseService();
});

final subscriptionRepositoryProvider = Provider<SubscriptionRepository>((ref) {
  return SubscriptionRepository();
});

final userSubscriptionProvider = StreamProvider.autoDispose<SubscriptionModel?>(
  (ref) {
    final authState = ref.watch(firebaseAuthProvider);

    return authState.when(
      data: (user) {
        if (user == null) return Stream.value(null);
        final repository = ref.watch(subscriptionRepositoryProvider);
        return repository.watchUserSubscription(user.uid);
      },
      loading: () => Stream.value(null),
      error: (error, stackTrace) => Stream.value(null),
    );
  },
);

final subscriptionPlansProvider = Provider<List<SubscriptionPlan>>((ref) {
  return SubscriptionPlan.getAvailablePlans();
});

final hasFeatureAccessProvider = FutureProvider.family<bool, String>((
  ref,
  featureName,
) async {
  final authState = ref.watch(firebaseAuthProvider);

  return authState.when(
    data: (user) async {
      if (user == null) return false;
      final repository = ref.watch(subscriptionRepositoryProvider);
      return await repository.hasFeatureAccess(user.uid, featureName);
    },
    loading: () => false,
    error: (error, stackTrace) => false,
  );
});

final isPremiumUserProvider = Provider<bool>((ref) {
  final userSubscriptionAsync = ref.watch(userSubscriptionProvider);

  return userSubscriptionAsync.when(
    data: (subscription) => subscription?.tier == SubscriptionTier.premium,
    loading: () => false,
    error: (error, stackTrace) => false,
  );
});

final canStartFreeTrialProvider = FutureProvider.family<bool, String>((
  ref,
  userId,
) async {
  final subscriptionAsync = ref.watch(userSubscriptionProvider);

  return subscriptionAsync.when(
    data: (subscription) {
      // L'utilisateur peut commencer un essai gratuit s'il n'a jamais eu d'abonnement
      // ou si son essai gratuit a expiré depuis plus de 30 jours
      if (subscription == null) return true;

      if (subscription.status == SubscriptionStatus.trial) {
        return false; // Déjà en essai
      }

      if (subscription.status == SubscriptionStatus.active) {
        // Vérifier si l'utilisateur a déjà eu un essai
        if (subscription.trialEndDate == null) return true;

        final daysSinceTrial = DateTime.now()
            .difference(subscription.trialEndDate!)
            .inDays;
        return daysSinceTrial > 30; // Peut refaire un essai après 30 jours
      }

      return false; // Premium ou enterprise ne peuvent pas commencer d'essai
    },
    loading: () => false,
    error: (error, stackTrace) => false,
  );
});

class SubscriptionNotifier
    extends StateNotifier<AsyncValue<SubscriptionModel?>> {
  final SubscriptionRepository _repository;
  final String userId;

  SubscriptionNotifier(this._repository, this.userId)
    : super(const AsyncValue.loading()) {
    _loadSubscription();
  }

  Future<void> _loadSubscription() async {
    state = const AsyncValue.loading();
    try {
      final subscription = await _repository.getUserSubscription(userId);
      state = AsyncValue.data(subscription);
    } catch (e, stack) {
      state = AsyncValue.error(e, stack);
    }
  }

  Future<void> subscribe({
    required SubscriptionTier tier,
    required double price,
    required String currency,
    required String paymentMethodId,
    required String transactionId,
    bool isYearly = false,
  }) async {
    try {
      final subscription = await _repository.createSubscription(
        userId: userId,
        tier: tier,
        price: price,
        currency: currency,
        paymentMethodId: paymentMethodId,
        transactionId: transactionId,
        isYearly: isYearly,
      );
      state = AsyncValue.data(subscription);
    } catch (e, stack) {
      state = AsyncValue.error(e, stack);
      rethrow;
    }
  }

  Future<void> startTrial(SubscriptionTier tier) async {
    try {
      final subscription = await _repository.startTrial(userId, tier);
      state = AsyncValue.data(subscription);
    } catch (e, stack) {
      state = AsyncValue.error(e, stack);
      rethrow;
    }
  }

  Future<void> cancelSubscription() async {
    final currentSubscription = state.value;
    if (currentSubscription == null) return;

    try {
      await _repository.cancelSubscription(currentSubscription.id);
      await _loadSubscription();
    } catch (e, stack) {
      state = AsyncValue.error(e, stack);
      rethrow;
    }
  }

  /// Désabonne complètement l'utilisateur et le fait revenir au mode gratuit
  Future<void> unsubscribeAndReturnToFree() async {
    try {
      await _repository.unsubscribeAndReturnToFree(userId);
      // Recharger l'abonnement depuis Firestore pour refléter les changements
      await _loadSubscription();
    } catch (e, stack) {
      state = AsyncValue.error(e, stack);
      rethrow;
    }
  }

  Future<void> refresh() async {
    await _loadSubscription();
  }
}

final subscriptionNotifierProvider =
    StateNotifierProvider.family<
      SubscriptionNotifier,
      AsyncValue<SubscriptionModel?>,
      String
    >((ref, userId) {
      final repository = ref.watch(subscriptionRepositoryProvider);
      return SubscriptionNotifier(repository, userId);
    });

// Provider pour les méthodes de paiement de l'utilisateur
final userPaymentMethodsProvider = FutureProvider<List<PaymentMethodModel>>((
  ref,
) async {
  final firebaseService = ref.watch(firebaseServiceProvider);
  final paymentService = ref.watch(paymentServiceProvider);

  final currentUser = firebaseService.currentUser;
  if (currentUser == null) return [];

  return await paymentService.getUserPaymentMethods(currentUser.uid);
});

// Provider pour l'état de paiement
class PaymentNotifier extends StateNotifier<AsyncValue<PaymentResult>> {
  final PaymentService _paymentService;
  final Ref _ref;

  PaymentNotifier(this._paymentService, this._ref)
    : super(const AsyncValue.loading());

  // Traiter un paiement d'abonnement
  Future<void> processSubscriptionPayment({
    required PaymentMethodModel paymentMethod,
    required double amount,
    required String currency,
    required String subscriptionId,
    required bool isYearly,
  }) async {
    state = const AsyncValue.loading();

    try {
      final firebaseService = _ref.read(firebaseServiceProvider);
      final currentUser = firebaseService.currentUser;

      if (currentUser == null) {
        state = AsyncValue.error(
          'Utilisateur non connecté',
          StackTrace.current,
        );
        return;
      }

      final result = await _paymentService.processSubscriptionPayment(
        userId: currentUser.uid,
        paymentMethod: paymentMethod,
        amount: amount,
        currency: currency,
        subscriptionId: subscriptionId,
        isYearly: isYearly,
      );

      state = AsyncValue.data(result);
    } catch (e, stackTrace) {
      state = AsyncValue.error(e, stackTrace);
    }
  }

  // Confirmer un paiement Mobile Money
  Future<void> confirmMobileMoneyPayment({
    required String transactionId,
    required String otp,
  }) async {
    state = const AsyncValue.loading();

    try {
      final result = await _paymentService.confirmMobileMoneyPayment(
        transactionId: transactionId,
        otp: otp,
      );

      state = AsyncValue.data(result);

      // Rafraîchir l'abonnement actuel si le paiement est réussi
      if (result.success) {
        _ref.invalidate(userSubscriptionProvider);
      }
    } catch (e, stackTrace) {
      state = AsyncValue.error(e, stackTrace);
    }
  }

  // Vérifier le statut d'une transaction
  Future<void> checkTransactionStatus(String transactionId) async {
    try {
      final status = await _paymentService.checkTransactionStatus(
        transactionId,
      );

      // Si le statut a changé, rafraîchir l'abonnement
      if (status == PaymentStatus.completed) {
        _ref.invalidate(userSubscriptionProvider);
      }
    } catch (e) {
      // Ne pas mettre à jour le state en cas d'erreur de vérification
      AppLogger.info('Erreur lors de la vérification du statut: $e');
    }
  }

  // Réinitialiser l'état
  void reset() {
    state = const AsyncValue.loading();
  }
}

// Provider pour le notifier de paiement
final paymentNotifierProvider =
    StateNotifierProvider<PaymentNotifier, AsyncValue<PaymentResult>>((ref) {
      final paymentService = ref.watch(paymentServiceProvider);
      return PaymentNotifier(paymentService, ref);
    });

// Provider pour les transactions de paiement
final paymentTransactionsProvider = FutureProvider<List<PaymentTransaction>>((
  ref,
) async {
  final firebaseService = ref.watch(firebaseServiceProvider);
  final subscriptionService = ref.watch(subscriptionServiceProvider);

  final currentUser = firebaseService.currentUser;
  if (currentUser == null) return [];

  return await subscriptionService.getPaymentTransactions(currentUser.uid);
});

// Provider pour les fonctionnalités disponibles
final availableFeaturesProvider = Provider<Map<String, bool>>((ref) {
  final userSubscriptionAsync = ref.watch(userSubscriptionProvider);

  return userSubscriptionAsync.when(
    data: (subscription) => subscription?.features.cast<String, bool>() ?? {},
    loading: () => {},
    error: (error, stackTrace) => {},
  );
});

// Provider pour vérifier si une fonctionnalité est disponible
final featureAvailabilityProvider = Provider.family<bool, String>((
  ref,
  feature,
) {
  final availableFeatures = ref.watch(availableFeaturesProvider);
  return availableFeatures[feature] ?? false;
});

// Provider pour l'état de la limite de transactions
final transactionLimitProvider = Provider<int?>((ref) {
  final userSubscriptionAsync = ref.watch(userSubscriptionProvider);

  return userSubscriptionAsync.when(
    data: (subscription) {
      if (subscription?.tier == SubscriptionTier.free) {
        return 50; // Limite de 50 transactions par mois pour le plan gratuit
      }
      return null; // Illimité pour les plans payants
    },
    loading: () => null,
    error: (error, stackTrace) => null,
  );
});

// Provider pour l'état de la limite de comptes
final accountLimitProvider = Provider<int?>((ref) {
  final userSubscriptionAsync = ref.watch(userSubscriptionProvider);

  return userSubscriptionAsync.when(
    data: (subscription) {
      if (subscription?.tier == SubscriptionTier.free) {
        return 2; // Limite de 2 comptes pour le plan gratuit
      }
      return null; // Illimité pour les plans payants
    },
    loading: () => null,
    error: (error, stackTrace) => null,
  );
});

// SIMULATION: Provider pour activer Premium sans paiement réel
class PremiumSimulationNotifier extends StateNotifier<AsyncValue<void>> {
  final SubscriptionService _subscriptionService;
  final Ref _ref;

  PremiumSimulationNotifier(this._subscriptionService, this._ref)
    : super(const AsyncValue.data(null));

  Future<void> simulatePremiumActivation({
    required String userId,
    required bool isYearly,
  }) async {
    state = const AsyncValue.loading();

    try {
      AppLogger.info('🧪 Notifier: Simulation Premium demandée');

      final subscription = await _subscriptionService
          .simulatePremiumSubscription(userId: userId, isYearly: isYearly);

      // Rafraîchir tous les providers liés à l'abonnement
      _ref.invalidate(userSubscriptionProvider);
      _ref.invalidate(subscriptionNotifierProvider(userId));

      AppLogger.info(
        '✅ Notifier: Simulation Premium terminée - ${subscription.id}',
      );
      state = const AsyncValue.data(null);
    } catch (e, stackTrace) {
      AppLogger.info('❌ Notifier: Erreur simulation - $e');
      state = AsyncValue.error(e, stackTrace);
    }
  }

  void reset() {
    state = const AsyncValue.data(null);
  }
}

// Provider pour la simulation de Premium
final premiumSimulationNotifierProvider =
    StateNotifierProvider<PremiumSimulationNotifier, AsyncValue<void>>((ref) {
      final subscriptionService = ref.watch(subscriptionServiceProvider);
      return PremiumSimulationNotifier(subscriptionService, ref);
    });

// Provider pour savoir si la simulation est en cours
final isPremiumSimulationLoadingProvider = Provider<bool>((ref) {
  final simulationState = ref.watch(premiumSimulationNotifierProvider);
  return simulationState.isLoading;
});
