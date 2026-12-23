import 'dart:io';

import 'package:fin_trace/domain/payroll/payroll_prototype.dart';
import 'package:fin_trace/domain/payroll/payroll_summary.dart';

void main() {
  PayrollSlip slip(String id, String employee, int month) => PayrollSlip(
    id: id,
    businessId: 'business-a',
    employeeId: employee,
    period: PayrollMonth(2026, month),
    base: XofAmount.whole(100),
    bonuses: [PayrollLine('Prime', XofAmount.whole(20))],
    deductions: [PayrollLine('Retenue', XofAmount.whole(10))],
  );
  final first = slip('1', 'A', 12);
  final summary = PayrollSummary.forBusinessMonth(
    'business-a',
    PayrollMonth(2026, 12),
    [first, slip('2', 'B', 12), slip('3', 'C', 11)],
  );
  if (summary.count != 2 ||
      summary.gross.value != 240 ||
      summary.withheld.value != 20 ||
      summary.net.value != 220) {
    throw StateError('Synthèse incorrecte');
  }
  var rejected = false;
  try {
    PayrollSummary.forBusinessMonth('business-a', PayrollMonth(2026, 12), [
      first,
      first,
    ]);
  } on ArgumentError {
    rejected = true;
  }
  if (!rejected) throw StateError('Doublon accepté');

  rejected = false;
  try {
    PayrollSummary.forBusinessMonth('business-b', PayrollMonth(2026, 12), [
      first,
    ]);
  } on ArgumentError {
    rejected = true;
  }
  if (!rejected) throw StateError('Fiche interentreprise acceptée');

  stdout.writeln('Synthèse de paie : vérifications réussies.');
}
