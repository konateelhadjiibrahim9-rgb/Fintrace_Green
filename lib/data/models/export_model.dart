import 'package:intl/intl.dart';

enum ExportFormat { pdf, csv, json, excel }

enum ExportPeriod { week, month, quarter, year, custom }

class ExportModel {
  final String id;
  final String userId;
  final ExportFormat format;
  final ExportPeriod period;
  final DateTime startDate;
  final DateTime endDate;
  final int transactionCount;
  final double totalAmount;
  final String? fileUrl;
  final bool includeCharts;
  final bool includeSummary;
  final bool includeCategories;
  final bool includeRecurring;
  final DateTime createdAt;
  final DateTime? completedAt;

  ExportModel({
    required this.id,
    required this.userId,
    required this.format,
    required this.period,
    required this.startDate,
    required this.endDate,
    required this.transactionCount,
    required this.totalAmount,
    this.fileUrl,
    this.includeCharts = true,
    this.includeSummary = true,
    this.includeCategories = true,
    this.includeRecurring = false,
    required this.createdAt,
    this.completedAt,
  });

  String getFormatLabel() {
    switch (format) {
      case ExportFormat.pdf:
        return 'PDF';
      case ExportFormat.csv:
        return 'CSV';
      case ExportFormat.json:
        return 'JSON';
      case ExportFormat.excel:
        return 'Excel';
    }
  }

  String getPeriodLabel() {
    switch (period) {
      case ExportPeriod.week:
        return 'Cette Semaine';
      case ExportPeriod.month:
        return 'Ce Mois';
      case ExportPeriod.quarter:
        return 'Ce Trimestre';
      case ExportPeriod.year:
        return 'Cette Année';
      case ExportPeriod.custom:
        return 'Personnalisé';
    }
  }

  String getDateRange() {
    final formatter = DateFormat('dd MMM yyyy', 'fr_FR');
    return '${formatter.format(startDate)} - ${formatter.format(endDate)}';
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'userId': userId,
      'format': format.name,
      'period': period.name,
      'startDate': startDate.toIso8601String(),
      'endDate': endDate.toIso8601String(),
      'transactionCount': transactionCount,
      'totalAmount': totalAmount,
      'fileUrl': fileUrl,
      'includeCharts': includeCharts,
      'includeSummary': includeSummary,
      'includeCategories': includeCategories,
      'includeRecurring': includeRecurring,
      'createdAt': createdAt.toIso8601String(),
      'completedAt': completedAt?.toIso8601String(),
    };
  }

  static ExportModel fromJson(Map<String, dynamic> json, String docId) {
    return ExportModel(
      id: docId,
      userId: json['userId'] ?? '',
      format: ExportFormat.values.firstWhere(
        (e) => e.name == json['format'],
        orElse: () => ExportFormat.pdf,
      ),
      period: ExportPeriod.values.firstWhere(
        (e) => e.name == json['period'],
        orElse: () => ExportPeriod.month,
      ),
      startDate: DateTime.parse(json['startDate'] as String),
      endDate: DateTime.parse(json['endDate'] as String),
      transactionCount: json['transactionCount'] ?? 0,
      totalAmount: (json['totalAmount'] as num?)?.toDouble() ?? 0.0,
      fileUrl: json['fileUrl'],
      includeCharts: json['includeCharts'] ?? true,
      includeSummary: json['includeSummary'] ?? true,
      includeCategories: json['includeCategories'] ?? true,
      includeRecurring: json['includeRecurring'] ?? false,
      createdAt: DateTime.parse(json['createdAt'] as String),
      completedAt: json['completedAt'] != null
          ? DateTime.parse(json['completedAt'] as String)
          : null,
    );
  }

  ExportModel copyWith({
    String? id,
    String? userId,
    ExportFormat? format,
    ExportPeriod? period,
    DateTime? startDate,
    DateTime? endDate,
    int? transactionCount,
    double? totalAmount,
    String? fileUrl,
    bool? includeCharts,
    bool? includeSummary,
    bool? includeCategories,
    bool? includeRecurring,
    DateTime? createdAt,
    DateTime? completedAt,
  }) {
    return ExportModel(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      format: format ?? this.format,
      period: period ?? this.period,
      startDate: startDate ?? this.startDate,
      endDate: endDate ?? this.endDate,
      transactionCount: transactionCount ?? this.transactionCount,
      totalAmount: totalAmount ?? this.totalAmount,
      fileUrl: fileUrl ?? this.fileUrl,
      includeCharts: includeCharts ?? this.includeCharts,
      includeSummary: includeSummary ?? this.includeSummary,
      includeCategories: includeCategories ?? this.includeCategories,
      includeRecurring: includeRecurring ?? this.includeRecurring,
      createdAt: createdAt ?? this.createdAt,
      completedAt: completedAt ?? this.completedAt,
    );
  }
}
