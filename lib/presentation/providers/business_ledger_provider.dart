import 'package:fin_trace/data/models/business_model.dart';
import 'package:fin_trace/data/repositories/business_ledger_repository.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final businessLedgerRepositoryProvider = Provider(
  (ref) => BusinessLedgerRepository(),
);

final businessCashboxesProvider =
    FutureProvider.family<List<BusinessCashboxModel>, String>(
      (ref, businessId) =>
          ref.watch(businessLedgerRepositoryProvider).getCashboxes(businessId),
    );

final businessJournalProvider =
    FutureProvider.family<BusinessJournalPage, (String, BusinessJournalFilter)>(
      (ref, query) => ref
          .watch(businessLedgerRepositoryProvider)
          .getJournalEntries(query.$1, query.$2),
    );

final businessCashboxSummaryProvider =
    FutureProvider.family<
      BusinessCashboxSummary,
      (String, String, DateTime, DateTime)
    >((ref, query) {
      return ref
          .watch(businessLedgerRepositoryProvider)
          .getCashboxSummary(
            query.$1,
            query.$2,
            startDate: query.$3,
            endDate: query.$4,
          );
    });
