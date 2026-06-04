import 'package:cloud_firestore/cloud_firestore.dart';

class ReportModel {
  final String id;
  final String userId;
  final String title;
  final ReportType type; // MONTHLY, QUARTERLY, YEARLY, CUSTOM
  final DateTime startDate;
  final DateTime endDate;
  final double totalIncome;
  final double totalExpense;
  final double balance;
  final Map<String, double> expenseByCategory;
  final Map<String, double> incomeByCategory;
  final DateTime generatedAt;

  ReportModel({
    required this.id,
    required this.userId,
    required this.title,
    required this.type,
    required this.startDate,
    required this.endDate,
    required this.totalIncome,
    required this.totalExpense,
    required this.balance,
    required this.expenseByCategory,
    required this.incomeByCategory,
    required this.generatedAt,
  });

  ReportModel copyWith({
    String? id,
    String? userId,
    String? title,
    ReportType? type,
    DateTime? startDate,
    DateTime? endDate,
    double? totalIncome,
    double? totalExpense,
    double? balance,
    Map<String, double>? expenseByCategory,
    Map<String, double>? incomeByCategory,
    DateTime? generatedAt,
  }) {
    return ReportModel(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      title: title ?? this.title,
      type: type ?? this.type,
      startDate: startDate ?? this.startDate,
      endDate: endDate ?? this.endDate,
      totalIncome: totalIncome ?? this.totalIncome,
      totalExpense: totalExpense ?? this.totalExpense,
      balance: balance ?? this.balance,
      expenseByCategory: expenseByCategory ?? this.expenseByCategory,
      incomeByCategory: incomeByCategory ?? this.incomeByCategory,
      generatedAt: generatedAt ?? this.generatedAt,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'userId': userId,
    'title': title,
    'type': type.name,
    'startDate': startDate,
    'endDate': endDate,
    'totalIncome': totalIncome,
    'totalExpense': totalExpense,
    'balance': balance,
    'expenseByCategory': expenseByCategory,
    'incomeByCategory': incomeByCategory,
    'generatedAt': generatedAt,
  };

  factory ReportModel.fromJson(Map<String, dynamic> json) => ReportModel(
    id: json['id'] ?? '',
    userId: json['userId'] ?? '',
    title: json['title'] ?? '',
    type: ReportType.values.firstWhere(
      (e) => e.name == json['type'],
      orElse: () => ReportType.monthly,
    ),
    startDate: json['startDate'] is Timestamp
        ? (json['startDate'] as Timestamp).toDate()
        : DateTime.parse(json['startDate'] ?? DateTime.now().toString()),
    endDate: json['endDate'] is Timestamp
        ? (json['endDate'] as Timestamp).toDate()
        : DateTime.parse(json['endDate'] ?? DateTime.now().toString()),
    totalIncome: (json['totalIncome'] ?? 0).toDouble(),
    totalExpense: (json['totalExpense'] ?? 0).toDouble(),
    balance: (json['balance'] ?? 0).toDouble(),
    expenseByCategory: Map<String, double>.from(
      (json['expenseByCategory'] as Map?)?.cast<String, dynamic>() ?? {},
    ).map((k, v) => MapEntry(k, (v).toDouble())),
    incomeByCategory: Map<String, double>.from(
      (json['incomeByCategory'] as Map?)?.cast<String, dynamic>() ?? {},
    ).map((k, v) => MapEntry(k, (v).toDouble())),
    generatedAt: json['generatedAt'] is Timestamp
        ? (json['generatedAt'] as Timestamp).toDate()
        : DateTime.parse(json['generatedAt'] ?? DateTime.now().toString()),
  );
}

enum ReportType { monthly, quarterly, yearly, custom }

extension ReportTypeExtension on ReportType {
  String get label {
    switch (this) {
      case ReportType.monthly:
        return 'Mensuel';
      case ReportType.quarterly:
        return 'Trimestriel';
      case ReportType.yearly:
        return 'Annuel';
      case ReportType.custom:
        return 'Personnalisé';
    }
  }
}
