import 'package:dio/dio.dart';
import '../models/currency_exchange_rate_model.dart';
import '../models/supported_currency.dart';
import '../../core/utils/app_logger.dart';

/// Service pour les taux de change et conversions de devises
class CurrencyConversionService {
  final Dio dio;
  final String apiBaseUrl;
  static const String _apiProvider = 'exchangerate-api.com'; // Ou autre API

  CurrencyConversionService({required this.dio, required this.apiBaseUrl});

  /// Obtenir le taux de change entre deux devises
  Future<CurrencyExchangeRateModel?> getExchangeRate(
    String baseCurrency,
    String targetCurrency,
  ) async {
    try {
      // Vérifier si les devises sont les mêmes
      if (baseCurrency == targetCurrency) {
        return CurrencyExchangeRateModel(
          id: '${baseCurrency}_$targetCurrency',
          baseCurrency: baseCurrency,
          targetCurrency: targetCurrency,
          rate: 1.0,
          lastUpdated: DateTime.now(),
          source: 'identity',
        );
      }

      // Appel à l'API de taux de change
      final response = await dio.get(
        'https://api.exchangerate-api.com/v4/latest/$baseCurrency',
      );

      if (response.statusCode == 200) {
        final data = response.data;
        final rates = data['rates'] as Map<String, dynamic>;
        final rate = (rates[targetCurrency] as num?)?.toDouble() ?? 1.0;

        return CurrencyExchangeRateModel(
          id: '${baseCurrency}_$targetCurrency',
          baseCurrency: baseCurrency,
          targetCurrency: targetCurrency,
          rate: rate,
          lastUpdated: DateTime.now(),
          source: _apiProvider,
        );
      }

      return null;
    } catch (e) {
      AppLogger.error('Erreur récupération taux change', e, StackTrace.current);
      return null;
    }
  }

  /// Convertir un montant d'une devise à une autre
  Future<double?> convertAmount(
    double amount,
    String fromCurrency,
    String toCurrency,
  ) async {
    try {
      if (fromCurrency == toCurrency) {
        return amount;
      }

      final rate = await getExchangeRate(fromCurrency, toCurrency);
      if (rate != null) {
        return rate.convert(amount);
      }

      return null;
    } catch (e) {
      AppLogger.error('Erreur conversion devise', e, StackTrace.current);
      return null;
    }
  }

  /// Obtenir les taux pour toutes les devises supportées
  Future<Map<String, double>> getAllRates(String baseCurrency) async {
    try {
      final response = await dio.get(
        'https://api.exchangerate-api.com/v4/latest/$baseCurrency',
      );

      if (response.statusCode == 200) {
        final data = response.data;
        final rates = Map<String, double>.from(
          (data['rates'] as Map<String, dynamic>).map(
            (k, v) => MapEntry(k, (v as num).toDouble()),
          ),
        );
        return rates;
      }

      return {};
    } catch (e) {
      AppLogger.error('Erreur récupération tous taux', e, StackTrace.current);
      return {};
    }
  }

  /// Formater un montant avec la devise
  String formatCurrency(double amount, SupportedCurrency currency) {
    // Formater selon le nombre de décimales approprié
    final decimals = currency == SupportedCurrency.jpy ? 0 : 2;
    final formatted = amount.toStringAsFixed(decimals);
    return '${currency.symbol}$formatted';
  }
}
