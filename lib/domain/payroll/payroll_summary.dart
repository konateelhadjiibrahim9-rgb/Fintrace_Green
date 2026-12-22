import 'payroll_prototype.dart';

/// Synthèse d’un mois à partir des fiches fournies.
class PayrollSummary {
  PayrollSummary._(
    this.businessId,
    this.period,
    this.count,
    this.gross,
    this.withheld,
    this.net,
  );

  final String businessId;
  final PayrollMonth period;
  final int count;
  final XofAmount gross;
  final XofAmount withheld;
  final XofAmount net;

  factory PayrollSummary.forBusinessMonth(
    String businessId,
    PayrollMonth month,
    Iterable<PayrollSlip> slips,
  ) {
    final scopedBusinessId = businessId.trim();
    if (scopedBusinessId.isEmpty) {
      throw ArgumentError('Identifiant entreprise requis.');
    }
    final employees = <String>{};
    final ids = <String>{};
    var gross = XofAmount.whole(0);
    var withheld = XofAmount.whole(0);
    var net = XofAmount.whole(0);
    for (final slip in slips.where((s) => s.period.key == month.key)) {
      if (slip.businessId != scopedBusinessId) {
        throw ArgumentError('La fiche appartient à une autre entreprise.');
      }
      if (!ids.add(slip.id) || !employees.add(slip.employeeId)) {
        throw ArgumentError('Fiche ou personne en double pour ce mois.');
      }
      gross = gross.plus(slip.gross);
      withheld = withheld.plus(slip.withheld);
      net = net.plus(slip.net);
    }
    return PayrollSummary._(
      scopedBusinessId,
      month,
      ids.length,
      gross,
      withheld,
      net,
    );
  }
}
