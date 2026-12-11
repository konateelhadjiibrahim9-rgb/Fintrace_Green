import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fin_trace/data/models/business_model.dart';
import 'package:fin_trace/data/repositories/business_repository.dart';

final businessRepositoryProvider = Provider((ref) => BusinessRepository());

final businessesProvider = FutureProvider.family<List<BusinessModel>, String>(
  (ref, uid) => ref.watch(businessRepositoryProvider).getMyBusinesses(),
);

final businessMembersProvider =
    FutureProvider.family<List<BusinessMemberModel>, String>(
      (ref, businessId) =>
          ref.watch(businessRepositoryProvider).getMembers(businessId),
    );

final selectedBusinessIdProvider = StateProvider<String?>((ref) => null);
