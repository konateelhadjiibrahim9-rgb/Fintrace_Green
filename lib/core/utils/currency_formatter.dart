import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fin_trace/core/services/currency_service.dart';
import 'package:fin_trace/presentation/providers/user_preferences_provider.dart';

/// Extension pour faciliter le formatage des montants dans les widgets
extension CurrencyFormatterExtension on double {
  String formatCurrency(String currencyCode) {
    return CurrencyService.formatAmount(this, currencyCode);
  }

  String formatCurrencyCompact(String currencyCode) {
    return CurrencyService.formatAmountCompact(this, currencyCode);
  }
}

/// Helper pour formater les montants avec la devise de l'utilisateur
class CurrencyFormatter {
  final String currencyCode;

  CurrencyFormatter(this.currencyCode);

  String format(double amount) {
    return CurrencyService.formatAmount(amount, currencyCode);
  }

  String formatCompact(double amount) {
    return CurrencyService.formatAmountCompact(amount, currencyCode);
  }

  String get symbol => CurrencyService.getCurrencySymbol(currencyCode);
  String get name => CurrencyService.getCurrencyName(currencyCode);
  CurrencyInfo get info => CurrencyService.getCurrencyInfo(currencyCode);
}

/// Provider pour CurrencyFormatter
final currencyFormatterProvider = Provider<CurrencyFormatter>((ref) {
  final currency = ref.watch(currencyProvider);
  return CurrencyFormatter(currency);
});
