import 'package:fin_trace/core/utils/app_logger.dart';

/// Taux de change fixes (par rapport à XOF)
/// XOF = Franc CFA Ouest Africain (devise de base pour Côte d'Ivoire)
const Map<String, double> exchangeRates = {
  'XOF': 1.0, // Base currency
  'EUR': 0.00152, // 1 XOF = 0.00152 EUR
  'USD': 0.00165, // 1 XOF = 0.00165 USD
};

class CurrencyConverter {
  /// Convertit un montant d'une devise à une autre
  /// [amount] : montant à convertir
  /// [fromCurrency] : devise source
  /// [toCurrency] : devise cible
  static double convert({
    required double amount,
    required String fromCurrency,
    required String toCurrency,
  }) {
    if (fromCurrency == toCurrency) return amount;

    final fromRate = exchangeRates[fromCurrency];
    final toRate = exchangeRates[toCurrency];

    if (fromRate == null || toRate == null) {
      AppLogger.error(
        '❌ Taux de change non trouvé',
        Exception('From: $fromCurrency, To: $toCurrency'),
        StackTrace.current,
      );
      return amount;
    }

    // Convertir vers la devise de base (XOF) puis vers la cible
    final amountInXof = amount / fromRate;
    final convertedAmount = amountInXof * toRate;

    AppLogger.info(
      '💱 Conversion: $amount $fromCurrency = ${convertedAmount.toStringAsFixed(2)} $toCurrency',
    );

    return convertedAmount;
  }

  /// Formate un montant avec la devise
  static String formatAmount({
    required double amount,
    required String currency,
    int decimals = 2,
  }) {
    return '${amount.toStringAsFixed(decimals)} $currency';
  }

  /// Obtient le symbole de la devise
  static String getCurrencySymbol(String currency) {
    return switch (currency) {
      'XOF' => 'Fr',
      'EUR' => '€',
      'USD' => '\$',
      _ => currency,
    };
  }
}
