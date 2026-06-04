import 'package:cloud_firestore/cloud_firestore.dart';

enum InsightType { spending, saving, budget, prediction, recommendation, alert }

enum InsightPriority { low, medium, high, critical }

class AIInsightModel {
  final String id;
  final String userId;
  final InsightType type;
  final InsightPriority priority;
  final String title;
  final String description;
  final Map<String, dynamic> data;
  final List<String> actionableSteps;
  final double? potentialSavings;
  final DateTime createdAt;
  final bool isRead;
  final bool isDismissed;

  AIInsightModel({
    required this.id,
    required this.userId,
    required this.type,
    required this.priority,
    required this.title,
    required this.description,
    required this.data,
    required this.actionableSteps,
    this.potentialSavings,
    required this.createdAt,
    required this.isRead,
    required this.isDismissed,
  });

  factory AIInsightModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return AIInsightModel(
      id: doc.id,
      userId: data['userId'] ?? '',
      type: InsightType.values.firstWhere(
        (e) => e.name == data['type'],
        orElse: () => InsightType.recommendation,
      ),
      priority: InsightPriority.values.firstWhere(
        (e) => e.name == data['priority'],
        orElse: () => InsightPriority.medium,
      ),
      title: data['title'] ?? '',
      description: data['description'] ?? '',
      data: Map<String, dynamic>.from(data['data'] ?? {}),
      actionableSteps: List<String>.from(data['actionableSteps'] ?? []),
      potentialSavings: data['potentialSavings']?.toDouble(),
      createdAt: (data['createdAt'] as Timestamp).toDate(),
      isRead: data['isRead'] ?? false,
      isDismissed: data['isDismissed'] ?? false,
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'userId': userId,
      'type': type.name,
      'priority': priority.name,
      'title': title,
      'description': description,
      'data': data,
      'actionableSteps': actionableSteps,
      'potentialSavings': potentialSavings,
      'createdAt': Timestamp.fromDate(createdAt),
      'isRead': isRead,
      'isDismissed': isDismissed,
    };
  }

  AIInsightModel copyWith({
    String? id,
    String? userId,
    InsightType? type,
    InsightPriority? priority,
    String? title,
    String? description,
    Map<String, dynamic>? data,
    List<String>? actionableSteps,
    double? potentialSavings,
    DateTime? createdAt,
    bool? isRead,
    bool? isDismissed,
  }) {
    return AIInsightModel(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      type: type ?? this.type,
      priority: priority ?? this.priority,
      title: title ?? this.title,
      description: description ?? this.description,
      data: data ?? this.data,
      actionableSteps: actionableSteps ?? this.actionableSteps,
      potentialSavings: potentialSavings ?? this.potentialSavings,
      createdAt: createdAt ?? this.createdAt,
      isRead: isRead ?? this.isRead,
      isDismissed: isDismissed ?? this.isDismissed,
    );
  }
}

class FinancialPrediction {
  final String userId;
  final DateTime predictionDate;
  final double predictedBalance;
  final double predictedIncome;
  final double predictedExpenses;
  final Map<String, double> categoryPredictions;
  final double confidence;
  final List<String> assumptions;

  FinancialPrediction({
    required this.userId,
    required this.predictionDate,
    required this.predictedBalance,
    required this.predictedIncome,
    required this.predictedExpenses,
    required this.categoryPredictions,
    required this.confidence,
    required this.assumptions,
  });

  Map<String, dynamic> toMap() {
    return {
      'userId': userId,
      'predictionDate': Timestamp.fromDate(predictionDate),
      'predictedBalance': predictedBalance,
      'predictedIncome': predictedIncome,
      'predictedExpenses': predictedExpenses,
      'categoryPredictions': categoryPredictions,
      'confidence': confidence,
      'assumptions': assumptions,
    };
  }
}

class SpendingPattern {
  final String category;
  final double averageAmount;
  final int frequency;
  final String trend;
  final List<DateTime> occurrences;

  SpendingPattern({
    required this.category,
    required this.averageAmount,
    required this.frequency,
    required this.trend,
    required this.occurrences,
  });
}

class AIRecommendation {
  final String title;
  final String description;
  final String category;
  final double potentialSavings;
  final int priority;
  final List<String> steps;

  AIRecommendation({
    required this.title,
    required this.description,
    required this.category,
    required this.potentialSavings,
    required this.priority,
    required this.steps,
  });
}
