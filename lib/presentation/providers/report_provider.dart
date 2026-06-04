import 'package:fin_trace/data/models/report_model.dart';
import 'package:fin_trace/data/repositories/report_repository.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final reportRepositoryProvider = Provider<ReportRepository>((ref) {
  return ReportRepository();
});

final reportsProvider = StreamProvider.family<List<ReportModel>, String>((
  ref,
  userId,
) {
  final repository = ref.watch(reportRepositoryProvider);
  return repository.streamReportsByUserId(userId);
});

final reportByIdProvider =
    FutureProvider.family<ReportModel?, (String, String)>((ref, params) {
      final (userId, reportId) = params;
      final repository = ref.watch(reportRepositoryProvider);
      return repository.getReportById(userId, reportId);
    });

class ReportNotifier extends StateNotifier<AsyncValue<List<ReportModel>>> {
  final ReportRepository _repository;

  ReportNotifier(this._repository) : super(const AsyncValue.loading());

  Future<void> loadReports(String userId) async {
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(
      () => _repository.getReportsByUserId(userId),
    );
  }

  Future<ReportModel> generateReport(
    String userId,
    DateTime startDate,
    DateTime endDate,
    ReportType type,
  ) async {
    final previous = state;
    try {
      final report = await _repository.generateReport(
        userId,
        startDate,
        endDate,
        type,
      );
      await _repository.saveReport(report);

      if (state.hasValue) {
        state = AsyncValue.data([report, ...state.value!]);
      }
      return report;
    } catch (e) {
      state = previous;
      rethrow;
    }
  }

  Future<void> deleteReport(String userId, String reportId) async {
    final previous = state;
    try {
      await _repository.deleteReport(userId, reportId);

      if (state.hasValue) {
        state = AsyncValue.data(
          state.value!.where((r) => r.id != reportId).toList(),
        );
      }
    } catch (e) {
      state = previous;
      rethrow;
    }
  }
}

final reportNotifierProvider =
    StateNotifierProvider<ReportNotifier, AsyncValue<List<ReportModel>>>((ref) {
      final repository = ref.watch(reportRepositoryProvider);
      return ReportNotifier(repository);
    });
