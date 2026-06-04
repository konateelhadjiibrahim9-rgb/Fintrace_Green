import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fin_trace/data/models/partner_model.dart';
import 'package:fin_trace/data/repositories/partner_repository.dart';
import 'package:fin_trace/presentation/providers/firebase_auth_provider.dart';

final partnerRepositoryProvider = Provider<PartnerRepository>((ref) {
  return PartnerRepository();
});

final allPartnersProvider = StreamProvider<List<PartnerModel>>((ref) {
  final repository = ref.watch(partnerRepositoryProvider);
  return repository.watchPartners(activeOnly: true);
});

final partnersByCategoryProvider =
    FutureProvider.family<List<PartnerModel>, PartnerCategory>((
      ref,
      category,
    ) async {
      final repository = ref.watch(partnerRepositoryProvider);
      return await repository.getPartnersByCategory(category);
    });

final partnerByIdProvider = FutureProvider.family<PartnerModel?, String>((
  ref,
  partnerId,
) async {
  final repository = ref.watch(partnerRepositoryProvider);
  return await repository.getPartnerById(partnerId);
});

final userRedemptionsProvider =
    FutureProvider.autoDispose<List<PartnerRedemption>>((ref) async {
      final authState = ref.watch(firebaseAuthProvider);

      return authState.when(
        data: (user) async {
          if (user == null) return [];
          final repository = ref.watch(partnerRepositoryProvider);
          return await repository.getUserRedemptions(user.uid);
        },
        loading: () => [],
        error: (error, stackTrace) => [],
      );
    });

final totalSavingsProvider = FutureProvider.autoDispose<double>((ref) async {
  final authState = ref.watch(firebaseAuthProvider);

  return authState.when(
    data: (user) async {
      if (user == null) return 0.0;
      final repository = ref.watch(partnerRepositoryProvider);
      return await repository.getTotalSavings(user.uid);
    },
    loading: () => 0.0,
    error: (error, stackTrace) => 0.0,
  );
});

class PartnerNotifier extends StateNotifier<AsyncValue<List<PartnerModel>>> {
  final PartnerRepository _repository;

  PartnerNotifier(this._repository) : super(const AsyncValue.loading()) {
    _loadPartners();
  }

  Future<void> _loadPartners() async {
    state = const AsyncValue.loading();
    try {
      final partners = await _repository.getAllPartners();
      state = AsyncValue.data(partners);
    } catch (e, stack) {
      state = AsyncValue.error(e, stack);
    }
  }

  Future<void> searchPartners(String query) async {
    if (query.isEmpty) {
      await _loadPartners();
      return;
    }

    state = const AsyncValue.loading();
    try {
      final partners = await _repository.searchPartners(query);
      state = AsyncValue.data(partners);
    } catch (e, stack) {
      state = AsyncValue.error(e, stack);
    }
  }

  Future<void> redeemOffer({
    required String userId,
    required String partnerId,
    required String offerId,
    String? transactionId,
    double? amountSaved,
  }) async {
    try {
      await _repository.redeemOffer(
        userId: userId,
        partnerId: partnerId,
        offerId: offerId,
        transactionId: transactionId,
        amountSaved: amountSaved,
      );
      await _loadPartners();
    } catch (e, stack) {
      state = AsyncValue.error(e, stack);
      rethrow;
    }
  }

  Future<void> seedDemoPartners() async {
    try {
      await _repository.seedDemoPartners();
      await _loadPartners();
    } catch (e, stack) {
      state = AsyncValue.error(e, stack);
    }
  }

  Future<void> refresh() async {
    await _loadPartners();
  }
}

final partnerNotifierProvider =
    StateNotifierProvider<PartnerNotifier, AsyncValue<List<PartnerModel>>>((
      ref,
    ) {
      final repository = ref.watch(partnerRepositoryProvider);
      return PartnerNotifier(repository);
    });
