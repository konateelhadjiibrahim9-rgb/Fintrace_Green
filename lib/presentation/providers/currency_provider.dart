import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:dio/dio.dart';
import '../../data/models/currency_exchange_rate_model.dart';
import '../../data/models/supported_currency.dart';
import '../../data/services/currency_conversion_service.dart';
import '../../core/utils/app_logger.dart';

// Service provider
final currencyConversionServiceProvider = Provider((ref) {
  final dio = Dio();
  return CurrencyConversionService(
    dio: dio,
    apiBaseUrl: 'https://api.exchangerate-api.com/v4',
  );
});

// Provider pour l'utilisateur devise principale
final userDefaultCurrencyProvider = StateProvider<SupportedCurrency>(
  (ref) => SupportedCurrency.xof,
);

// Provider pour la devise de comparaison
final comparisonCurrencyProvider = StateProvider<SupportedCurrency>(
  (ref) => SupportedCurrency.usd,
);

// Provider pour les taux de change
final exchangeRateProvider =
    FutureProvider.family<CurrencyExchangeRateModel?, (String, String)>((
      ref,
      currencies,
    ) async {
      final service = ref.watch(currencyConversionServiceProvider);
      return service.getExchangeRate(currencies.$1, currencies.$2);
    });

// Provider pour tous les taux
final allExchangeRatesProvider =
    FutureProvider.family<Map<String, double>, String>((
      ref,
      baseCurrency,
    ) async {
      final service = ref.watch(currencyConversionServiceProvider);
      return service.getAllRates(baseCurrency);
    });

// Provider pour convertir un montant
final convertCurrencyProvider =
    FutureProvider.family<double?, (double, String, String)>((
      ref,
      params,
    ) async {
      final service = ref.watch(currencyConversionServiceProvider);
      return service.convertAmount(params.$1, params.$2, params.$3);
    });

// Notifier pour gérer les devises
class CurrencyPreferencesNotifier extends StateNotifier<Map<String, dynamic>> {
  final SharedPreferences prefs;

  CurrencyPreferencesNotifier(this.prefs)
    : super({
        'defaultCurrency': SupportedCurrency.xof.code,
        'compareCurrency': SupportedCurrency.usd.code,
        'showMultipleCurrencies': false,
      });

  /// Définir la devise par défaut
  Future<void> setDefaultCurrency(SupportedCurrency currency) async {
    try {
      await prefs.setString('defaultCurrency', currency.code);
      state = {...state, 'defaultCurrency': currency.code};
      AppLogger.info('Devise par défaut définie: ${currency.code}');
    } catch (e) {
      AppLogger.error('Erreur définition devise', e, StackTrace.current);
    }
  }

  /// Définir la devise de comparaison
  Future<void> setCompareCurrency(SupportedCurrency currency) async {
    try {
      await prefs.setString('compareCurrency', currency.code);
      state = {...state, 'compareCurrency': currency.code};
      AppLogger.info('Devise de comparaison définie: ${currency.code}');
    } catch (e) {
      AppLogger.error(
        'Erreur définition devise comparaison',
        e,
        StackTrace.current,
      );
    }
  }

  /// Activer/désactiver affichage multi-devises
  Future<void> setShowMultipleCurrencies(bool show) async {
    try {
      await prefs.setBool('showMultipleCurrencies', show);
      state = {...state, 'showMultipleCurrencies': show};
      AppLogger.info('Affichage multi-devises: $show');
    } catch (e) {
      AppLogger.error('Erreur activation multi-devises', e, StackTrace.current);
    }
  }

  /// Charger les préférences
  void loadPreferences() {
    final defaultCurr = prefs.getString('defaultCurrency') ?? 'XOF';
    final compareCurr = prefs.getString('compareCurrency') ?? 'USD';
    final showMulti = prefs.getBool('showMultipleCurrencies') ?? false;

    state = {
      'defaultCurrency': defaultCurr,
      'compareCurrency': compareCurr,
      'showMultipleCurrencies': showMulti,
    };
  }
}

// Provider pour les préférences de devises
final currencyPreferencesProvider =
    StateNotifierProvider<CurrencyPreferencesNotifier, Map<String, dynamic>>((
      ref,
    ) {
      return CurrencyPreferencesNotifier(
        SharedPreferences.getInstance() as SharedPreferences,
      );
    });
