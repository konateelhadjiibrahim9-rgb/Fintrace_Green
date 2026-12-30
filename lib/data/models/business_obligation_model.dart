enum BusinessObligationKind {
  payable('payable', 'Dettes fournisseurs'),
  receivable('receivable', 'Créances clients');

  const BusinessObligationKind(this.apiValue, this.label);
  final String apiValue;
  final String label;
}

class BusinessObligation {
  const BusinessObligation({
    required this.id,
    required this.kind,
    required this.counterpartyName,
    required this.reference,
    required this.initialAmount,
    required this.openAmount,
    required this.dueDate,
    required this.currency,
    required this.createdAt,
  });

  final String id;
  final BusinessObligationKind kind;
  final String counterpartyName;
  final String? reference;
  final int initialAmount;
  final int openAmount;
  final DateTime? dueDate;
  final String currency;
  final DateTime? createdAt;

  factory BusinessObligation.fromJson(
    Map<String, dynamic> json,
    BusinessObligationKind kind,
  ) => BusinessObligation(
    id: _requiredString(json, 'id'),
    kind: kind,
    counterpartyName: _requiredString(json, 'counterpartyName'),
    reference: json['reference'] as String?,
    initialAmount: _requiredInt(json, 'initialAmount'),
    openAmount: _requiredInt(json, 'openAmount'),
    dueDate: _optionalDate(json['dueDate']),
    currency: _xofCurrency(json['currency'], 'document'),
    createdAt: _optionalDate(json['createdAt']),
  );
}

class BusinessObligationAging {
  const BusinessObligationAging({
    required this.current,
    required this.days1to30,
    required this.days31to60,
    required this.over60,
    required this.undated,
    required this.total,
  });
  final int current;
  final int days1to30;
  final int days31to60;
  final int over60;
  final int undated;
  final int total;

  factory BusinessObligationAging.fromJson(Map<String, dynamic> json) =>
      BusinessObligationAging(
        current: _requiredInt(json, 'current'),
        days1to30: _requiredInt(json, 'days1to30'),
        days31to60: _requiredInt(json, 'days31to60'),
        over60: _requiredInt(json, 'over60'),
        undated: _requiredInt(json, 'undated'),
        total: _requiredInt(json, 'total'),
      );
}

class BusinessObligationPage {
  const BusinessObligationPage({
    required this.documents,
    required this.page,
    required this.limit,
    required this.hasMore,
    required this.agingScope,
    required this.aging,
    required this.currency,
    required this.asOf,
  });

  final List<BusinessObligation> documents;
  final int page;
  final int limit;
  final bool hasMore;
  final String agingScope;
  final BusinessObligationAging aging;
  final String currency;
  final DateTime asOf;

  factory BusinessObligationPage.fromJson(
    Map<String, dynamic> json,
    BusinessObligationKind kind,
  ) {
    final pagination = Map<String, dynamic>.from(json['pagination'] as Map);
    final scope = pagination['agingScope'];
    if (scope != 'page') {
      throw FormatException('Portée d’ancienneté inattendue: $scope');
    }
    return BusinessObligationPage(
      documents: (json['documents'] as List)
          .map(
            (value) => BusinessObligation.fromJson(
              Map<String, dynamic>.from(value as Map),
              kind,
            ),
          )
          .toList(growable: false),
      page: _positiveInt(pagination, 'page'),
      limit: _positiveInt(pagination, 'limit', maximum: 100),
      hasMore: pagination['hasMore'] as bool,
      agingScope: scope as String,
      aging: BusinessObligationAging.fromJson(
        Map<String, dynamic>.from(json['aging'] as Map),
      ),
      currency: _xofCurrency(json['currency'], 'page'),
      asOf: DateTime.parse(json['asOf'] as String),
    );
  }
}

String _requiredString(Map<String, dynamic> json, String key) {
  final value = json[key];
  if (value is! String || value.trim().isEmpty) {
    throw FormatException('Champ texte invalide: $key');
  }
  return value;
}

int _requiredInt(Map<String, dynamic> json, String key) {
  final value = json[key];
  if (value is! int || value < 0) {
    throw FormatException('Montant ou entier invalide: $key');
  }
  return value;
}

int _positiveInt(Map<String, dynamic> json, String key, {int? maximum}) {
  final value = json[key];
  if (value is! int || value < 1 || (maximum != null && value > maximum)) {
    throw FormatException('Entier positif invalide: $key');
  }
  return value;
}

String _xofCurrency(dynamic value, String field) {
  if (value != 'XOF') {
    throw FormatException('Devise XOF attendue pour $field.');
  }
  return 'XOF';
}

DateTime? _optionalDate(dynamic value) {
  if (value == null) return null;
  if (value is! String) throw const FormatException('Date invalide.');
  final match = RegExp(
    r'^(\d{4})-(\d{2})-(\d{2})(?:T(?:[01]\d|2[0-3]):[0-5]\d:[0-5]\d(?:\.\d{1,6})?(?:Z|[+-](?:[01]\d|2[0-3]):[0-5]\d)?)?$',
  ).firstMatch(value);
  final parsed = DateTime.tryParse(value);
  if (match == null || parsed == null) {
    throw const FormatException('Date invalide.');
  }
  final year = int.parse(match.group(1)!);
  final month = int.parse(match.group(2)!);
  final day = int.parse(match.group(3)!);
  final calendar = DateTime.utc(year, month, day);
  if (calendar.year != year || calendar.month != month || calendar.day != day) {
    throw const FormatException('Date invalide.');
  }
  return parsed;
}
