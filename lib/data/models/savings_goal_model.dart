import 'package:cloud_firestore/cloud_firestore.dart';

enum SavingsGoalSourceAccountType { bank, mobileMoney }

class SavingsGoalModel {
  final String id;
  final String userId;
  final String name;
  final String description;
  final double targetAmount;
  final double currentAmount;
  final DateTime deadline;
  final String icon; // emoji
  final String color; // hex color
  final bool isCompleted;
  final DateTime createdAt;
  final DateTime updatedAt;
  final List<String> sourceAccountIds; // Comptes sources pour les contributions
  final String? targetAccountId; // Compte de destination (optionnel)
  // Technical idempotency metadata for account-backed contributions. This is
  // not a financial balance and is never included in total account wealth.
  final Map<String, dynamic> contributionLedger;

  SavingsGoalModel({
    required this.id,
    required this.userId,
    required this.name,
    required this.description,
    required this.targetAmount,
    required this.currentAmount,
    required this.deadline,
    required this.icon,
    required this.color,
    required this.isCompleted,
    required this.createdAt,
    required this.updatedAt,
    this.sourceAccountIds = const [], // Par défaut vide
    this.targetAccountId,
    this.contributionLedger = const {},
  });

  double get progressPercentage {
    if (targetAmount == 0) return 0;
    return (currentAmount / targetAmount * 100).clamp(0, 100);
  }

  Duration get timeRemaining {
    return deadline.difference(DateTime.now());
  }

  factory SavingsGoalModel.fromJson(Map<String, dynamic> json) {
    return SavingsGoalModel(
      id: json['id'] ?? '',
      userId: json['userId'] ?? '',
      name: json['name'] ?? '',
      description: json['description'] ?? '',
      targetAmount: (json['targetAmount'] ?? 0).toDouble(),
      currentAmount: (json['currentAmount'] ?? 0).toDouble(),
      deadline: json['deadline'] is Timestamp
          ? (json['deadline'] as Timestamp).toDate()
          : DateTime.parse(
              json['deadline'] ?? DateTime.now().toIso8601String(),
            ),
      icon: json['icon'] ?? '🎯',
      color: json['color'] ?? '#FF6B6B',
      isCompleted: json['isCompleted'] ?? false,
      createdAt: json['createdAt'] is Timestamp
          ? (json['createdAt'] as Timestamp).toDate()
          : DateTime.parse(
              json['createdAt'] ?? DateTime.now().toIso8601String(),
            ),
      updatedAt: json['updatedAt'] is Timestamp
          ? (json['updatedAt'] as Timestamp).toDate()
          : DateTime.parse(
              json['updatedAt'] ?? DateTime.now().toIso8601String(),
            ),
      sourceAccountIds:
          (json['sourceAccountIds'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          [],
      targetAccountId: json['targetAccountId'] as String?,
      contributionLedger: json['contributionLedger'] is Map
          ? Map<String, dynamic>.from(json['contributionLedger'] as Map)
          : {},
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'userId': userId,
      'name': name,
      'description': description,
      'targetAmount': targetAmount,
      'currentAmount': currentAmount,
      'deadline': deadline,
      'icon': icon,
      'color': color,
      'isCompleted': isCompleted,
      'createdAt': createdAt,
      'updatedAt': updatedAt,
      'sourceAccountIds': sourceAccountIds,
      'targetAccountId': targetAccountId,
      'contributionLedger': contributionLedger,
    };
  }

  SavingsGoalModel copyWith({
    String? id,
    String? userId,
    String? name,
    String? description,
    double? targetAmount,
    double? currentAmount,
    DateTime? deadline,
    String? icon,
    String? color,
    bool? isCompleted,
    DateTime? createdAt,
    DateTime? updatedAt,
    List<String>? sourceAccountIds,
    String? targetAccountId,
    Map<String, dynamic>? contributionLedger,
  }) {
    return SavingsGoalModel(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      name: name ?? this.name,
      description: description ?? this.description,
      targetAmount: targetAmount ?? this.targetAmount,
      currentAmount: currentAmount ?? this.currentAmount,
      deadline: deadline ?? this.deadline,
      icon: icon ?? this.icon,
      color: color ?? this.color,
      isCompleted: isCompleted ?? this.isCompleted,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      sourceAccountIds: sourceAccountIds ?? this.sourceAccountIds,
      targetAccountId: targetAccountId ?? this.targetAccountId,
      contributionLedger: contributionLedger ?? this.contributionLedger,
    );
  }
}
