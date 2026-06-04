import 'package:intl/intl.dart';

class CurrencyService {
  static final Map<String, CurrencyInfo> _currencies = {
    'XOF': CurrencyInfo(
      code: 'XOF',
      symbol: 'FCFA',
      name: 'Franc CFA',
      decimalDigits: 0,
      symbolPosition: SymbolPosition.after,
    ),
    'EUR': CurrencyInfo(
      code: 'EUR',
      symbol: '€',
      name: 'Euro',
      decimalDigits: 2,
      symbolPosition: SymbolPosition.after,
    ),
    'USD': CurrencyInfo(
      code: 'USD',
      symbol: '\$',
      name: 'US Dollar',
      decimalDigits: 2,
      symbolPosition: SymbolPosition.before,
    ),
  };

  static CurrencyInfo getCurrencyInfo(String currencyCode) {
    return _currencies[currencyCode] ?? _currencies['XOF']!;
  }

  static String formatAmount(double amount, String currencyCode) {
    final currency = getCurrencyInfo(currencyCode);
    final formatter = NumberFormat.currency(
      symbol: '',
      decimalDigits: currency.decimalDigits,
      locale: currencyCode == 'XOF' ? 'fr_FR' : 'en_US',
    );

    final formattedAmount = formatter.format(amount);

    if (currency.symbolPosition == SymbolPosition.before) {
      return '${currency.symbol}$formattedAmount';
    } else {
      return '$formattedAmount ${currency.symbol}';
    }
  }

  static String formatAmountCompact(double amount, String currencyCode) {
    final currency = getCurrencyInfo(currencyCode);
    String compactAmount;

    if (amount.abs() >= 1000000) {
      compactAmount = '${(amount / 1000000).toStringAsFixed(1)}M';
    } else if (amount.abs() >= 1000) {
      compactAmount = '${(amount / 1000).toStringAsFixed(1)}K';
    } else {
      compactAmount = amount.toStringAsFixed(currency.decimalDigits);
    }

    if (currency.symbolPosition == SymbolPosition.before) {
      return '${currency.symbol}$compactAmount';
    } else {
      return '$compactAmount ${currency.symbol}';
    }
  }

  static List<String> getAvailableCurrencies() {
    return _currencies.keys.toList();
  }

  static String getCurrencyName(String currencyCode) {
    return getCurrencyInfo(currencyCode).name;
  }

  static String getCurrencySymbol(String currencyCode) {
    return getCurrencyInfo(currencyCode).symbol;
  }
}

class CurrencyInfo {
  final String code;
  final String symbol;
  final String name;
  final int decimalDigits;
  final SymbolPosition symbolPosition;

  CurrencyInfo({
    required this.code,
    required this.symbol,
    required this.name,
    required this.decimalDigits,
    required this.symbolPosition,
  });
}

enum SymbolPosition { before, after }
