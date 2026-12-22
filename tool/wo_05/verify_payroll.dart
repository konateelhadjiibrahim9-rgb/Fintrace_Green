import 'dart:io';

import 'package:fin_trace/domain/payroll/payroll_prototype.dart';

void check(bool condition, String message) {
  if (!condition) throw StateError(message);
}

void expectFailure<T>(void Function() action) {
  try {
    action();
  } catch (error) {
    if (error is T) return;
    rethrow;
  }
  throw StateError('Erreur attendue : $T');
}

PayrollSlip slip({String id = 'fiche-1', int deduction = 20000}) => PayrollSlip(
  id: id,
  businessId: 'business-fictif',
  employeeId: 'personne-fictive-1',
  period: PayrollMonth(2026, 12),
  base: XofAmount.whole(300000),
  bonuses: [PayrollLine('Prime fictive', XofAmount.whole(30000))],
  deductions: [PayrollLine('Retenue fictive', XofAmount.whole(deduction))],
);

void main() {
  final cases = <String, void Function()>{
    'montants entiers et bornes': () {
      check(XofAmount.parseWhole(' 123 ').value == 123, 'Lecture entière');
      expectFailure<FormatException>(() => XofAmount.parseWhole('1.2'));
      expectFailure<FormatException>(() => XofAmount.parseWhole('-1'));
      expectFailure<RangeError>(() => XofAmount.whole(-1));
      expectFailure<RangeError>(() => XofAmount.parseWhole('9007199254740992'));
      expectFailure<RangeError>(
        () => XofAmount.parseWhole('9007199254740991').plus(XofAmount.whole(1)),
      );
    },
    'arrondi explicite à l’unité': () {
      check(XofAmount.roundDecimal('12.49').value == 12, 'Arrondi inférieur');
      check(XofAmount.roundDecimal('12.50').value == 13, 'Demi unité');
      check(XofAmount.roundDecimal('12.999').value == 13, 'Arrondi supérieur');
      expectFailure<FormatException>(() => XofAmount.roundDecimal('-0.5'));
      expectFailure<FormatException>(() => XofAmount.roundDecimal('1,5'));
      expectFailure<RangeError>(
        () => XofAmount.roundDecimal('9007199254740991.5'),
      );
    },
    'brut, retenues et net': () {
      final example = slip();
      check(example.gross.value == 330000, 'Brut');
      check(example.withheld.value == 20000, 'Retenues');
      check(example.net.value == 310000, 'Net');
      expectFailure<ArgumentError>(() => slip(deduction: 330001));
      expectFailure<RangeError>(() => slip(deduction: -1));
      expectFailure<ArgumentError>(() => PayrollMonth(2026, 13));
    },
    'fiche unique par personne et mois': () {
      final prototype = PayrollPrototype(
        businessId: 'business-fictif',
        cashboxes: {'caisse': XofAmount.whole(500000)},
      );
      prototype.addSlip(slip());
      expectFailure<StateError>(() => prototype.addSlip(slip(id: 'fiche-2')));
      expectFailure<StateError>(
        () => prototype.addSlip(
          PayrollSlip(
            id: 'fiche-autre-entreprise',
            businessId: 'business-autre',
            employeeId: 'personne-fictive-2',
            period: PayrollMonth(2026, 12),
            base: XofAmount.whole(1),
            bonuses: const [],
            deductions: const [],
          ),
        ),
      );
    },
    'confirmation et rejeu sans second débit': () {
      final prototype = PayrollPrototype(
        businessId: 'business-fictif',
        cashboxes: {'caisse': XofAmount.whole(500000)},
      );
      prototype.addSlip(slip());
      final payment = prototype.confirmPayment(
        slipId: 'fiche-1',
        cashboxId: 'caisse',
        paymentDate: DateTime(2027, 1, 3),
      );
      check(payment.amount.value == 310000, 'Montant payé');
      check(payment.paymentDate == DateTime.utc(2027, 1, 3), 'Date paiement');
      check(prototype.balance('caisse').value == 190000, 'Premier débit');
      final replay = prototype.confirmPayment(
        slipId: 'fiche-1',
        cashboxId: 'caisse',
        paymentDate: DateTime(2027, 1, 3, 15),
      );
      check(identical(payment, replay), 'Même confirmation');
      check(prototype.balance('caisse').value == 190000, 'Aucun second débit');
      expectFailure<StateError>(
        () => prototype.confirmPayment(
          slipId: 'fiche-1',
          cashboxId: 'caisse',
          paymentDate: DateTime(2027, 1, 4),
        ),
      );
      expectFailure<StateError>(
        () => prototype.confirmPayment(
          slipId: 'fiche-1',
          cashboxId: 'autre',
          paymentDate: DateTime(2027, 1, 3),
        ),
      );
      check(prototype.balance('caisse').value == 190000, 'Conflits sans débit');
    },
    'échec sans débit': () {
      final prototype = PayrollPrototype(
        businessId: 'business-fictif',
        cashboxes: {'caisse': XofAmount.whole(100)},
      );
      prototype.addSlip(slip());
      expectFailure<StateError>(
        () => prototype.confirmPayment(
          slipId: 'fiche-1',
          cashboxId: 'caisse',
          paymentDate: DateTime(2027, 1, 3),
        ),
      );
      check(prototype.balance('caisse').value == 100, 'Solde intact');
      expectFailure<StateError>(
        () => prototype.confirmPayment(
          slipId: 'inconnue',
          cashboxId: 'caisse',
          paymentDate: DateTime(2027, 1, 3),
        ),
      );
      final zero = PayrollPrototype(
        businessId: 'business-fictif',
        cashboxes: {'caisse': XofAmount.whole(500000)},
      );
      zero.addSlip(slip(deduction: 330000));
      expectFailure<StateError>(
        () => zero.confirmPayment(
          slipId: 'fiche-1',
          cashboxId: 'caisse',
          paymentDate: DateTime(2027, 1, 3),
        ),
      );
      check(zero.balance('caisse').value == 500000, 'Net nul sans débit');
    },
  };

  for (final entry in cases.entries) {
    try {
      entry.value();
      stdout.writeln('OK ${entry.key}');
    } catch (error, stack) {
      stderr.writeln('ÉCHEC ${entry.key}: $error\n$stack');
      exitCode = 1;
    }
  }
}
