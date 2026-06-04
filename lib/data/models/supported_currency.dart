/// Supported currencies for the application
enum SupportedCurrency {
  xof('XOF', '₣', 'CFA franc BCEAO'),
  usd('USD', '\$', 'US Dollar'),
  eur('EUR', '€', 'Euro'),
  gbp('GBP', '£', 'British Pound'),
  jpy('JPY', '¥', 'Japanese Yen'),
  cad('CAD', 'C\$', 'Canadian Dollar'),
  aud('AUD', 'A\$', 'Australian Dollar'),
  chf('CHF', 'Fr', 'Swiss Franc'),
  cny('CNY', '¥', 'Chinese Yuan'),
  inr('INR', '₹', 'Indian Rupee');

  final String code;
  final String symbol;
  final String fullName;

  const SupportedCurrency(this.code, this.symbol, this.fullName);

  static SupportedCurrency? fromCode(String code) {
    try {
      return SupportedCurrency.values.firstWhere((c) => c.code == code);
    } catch (e) {
      return null;
    }
  }
}
