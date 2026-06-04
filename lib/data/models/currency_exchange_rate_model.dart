/// Modèle pour la conversion des devises
class CurrencyExchangeRateModel {
  final String id;
  final String baseCurrency; // Ex: XOF
  final String targetCurrency; // Ex: USD
  final double rate;
  final DateTime lastUpdated;
  final String source; // Où les taux proviennent

  CurrencyExchangeRateModel({
    required this.id,
    required this.baseCurrency,
    required this.targetCurrency,
    required this.rate,
    required this.lastUpdated,
    required this.source,
  });

  /// Convertir un montant
  double convert(double amount) {
    return amount * rate;
  }

  /// Inverser le taux (pour la conversion inverse)
  double getInverseRate() {
    return 1 / rate;
  }

  factory CurrencyExchangeRateModel.fromJson(Map<String, dynamic> json) {
    return CurrencyExchangeRateModel(
      id: json['id'] ?? '',
      baseCurrency: json['baseCurrency'] ?? 'XOF',
      targetCurrency: json['targetCurrency'] ?? 'USD',
      rate: (json['rate'] as num?)?.toDouble() ?? 1.0,
      lastUpdated: json['lastUpdated'] is DateTime
          ? json['lastUpdated']
          : DateTime.parse(
              json['lastUpdated'] ?? DateTime.now().toIso8601String(),
            ),
      source: json['source'] ?? 'manual',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'baseCurrency': baseCurrency,
      'targetCurrency': targetCurrency,
      'rate': rate,
      'lastUpdated': lastUpdated,
      'source': source,
    };
  }
}
