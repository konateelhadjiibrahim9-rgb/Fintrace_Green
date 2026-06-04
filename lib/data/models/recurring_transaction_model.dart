import 'package:cloud_firestore/cloud_firestore.dart';
import 'transaction_model.dart';

enum RecurrenceFrequency { daily, weekly, biweekly, monthly, quarterly, yearly }

enum RecurrenceEndType { never, afterCount, onDate }

class RecurringTransactionModel {
  final String id;
  final String userId;
  final String title;
  final String description;
  final double amount;
  final String category;
  final String? source;
  final TransactionType type;
  final RecurrenceFrequency frequency;
  final DateTime startDate;
  final RecurrenceEndType endType;
  final int? endAfterCount;
  final DateTime? endDate;
  final List<int>? daysOfWeek; // Pour weekly: [1-7] (1=lundi)
  final int? dayOfMonth; // Pour monthly
  final bool isEnabled;
  final int? remainingCount; // Nombre de fois restant si endAfterCount
  final DateTime lastExecutedAt;
  final DateTime createdAt;

  RecurringTransactionModel({
    required this.id,
    required this.userId,
    required this.title,
    required this.description,
    required this.amount,
    required this.category,
    this.source,
    required this.type,
    required this.frequency,
    required this.startDate,
    required this.endType,
    this.endAfterCount,
    this.endDate,
    this.daysOfWeek,
    this.dayOfMonth,
    required this.isEnabled,
    this.remainingCount,
    required this.lastExecutedAt,
    required this.createdAt,
  });

  // Vérifier si la transaction récurrente doit s'exécuter aujourd'hui
  bool shouldExecuteToday() {
    if (!isEnabled) return false;

    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final lastExecuted = DateTime(
      lastExecutedAt.year,
      lastExecutedAt.month,
      lastExecutedAt.day,
    );

    // Si déjà exécuté aujourd'hui
    if (lastExecuted == today) return false;

    // Vérifier si la fin de récurrence a été atteinte
    if (endType == RecurrenceEndType.afterCount &&
        (remainingCount == null || remainingCount! <= 0)) {
      return false;
    }

    if (endType == RecurrenceEndType.onDate && endDate != null) {
      if (today.isAfter(endDate!)) return false;
    }

    // Vérifier si la date de départ est passée
    final startDay = DateTime(startDate.year, startDate.month, startDate.day);
    if (today.isBefore(startDay)) return false;

    // Vérifier le pattern de fréquence
    switch (frequency) {
      case RecurrenceFrequency.daily:
        return true;

      case RecurrenceFrequency.weekly:
        if (daysOfWeek == null || daysOfWeek!.isEmpty) return false;
        // weekday: 1=lundi à 7=dimanche en Dart
        return daysOfWeek!.contains(today.weekday);

      case RecurrenceFrequency.biweekly:
        final daysBetween = today.difference(startDay).inDays;
        return daysBetween % 14 == 0 && daysBetween > 0;

      case RecurrenceFrequency.monthly:
        return today.day == (dayOfMonth ?? startDate.day);

      case RecurrenceFrequency.quarterly:
        final monthsDiff =
            (today.year - startDay.year) * 12 + (today.month - startDay.month);
        return monthsDiff % 3 == 0 &&
            today.day == (dayOfMonth ?? startDate.day) &&
            monthsDiff > 0;

      case RecurrenceFrequency.yearly:
        return today.month == startDay.month && today.day == startDay.day;
    }
  }

  // Calculer la prochaine date d'exécution
  DateTime calculateNextExecutionDate() {
    final now = DateTime.now();

    switch (frequency) {
      case RecurrenceFrequency.daily:
        return now.add(const Duration(days: 1));

      case RecurrenceFrequency.weekly:
        if (daysOfWeek == null || daysOfWeek!.isEmpty) return now;
        final nextDays = daysOfWeek!.map((day) {
          var nextDate = now;
          while (nextDate.weekday != day || nextDate.isBefore(now)) {
            nextDate = nextDate.add(const Duration(days: 1));
          }
          return nextDate;
        }).toList();
        return nextDays.reduce((a, b) => a.isBefore(b) ? a : b);

      case RecurrenceFrequency.biweekly:
        return now.add(const Duration(days: 14));

      case RecurrenceFrequency.monthly:
        final nextMonth = DateTime(now.year, now.month + 1, 1);
        final day = dayOfMonth ?? startDate.day;
        return DateTime(nextMonth.year, nextMonth.month, day);

      case RecurrenceFrequency.quarterly:
        final nextDate = DateTime(now.year, now.month + 3, 1);
        final day = dayOfMonth ?? startDate.day;
        return DateTime(nextDate.year, nextDate.month, day);

      case RecurrenceFrequency.yearly:
        return DateTime(now.year + 1, startDate.month, startDate.day);
    }
  }

