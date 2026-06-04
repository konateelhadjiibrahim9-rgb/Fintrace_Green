import 'package:cloud_firestore/cloud_firestore.dart';

enum RuleCondition { contains, equals, greaterThan, lessThan, startsWith }

enum RuleAction { autoCategorize, autoTag, autoApprove, highlight, notify }

enum RuleTransactionType { income, expense, both }

/// Modèle complet pour les règles de transactions avec conditions avancées
class TransactionRuleModel {
  final String id;
  final String userId;
  final String name;
  final String description;

  /// Champ cible: 'title', 'description', 'amount'
  final String targetField;

  /// Type de condition à vérifier
  final RuleCondition condition;

  /// Valeur pour la comparaison
  final String conditionValue;

  /// Type de transaction (INCOME, EXPENSE, BOTH)
  final RuleTransactionType transactionType;

  /// Catégorie à assigner automatiquement
  final String? targetCategory;

  /// Tags à appliquer automatiquement
  final List<String>? targetTags;

  /// Action à effectuer
  final RuleAction action;

  /// Priorité d'exécution (plus élevé = appliqué d'abord)
  final int priority;

  /// Si la règle est activée
  final bool isActive;

  /// Nombre de fois exécutée
  final int? executionCount;

  /// Notes ou description supplémentaire
  final String? notes;

  /// Dates de création et modification
  final DateTime createdAt;
  final DateTime updatedAt;

  TransactionRuleModel({
    required this.id,
    required this.userId,
    required this.name,
    required this.description,
    required this.targetField,
    required this.condition,
    required this.conditionValue,
    required this.transactionType,
    this.targetCategory,
    this.targetTags,
    required this.action,
    required this.priority,
    required this.isActive,
    this.executionCount,
    this.notes,
    required this.createdAt,
    required this.updatedAt,
  });

  /// Vérifier si cette règle s'applique à un titre, description et montant donnés
  bool matches(
    String title,
    String description,
    double? amount,
    String transactionType,
  ) {
    // Vérifier le type de transaction
    if (this.transactionType == RuleTransactionType.income &&
        transactionType == 'EXPENSE') {
      return false;
    }
    if (this.transactionType == RuleTransactionType.expense &&
        transactionType == 'INCOME') {
      return false;
    }

    // Déterminer le texte cible
    final targetText = targetField == 'title'
        ? title
        : targetField == 'description'
        ? description
        : (amount?.toString() ?? '');

    // Appliquer la condition
    switch (condition) {
      case RuleCondition.contains:
        return targetText.toLowerCase().contains(conditionValue.toLowerCase());

      case RuleCondition.equals:
        return targetText.toLowerCase() == conditionValue.toLowerCase();

      case RuleCondition.startsWith:
        return targetText.toLowerCase().startsWith(
          conditionValue.toLowerCase(),
        );

      case RuleCondition.greaterThan:
        if (amount == null) return false;
        final threshold = double.tryParse(conditionValue) ?? 0;
        return amount > threshold;

      case RuleCondition.lessThan:
        if (amount == null) return false;
        final threshold = double.tryParse(conditionValue) ?? 0;
        return amount < threshold;
    }
  }

  TransactionRuleModel copyWith({
    String? id,
    String? userId,
    String? name,
    String? description,
    String? targetField,
    RuleCondition? condition,
    String? conditionValue,
    RuleTransactionType? transactionType,
    String? targetCategory,
    List<String>? targetTags,
    RuleAction? action,
    int? priority,
    bool? isActive,
    int? executionCount,
    String? notes,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return TransactionRuleModel(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      name: name ?? this.name,
      description: description ?? this.description,
      targetField: targetField ?? this.targetField,
      condition: condition ?? this.condition,
      conditionValue: conditionValue ?? this.conditionValue,
      transactionType: transactionType ?? this.transactionType,
      targetCategory: targetCategory ?? this.targetCategory,
      targetTags: targetTags ?? this.targetTags,
      action: action ?? this.action,
      priority: priority ?? this.priority,
      isActive: isActive ?? this.isActive,
      executionCount: executionCount ?? this.executionCount,
      notes: notes ?? this.notes,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  factory TransactionRuleModel.fromJson(Map<String, dynamic> json) {
    return TransactionRuleModel(
      id: json['id'] ?? '',
      userId: json['userId'] ?? '',
      name: json['name'] ?? '',
      description: json['description'] ?? '',
      targetField: json['targetField'] ?? 'title',
      condition: RuleCondition.values.byName(json['condition'] ?? 'contains'),
      conditionValue: json['conditionValue'] ?? '',
      transactionType: RuleTransactionType.values.byName(
        json['transactionType'] ?? 'both',
      ),
      targetCategory: json['targetCategory'],
      targetTags: (json['targetTags'] as List?)?.cast<String>(),
      action: RuleAction.values.byName(json['action'] ?? 'autoCategorize'),
      priority: json['priority'] ?? 0,
      isActive: json['isActive'] ?? true,
      executionCount: json['executionCount'],
      notes: json['notes'],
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
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'userId': userId,
      'name': name,
      'description': description,
      'targetField': targetField,
      'condition': condition.name,
      'conditionValue': conditionValue,
      'transactionType': transactionType.name,
      'targetCategory': targetCategory,
      'targetTags': targetTags,
      'action': action.name,
      'priority': priority,
      'isActive': isActive,
      'executionCount': executionCount,
      'notes': notes,
      'createdAt': Timestamp.fromDate(createdAt),
      'updatedAt': Timestamp.fromDate(updatedAt),
    };
  }
}
