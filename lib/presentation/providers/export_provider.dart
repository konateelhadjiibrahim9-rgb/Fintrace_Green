import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../data/services/export_service.dart';
import '../../data/models/transaction_model.dart';
import '../../core/utils/app_logger.dart';
import 'dart:io';

/// Provider pour le service d'export
final exportServiceProvider = Provider<ExportService>((ref) {
  return ExportService();
});

/// État du service d'export
class ExportState {
  final bool isExporting;

  final String? exportError;
  final String? successMessage;
  final File? lastExportedFile;

  ExportState({
    this.isExporting = false,
    this.exportError,
    this.successMessage,
    this.lastExportedFile,
  });

  ExportState copyWith({
    bool? isExporting,
    String? exportError,
    String? successMessage,
    File? lastExportedFile,
  }) {
    return ExportState(
      isExporting: isExporting ?? this.isExporting,
      exportError: exportError ?? this.exportError,
      successMessage: successMessage ?? this.successMessage,
      lastExportedFile: lastExportedFile ?? this.lastExportedFile,
    );
  }
}

/// StateNotifier pour gérer les exports
class ExportNotifier extends StateNotifier<ExportState> {
  final ExportService _exportService;

  ExportNotifier(this._exportService) : super(ExportState());

  /// Exporter en PDF
  Future<File?> exportToPDF({
    required String userEmail,
    required List<TransactionModel> transactions,
    required String month,
  }) async {
    try {
      state = state.copyWith(isExporting: true, exportError: null);

      final file = await _exportService.exportTransactionsToPDF(
        userEmail: userEmail,
        transactions: transactions,
        month: month,
      );

      if (file != null) {
        state = state.copyWith(
          isExporting: false,
          lastExportedFile: file,
          successMessage: 'PDF exporté et ouvert avec succès',
        );
        AppLogger.info('PDF export successful: ${file.path}');

        // Ouvrir automatiquement le fichier
        await _exportService.openExportedFile(file);
      } else {
        state = state.copyWith(
          isExporting: false,
          exportError: 'Erreur lors de l\'export PDF',
        );
      }

      return file;
    } catch (e, stackTrace) {
      AppLogger.error('Failed to export to PDF', e, stackTrace);
      state = state.copyWith(isExporting: false, exportError: e.toString());
      return null;
    }
  }

  /// Exporter en CSV
  Future<File?> exportToCSV({
    required String userEmail,
    required List<TransactionModel> transactions,
    required String month,
  }) async {
    try {
      state = state.copyWith(isExporting: true, exportError: null);

      final file = await _exportService.exportTransactionsToCSV(
        userEmail: userEmail,
        transactions: transactions,
        month: month,
      );

      if (file != null) {
        state = state.copyWith(
          isExporting: false,
          lastExportedFile: file,
          successMessage: 'CSV exporté et ouvert avec succès',
        );
        AppLogger.info('CSV export successful: ${file.path}');

        // Ouvrir automatiquement le fichier
        await _exportService.openExportedFile(file);
      } else {
        state = state.copyWith(
          isExporting: false,
          exportError: 'Erreur lors de l\'export CSV',
        );
      }

      return file;
    } catch (e, stackTrace) {
      AppLogger.error('Failed to export to CSV', e, stackTrace);
      state = state.copyWith(isExporting: false, exportError: e.toString());
      return null;
    }
  }

  /// Exporter en JSON (backup)
  Future<File?> exportToJSON({
    required String userEmail,
    required List<TransactionModel> transactions,
  }) async {
    try {
      state = state.copyWith(isExporting: true, exportError: null);

      final file = await _exportService.exportTransactionsToJSON(
        userEmail: userEmail,
        transactions: transactions,
      );

      if (file != null) {
        state = state.copyWith(
          isExporting: false,
          lastExportedFile: file,
          successMessage: 'JSON exporté et ouvert avec succès',
        );
        AppLogger.info('JSON export successful: ${file.path}');

        // Ouvrir automatiquement le fichier
        await _exportService.openExportedFile(file);
      } else {
        state = state.copyWith(
          isExporting: false,
          exportError: 'Erreur lors de l\'export JSON',
        );
      }

      return file;
    } catch (e, stackTrace) {
      AppLogger.error('Failed to export to JSON', e, stackTrace);
      state = state.copyWith(isExporting: false, exportError: e.toString());
      return null;
    }
  }

  /// Réinitialiser les messages
  void clearMessages() {
    state = state.copyWith(exportError: null, successMessage: null);
  }
}

/// Provider StateNotifier pour les exports
final exportProvider = StateNotifierProvider<ExportNotifier, ExportState>((
  ref,
) {
  final exportService = ref.watch(exportServiceProvider);
  return ExportNotifier(exportService);
});
