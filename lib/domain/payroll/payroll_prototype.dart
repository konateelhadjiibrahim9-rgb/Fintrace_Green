/// Prototype de paie en mémoire. Aucun taux légal ni accès externe.
class XofAmount {
  const XofAmount._(this.value);

  static final BigInt maxValue = BigInt.parse('9007199254740991');
  final int value;

  factory XofAmount.whole(int value) => XofAmount._checked(BigInt.from(value));

  factory XofAmount.parseWhole(String input) {
    final text = input.trim();
    if (!RegExp(r'^\d{1,30}$').hasMatch(text)) {
      throw const FormatException('Montant entier XOF attendu.');
    }
    return XofAmount._checked(BigInt.parse(text));
  }

  /// Conversion explicite d’une saisie décimale positive vers le XOF entier.
  /// Une fraction de 0,5 ou plus est arrondie à l’unité supérieure.
  factory XofAmount.roundDecimal(String input) {
    final text = input.trim();
    if (!RegExp(r'^\d{1,30}(\.\d{1,30})?$').hasMatch(text)) {
      throw const FormatException('Montant décimal positif attendu.');
    }
    final parts = text.split('.');
    var amount = BigInt.parse(parts.first);
    if (parts.length == 2 && int.parse(parts[1][0]) >= 5) {
      amount += BigInt.one;
    }
    return XofAmount._checked(amount);
  }

  factory XofAmount._checked(BigInt value) {
    if (value < BigInt.zero || value > maxValue) {
      throw RangeError('Montant XOF hors limites.');
    }
    return XofAmount._(value.toInt());
  }

  XofAmount plus(XofAmount other) =>
      XofAmount._checked(BigInt.from(value) + BigInt.from(other.value));

  XofAmount minus(XofAmount other) =>
      XofAmount._checked(BigInt.from(value) - BigInt.from(other.value));
}

class PayrollMonth {
  PayrollMonth(this.year, this.month) {
    if (year < 1 || year > 9999 || month < 1 || month > 12) {
      throw ArgumentError('Mois de paie invalide.');
    }
  }

  final int year;
  final int month;

  String get key => '$year-${month.toString().padLeft(2, '0')}';
}

class PayrollLine {
  PayrollLine(String label, this.amount) : label = label.trim() {
    if (this.label.isEmpty) throw ArgumentError('Libellé requis.');
  }

  final String label;
  final XofAmount amount;
}

class PayrollSlip {
  factory PayrollSlip({
    required String id,
    required String businessId,
    required String employeeId,
    required PayrollMonth period,
    required XofAmount base,
    required List<PayrollLine> bonuses,
    required List<PayrollLine> deductions,
  }) {
    if (id.trim().isEmpty ||
        businessId.trim().isEmpty ||
        employeeId.trim().isEmpty ||
        base.value == 0) {
      throw ArgumentError(
        'Identifiants entreprise/personne et salaire de base positif requis.',
      );
    }
    final gross = bonuses.fold<XofAmount>(
      base,
      (total, line) => total.plus(line.amount),
    );
    final withheld = deductions.fold<XofAmount>(
      XofAmount.whole(0),
      (total, line) => total.plus(line.amount),
    );
    if (withheld.value > gross.value) {
      throw ArgumentError('Les retenues dépassent le brut.');
    }
    return PayrollSlip._(
      id.trim(),
      businessId.trim(),
      employeeId.trim(),
      period,
      base,
      List.unmodifiable(bonuses),
      List.unmodifiable(deductions),
      gross,
      withheld,
      gross.minus(withheld),
    );
  }

  const PayrollSlip._(
    this.id,
    this.businessId,
    this.employeeId,
    this.period,
    this.base,
    this.bonuses,
    this.deductions,
    this.gross,
    this.withheld,
    this.net,
  );

  final String id;
  final String businessId;
  final String employeeId;
  final PayrollMonth period;
  final XofAmount base;
  final List<PayrollLine> bonuses;
  final List<PayrollLine> deductions;
  final XofAmount gross;
  final XofAmount withheld;
  final XofAmount net;
}

class PayrollPayment {
  const PayrollPayment({
    required this.slipId,
    required this.cashboxId,
    required this.paymentDate,
    required this.amount,
  });

  final String slipId;
  final String cashboxId;

  /// Date civile du décaissement, indépendante du mois de paie.
  final DateTime paymentDate;
  final XofAmount amount;
}

/// Simulation synchrone limitée à une entreprise fictive.
class PayrollPrototype {
  PayrollPrototype({
    required this.businessId,
    required Map<String, XofAmount> cashboxes,
  }) : _balances = Map.of(cashboxes) {
    if (businessId.trim().isEmpty) {
      throw ArgumentError('Identifiant entreprise requis.');
    }
    if (_balances.keys.any((id) => id.trim().isEmpty)) {
      throw ArgumentError('Identifiant de caisse requis.');
    }
  }

  final String businessId;
  final Map<String, XofAmount> _balances;
  final Map<String, PayrollSlip> _slips = {};
  final Map<String, PayrollPayment> _payments = {};

  void addSlip(PayrollSlip slip) {
    if (slip.businessId != businessId) {
      throw StateError('La fiche appartient à une autre entreprise.');
    }
    if (_slips.containsKey(slip.id) ||
        _slips.values.any(
          (existing) =>
              existing.employeeId == slip.employeeId &&
              existing.period.key == slip.period.key,
        )) {
      throw StateError('Fiche déjà présente pour cet identifiant ou mois.');
    }
    _slips[slip.id] = slip;
  }

  XofAmount balance(String cashboxId) =>
      _balances[cashboxId] ?? (throw StateError('Caisse inconnue.'));

  PayrollPayment confirmPayment({
    required String slipId,
    required String cashboxId,
    required DateTime paymentDate,
  }) {
    final date = DateTime.utc(
      paymentDate.year,
      paymentDate.month,
      paymentDate.day,
    );
    final previous = _payments[slipId];
    if (previous != null) {
      if (previous.cashboxId != cashboxId || previous.paymentDate != date) {
        throw StateError(
          'Confirmation incompatible avec le paiement existant.',
        );
      }
      return previous;
    }
    final slip = _slips[slipId] ?? (throw StateError('Fiche inconnue.'));
    final current = balance(cashboxId);
    if (slip.net.value == 0 || current.value < slip.net.value) {
      throw StateError('Net nul ou solde insuffisant.');
    }
    final remaining = current.minus(slip.net);
    final payment = PayrollPayment(
      slipId: slipId,
      cashboxId: cashboxId,
      paymentDate: date,
      amount: slip.net,
    );
    _balances[cashboxId] = remaining;
    _payments[slipId] = payment;
    return payment;
  }
}
