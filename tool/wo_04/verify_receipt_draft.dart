import '../../lib/domain/receipts/receipt_draft.dart';

void main() {
  if (ReceiptDraft.parseAmount(' 12500 ') != 12500 ||
      ReceiptDraft.parseAmount('1.5') != null ||
      ReceiptDraft.parseAmount('0') != null ||
      ReceiptDraft.parseAmount('9007199254740992') != null) {
    throw StateError('Lecture des montants incorrecte');
  }
  final draft = ReceiptDraft(
    merchant: ' Boutique ',
    date: DateTime(2026, 12, 1),
    category: ' Transport ',
    cashboxId: ' caisse ',
    amountXof: 12500,
  );
  if (draft.merchant != 'Boutique' || draft.cashboxId != 'caisse') {
    throw StateError('Normalisation incorrecte');
  }
  var rejected = false;
  try {
    ReceiptDraft(
      merchant: '',
      date: DateTime(2026),
      category: 'A',
      cashboxId: 'B',
      amountXof: 1,
    );
  } on ArgumentError {
    rejected = true;
  }
  if (!rejected) throw StateError('Commerçant vide accepté');
  print('Brouillon de reçu : vérifications réussies.');
}
