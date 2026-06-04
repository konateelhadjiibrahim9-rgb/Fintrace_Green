import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:dio/dio.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fin_trace/data/models/export_model.dart';
import 'package:fin_trace/data/repositories/firebase_export_repository.dart';
import 'package:fin_trace/data/services/data_export_service.dart';

final firebaseExportRepositoryProvider = Provider<FirebaseExportRepository>((
  ref,
) {
  final firestore = FirebaseFirestore.instance;
  return FirebaseExportRepository(firestore: firestore);
});

final dataExportServiceProvider = Provider<DataExportService>((ref) {
  final repository = ref.watch(firebaseExportRepositoryProvider);
  final dio = Dio();
  return DataExportService(repository: repository, dio: dio);
});

final userExportsProvider = StreamProvider.family<List<ExportModel>, void>((
  ref,
  _,
) {
  final auth = FirebaseAuth.instance;
  final repository = ref.watch(firebaseExportRepositoryProvider);

  final user = auth.currentUser;
  if (user == null) return Stream.value([]);

  return repository.watchExports(user.uid, limit: 20);
});

final exportStatisticsProvider =
    FutureProvider.family<Map<String, dynamic>, void>((ref, _) async {
      final auth = FirebaseAuth.instance;
      final repository = ref.watch(firebaseExportRepositoryProvider);

      final user = auth.currentUser;
      if (user == null) return {};

      return await repository.getExportStats(user.uid);
    });

final exportsByFormatProvider =
    FutureProvider.family<List<ExportModel>, ExportFormat>((ref, format) async {
      final auth = FirebaseAuth.instance;
      final repository = ref.watch(firebaseExportRepositoryProvider);

      final user = auth.currentUser;
      if (user == null) return [];

      return await repository.getExportsByFormat(user.uid, format, limit: 20);
    });

class ExportStateNotifier extends StateNotifier<ExportModel?> {
  final FirebaseExportRepository _repository;
  final String userId;

  ExportStateNotifier({
    required FirebaseExportRepository repository,
    required this.userId,
  }) : _repository = repository,
       super(null);

  Future<String> createExport(ExportModel export) async {
    try {
      final id = await _repository.createExport(userId, export);
      state = export.copyWith(id: id);
      return id;
    } catch (e) {
      rethrow;
    }
  }

  Future<void> deleteExport(String exportId) async {
    try {
      await _repository.deleteExport(userId, exportId);
      if (state?.id == exportId) state = null;
    } catch (e) {
      rethrow;
    }
  }

  Future<void> updateExport(
    String exportId,
    Map<String, dynamic> updates,
  ) async {
    try {
      await _repository.updateExport(userId, exportId, updates);
      if (state?.id == exportId) {
        state = state?.copyWith();
      }
    } catch (e) {
      rethrow;
    }
  }
}

final exportDataStateProvider =
    StateNotifierProvider.family<ExportStateNotifier, ExportModel?, void>((
      ref,
      _,
    ) {
      final auth = FirebaseAuth.instance;
      final repository = ref.watch(firebaseExportRepositoryProvider);
      final user = auth.currentUser;

      if (user == null) {
        return ExportStateNotifier(repository: repository, userId: '');
      }

      return ExportStateNotifier(repository: repository, userId: user.uid);
    });
