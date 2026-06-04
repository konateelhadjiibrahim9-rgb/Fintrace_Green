/// Modèle pour l'empreinte carbone d'une transaction
class CarbonFootprint {
  final String transactionId;
  final double amount;
  final String category;
  final double carbonKg; // CO2 en kg
  final String esgCategory;
  final double emissionFactor;
  final bool isHighImpact;
  final List<SustainableAlternative> alternatives;
  final DateTime createdAt;

  CarbonFootprint({
    required this.transactionId,
    required this.amount,
    required this.category,
    required this.carbonKg,
    required this.esgCategory,
    required this.emissionFactor,
    required this.isHighImpact,
    required this.alternatives,
    required this.createdAt,
  });

  Map<String, dynamic> toFirestore() {
    return {
      'transactionId': transactionId,
      'amount': amount,
      'category': category,
      'carbonKg': carbonKg,
      'esgCategory': esgCategory,
      'emissionFactor': emissionFactor,
      'isHighImpact': isHighImpact,
      'alternatives': alternatives.map((a) => a.toMap()).toList(),
      'createdAt': createdAt.toIso8601String(),
    };
  }

  factory CarbonFootprint.fromFirestore(Map<String, dynamic> data) {
    return CarbonFootprint(
      transactionId: data['transactionId'],
      amount: (data['amount'] ?? 0).toDouble(),
      category: data['category'],
      carbonKg: (data['carbonKg'] ?? 0).toDouble(),
      esgCategory: data['esgCategory'],
      emissionFactor: (data['emissionFactor'] ?? 0).toDouble(),
      isHighImpact: data['isHighImpact'] ?? false,
      alternatives:
          (data['alternatives'] as List<dynamic>?)
              ?.map((a) => SustainableAlternative.fromMap(a))
              .toList() ??
          [],
      createdAt: DateTime.parse(data['createdAt']),
    );
  }
}

/// Alternative durable pour une transaction
class SustainableAlternative {
  final String name;
  final String description;
  final double carbonReduction; // 0-1, pourcentage de réduction
  final double costDifference; // négatif = moins cher, positif = plus cher
  final String difficulty; // Facile, Modéré, Difficile

  SustainableAlternative({
    required this.name,
    required this.description,
    required this.carbonReduction,
    required this.costDifference,
    required this.difficulty,
  });

  Map<String, dynamic> toMap() {
    return {
      'name': name,
      'description': description,
      'carbonReduction': carbonReduction,
      'costDifference': costDifference,
      'difficulty': difficulty,
    };
  }

  factory SustainableAlternative.fromMap(Map<String, dynamic> data) {
    return SustainableAlternative(
      name: data['name'],
      description: data['description'],
      carbonReduction: (data['carbonReduction'] ?? 0).toDouble(),
      costDifference: (data['costDifference'] ?? 0).toDouble(),
      difficulty: data['difficulty'],
    );
  }
}

/// Enum pour la tendance de l'empreinte carbone
enum CarbonTrendEnum { increasing, decreasing, stable }

/// Tendance d'empreinte carbone sur une période
class CarbonTrend {
  final DateTime startDate;
  final DateTime endDate;
  final Map<String, double> monthlyFootprints;
  final double totalFootprint;
  final double trendPercentage; // positif = augmentation, négatif = diminution
  final int transactionCount;

  CarbonTrend({
    required this.startDate,
    required this.endDate,
    required this.monthlyFootprints,
    required this.totalFootprint,
    required this.trendPercentage,
    required this.transactionCount,
  });

  String get trendDescription {
    if (trendPercentage > 10) return 'Augmentation significative';
    if (trendPercentage > 0) return 'Augmentation légère';
    if (trendPercentage < -10) return 'Diminution significative';
    if (trendPercentage < 0) return 'Diminution légère';
    return 'Stable';
  }
}
