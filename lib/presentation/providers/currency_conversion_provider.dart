import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fin_trace/presentation/providers/user_preferences_provider.dart';
import 'package:fin_trace/core/utils/currency_converter.dart';

/// Extension provider pour convertir n'importe quel montant selon la devise actuelle
final amountConverterProvider = Provider<double Function(double)>((ref) {
  final targetCurrency = ref.watch(currencyProvider);

  return (double amount) {
    if (targetCurrency == 'XOF') {
      return amount;
    }

    return CurrencyConverter.convert(
      amount: amount,
      fromCurrency: 'XOF',
      toCurrency: targetCurrency,
    );
  };
});

/// Provider qui retourne la devise courante pour l'affichage
final currencySymbolProvider = Provider<String>((ref) {
  final currency = ref.watch(currencyProvider);
  return CurrencyConverter.getCurrencySymbol(currency);
});

/// Provider qui formate un montant avec la devise courante
final formattedAmountProvider = Provider<String Function(double)>((ref) {
  final currency = ref.watch(currencyProvider);
  final converter = ref.watch(amountConverterProvider);

  return (double amount) {
    final converted = converter(amount);
    return CurrencyConverter.formatAmount(
      amount: converted,
      currency: currency,
      decimals: 0, // XOF n'a pas de décimales, EUR et USD ont 2 décimales
    );
  };
});
