/// Brouillon de reçu à corriger avant confirmation.
class ReceiptDraft {
  ReceiptDraft({
    required String merchant,
    required this.date,
    required String category,
    required String cashboxId,
    required this.amountXof,
  }) : merchant = merchant.trim(),
       category = category.trim(),
       cashboxId = cashboxId.trim() {
    if (this.merchant.isEmpty ||
        this.category.isEmpty ||
        this.cashboxId.isEmpty) {
      throw ArgumentError('Commerçant, catégorie et caisse requis.');
    }
    if (amountXof <= 0 || amountXof > 9007199254740991) {
      throw ArgumentError('Montant XOF invalide.');
    }
  }

  final String merchant;
  final DateTime date;
  final String category;
  final String cashboxId;
  final int amountXof;

  static int? parseAmount(String input) {
    final text = input.trim();
    if (!RegExp(r'^\d+$').hasMatch(text)) {
      return null;
    }
    final value = BigInt.tryParse(text);
    if (value == null ||
        value <= BigInt.zero ||
        value > BigInt.parse('9007199254740991')) {
      return null;
    }
    return value.toInt();
  }
}