  RecurringTransactionModel copyWith({
    String? id,
    String? userId,
    String? title,
    String? description,
    double? amount,
    String? category,
    String? source,
    TransactionType? type,
    RecurrenceFrequency? frequency,
    DateTime? startDate,
    RecurrenceEndType? endType,
    int? endAfterCount,
    DateTime? endDate,
    List<int>? daysOfWeek,
    int? dayOfMonth,
    bool? isEnabled,
    int? remainingCount,
    DateTime? lastExecutedAt,
    DateTime? createdAt,
  }) {
    return RecurringTransactionModel(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      title: title ?? this.title,
      description: description ?? this.description,
      amount: amount ?? this.amount,
      category: category ?? this.category,
      source: source ?? this.source,
      type: type ?? this.type,
      frequency: frequency ?? this.frequency,
      startDate: startDate ?? this.startDate,
      endType: endType ?? this.endType,
      endAfterCount: endAfterCount ?? this.endAfterCount,
      endDate: endDate ?? this.endDate,
      daysOfWeek: daysOfWeek ?? this.daysOfWeek,
      dayOfMonth: dayOfMonth ?? this.dayOfMonth,
      isEnabled: isEnabled ?? this.isEnabled,
      remainingCount: remainingCount ?? this.remainingCount,
      lastExecutedAt: lastExecutedAt ?? this.lastExecutedAt,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'userId': userId,
      'title': title,
      'description': description,
      'amount': amount,
      'category': category,
      'source': source,
      'type': type.name,
      'frequency': frequency.name,
      'startDate': Timestamp.fromDate(startDate),
      'endType': endType.name,
      'endAfterCount': endAfterCount,
      'endDate': endDate != null ? Timestamp.fromDate(endDate!) : null,
      'daysOfWeek': daysOfWeek,
      'dayOfMonth': dayOfMonth,
      'isEnabled': isEnabled,
      'remainingCount': remainingCount,
      'lastExecutedAt': Timestamp.fromDate(lastExecutedAt),
      'createdAt': Timestamp.fromDate(createdAt),
    };
  }

  factory RecurringTransactionModel.fromJson(
    Map<String, dynamic> json,
    String docId,
  ) {
    return RecurringTransactionModel(
      id: docId,
      userId: json['userId'] as String,
      title: json['title'] as String,
      description: json['description'] as String,
      amount: (json['amount'] as num).toDouble(),
      category: json['category'] as String,
      source: json['source'] as String?,
      type: TransactionType.values.byName(
        (json['type'] as String?) ?? 'expense',
      ),
      frequency: RecurrenceFrequency.values.byName(
        (json['frequency'] as String?) ?? 'monthly',
      ),
      startDate: (json['startDate'] as Timestamp).toDate(),
      endType: RecurrenceEndType.values.byName(
        (json['endType'] as String?) ?? 'never',
      ),
      endAfterCount: json['endAfterCount'] as int?,
      endDate: json['endDate'] != null
          ? (json['endDate'] as Timestamp).toDate()
          : null,
      daysOfWeek: (json['daysOfWeek'] as List?)?.cast<int>(),
      dayOfMonth: json['dayOfMonth'] as int?,
      isEnabled: json['isEnabled'] as bool? ?? true,
      remainingCount: json['remainingCount'] as int?,
      lastExecutedAt: (json['lastExecutedAt'] as Timestamp).toDate(),
      createdAt: (json['createdAt'] as Timestamp).toDate(),
    );
  }
}
