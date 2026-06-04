import 'package:cloud_firestore/cloud_firestore.dart';

/// Score ESG complet pour un utilisateur
class ESGScore {
  final String userId;
  final double overallScore; // 0-100
  final double environmentalScore; // 0-100
  final double socialScore; // 0-100
  final double governanceScore; // 0-100
  final double totalCarbonFootprint; // kg CO2 total
  final Map<String, double> categoryBreakdown; // empreinte par catégorie ESG
  final DateTime lastCalculated;
  final List<String> recommendations;

  ESGScore({
    required this.userId,
    required this.overallScore,
    required this.environmentalScore,
    required this.socialScore,
    required this.governanceScore,
    required this.totalCarbonFootprint,
    required this.categoryBreakdown,
    required this.lastCalculated,
    required this.recommendations,
  });

  Map<String, dynamic> toFirestore() {
    return {
      'userId': userId,
      'overallScore': overallScore,
      'environmentalScore': environmentalScore,
      'socialScore': socialScore,
      'governanceScore': governanceScore,
      'totalCarbonFootprint': totalCarbonFootprint,
      'categoryBreakdown': categoryBreakdown,
      'lastCalculated': Timestamp.fromDate(lastCalculated),
      'recommendations': recommendations,
    };
  }

  factory ESGScore.fromFirestore(Map<String, dynamic> data) {
    return ESGScore(
      userId: data['userId'],
      overallScore: (data['overallScore'] ?? 0).toDouble(),
      environmentalScore: (data['environmentalScore'] ?? 0).toDouble(),
      socialScore: (data['socialScore'] ?? 0).toDouble(),
      governanceScore: (data['governanceScore'] ?? 0).toDouble(),
      totalCarbonFootprint: (data['totalCarbonFootprint'] ?? 0).toDouble(),
      categoryBreakdown: Map<String, double>.from(
        data['categoryBreakdown'] ?? {},
      ),
      lastCalculated: (data['lastCalculated'] as Timestamp).toDate(),
      recommendations: List<String>.from(data['recommendations'] ?? []),
    );
  }

  /// Obtenir la note ESG (A+, A, B+, B, C+, C, D)
  String get grade {
    if (overallScore >= 90) return 'A+';
    if (overallScore >= 80) return 'A';
    if (overallScore >= 70) return 'B+';
    if (overallScore >= 60) return 'B';
    if (overallScore >= 50) return 'C+';
    if (overallScore >= 40) return 'C';
    return 'D';
  }

  /// Obtenir la couleur associée au score
  String get scoreColor {
    if (overallScore >= 80) return 'green';
    if (overallScore >= 60) return 'blue';
    if (overallScore >= 40) return 'orange';
    return 'red';
  }

  /// Obtenir la description du score
  String get scoreDescription {
    if (overallScore >= 80) {
      return 'Excellent - Impact environnemental très faible';
    }
    if (overallScore >= 60) return 'Bon - Démarche responsable';
    if (overallScore >= 40) return 'Moyen - Des améliorations sont possibles';
    return 'Faible - Impact nécessitant une attention';
  }
}

/// Objectif ESG personnel
class ESGGoal {
  final String id;
  final String userId;
  final String title;
  final String description;
  final ESGGoalType type;
  final double targetValue; // valeur cible
  final double currentValue; // valeur actuelle
  final DateTime startDate;
  final DateTime targetDate;
  final bool isCompleted;
  final DateTime? completedAt;
  final Map<String, dynamic> metadata;

  ESGGoal({
    required this.id,
    required this.userId,
    required this.title,
    required this.description,
    required this.type,
    required this.targetValue,
    required this.currentValue,
    required this.startDate,
    required this.targetDate,
    required this.isCompleted,
    this.completedAt,
    required this.metadata,
  });

  double get progress {
    if (targetValue == 0) return 0;
    return (currentValue / targetValue).clamp(0, 1);
  }

  int get daysRemaining {
    final now = DateTime.now();
    if (now.isAfter(targetDate)) return 0;
    return targetDate.difference(now).inDays;
  }

  bool get isOverdue {
    return DateTime.now().isAfter(targetDate) && !isCompleted;
  }

  Map<String, dynamic> toFirestore() {
    return {
      'id': id,
      'userId': userId,
      'title': title,
      'description': description,
      'type': type.name,
      'targetValue': targetValue,
      'currentValue': currentValue,
      'startDate': Timestamp.fromDate(startDate),
      'targetDate': Timestamp.fromDate(targetDate),
      'isCompleted': isCompleted,
      'completedAt': completedAt != null
          ? Timestamp.fromDate(completedAt!)
          : null,
      'metadata': metadata,
    };
  }

  factory ESGGoal.fromFirestore(Map<String, dynamic> data) {
    return ESGGoal(
      id: data['id'],
      userId: data['userId'],
      title: data['title'],
      description: data['description'],
      type: ESGGoalType.values.byName(data['type']),
      targetValue: (data['targetValue'] ?? 0).toDouble(),
      currentValue: (data['currentValue'] ?? 0).toDouble(),
      startDate: (data['startDate'] as Timestamp).toDate(),
      targetDate: (data['targetDate'] as Timestamp).toDate(),
      isCompleted: data['isCompleted'] ?? false,
      completedAt: data['completedAt'] != null
          ? (data['completedAt'] as Timestamp).toDate()
          : null,
      metadata: Map<String, dynamic>.from(data['metadata'] ?? {}),
    );
  }
}

enum ESGGoalType {
  carbonReduction, // Réduction carbone (kg CO2)
  esgScore, // Score ESG cible
  sustainableSpending, // Dépenses durables (%)
  localConsumption, // Consommation locale (%)
  transportAlternatives, // Transport alternatif (%)
  wasteReduction, // Réduction déchets
}

/// Conseil ESG personnalisé
class ESGAdvice {
  final String id;
  final String title;
  final String description;
  final String category; // transport, alimentation, shopping, etc.
  final ESGAdviceType type;
  final double potentialImpact; // score improvement
  final String difficulty;
  final List<String> actionSteps;
  final bool isCompleted;
  final DateTime createdAt;

  ESGAdvice({
    required this.id,
    required this.title,
    required this.description,
    required this.category,
    required this.type,
    required this.potentialImpact,
    required this.difficulty,
    required this.actionSteps,
    required this.isCompleted,
    required this.createdAt,
  });

  Map<String, dynamic> toFirestore() {
    return {
      'id': id,
      'title': title,
      'description': description,
      'category': category,
      'type': type.name,
      'potentialImpact': potentialImpact,
      'difficulty': difficulty,
      'actionSteps': actionSteps,
      'isCompleted': isCompleted,
      'createdAt': Timestamp.fromDate(createdAt),
    };
  }

  factory ESGAdvice.fromFirestore(Map<String, dynamic> data) {
    return ESGAdvice(
      id: data['id'],
      title: data['title'],
      description: data['description'],
      category: data['category'],
      type: ESGAdviceType.values.byName(data['type']),
      potentialImpact: (data['potentialImpact'] ?? 0).toDouble(),
      difficulty: data['difficulty'],
      actionSteps: List<String>.from(data['actionSteps'] ?? []),
      isCompleted: data['isCompleted'] ?? false,
      createdAt: (data['createdAt'] as Timestamp).toDate(),
    );
  }
}

enum ESGAdviceType {
  immediate, // Action immédiate
  shortTerm, // Court terme (< 1 mois)
  mediumTerm, // Moyen terme (1-3 mois)
  longTerm, // Long terme (> 3 mois)
  habit, // Changement d'habitude
  investment, // Investissement durable
}
