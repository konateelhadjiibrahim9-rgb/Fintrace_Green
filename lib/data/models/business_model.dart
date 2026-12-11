class BusinessModel {
  final String id;
  final String name;
  final String? legalName;
  final String businessType;
  final String currency;
  final String status;
  final String role;
  final String ownerUid;

  const BusinessModel({
    required this.id,
    required this.name,
    this.legalName,
    required this.businessType,
    required this.currency,
    required this.status,
    required this.role,
    required this.ownerUid,
  });

  factory BusinessModel.fromJson(Map<String, dynamic> json) => BusinessModel(
    id: json['id'] as String,
    name: json['name'] as String,
    legalName: json['legalName'] as String?,
    businessType: json['businessType'] as String? ?? 'merchant',
    currency: json['currency'] as String? ?? 'XOF',
    status: json['status'] as String? ?? 'active',
    role: json['role'] as String? ?? 'viewer',
    ownerUid: json['ownerUid'] as String? ?? '',
  );
}

class BusinessMemberModel {
  final String uid;
  final String? email;
  final String? displayName;
  final String role;
  final String status;

  const BusinessMemberModel({
    required this.uid,
    this.email,
    this.displayName,
    required this.role,
    required this.status,
  });

  factory BusinessMemberModel.fromJson(Map<String, dynamic> json) =>
      BusinessMemberModel(
        uid: json['uid'] as String,
        email: json['email'] as String?,
        displayName: json['displayName'] as String?,
        role: json['role'] as String? ?? 'viewer',
        status: json['status'] as String? ?? 'active',
      );
}

enum BusinessCashboxType { cash, bank, mobileMoney }

class BusinessCashboxModel {
  final String id;
  final String businessId;
  final String name;
  final BusinessCashboxType type;
  final String? provider;
  final int openingBalance;
  final int currentBalance;
  final int totalIncome;
  final int totalExpense;
  final int transfersIn;
  final int transfersOut;
  final String status;

  const BusinessCashboxModel({
    required this.id,
    required this.businessId,
    required this.name,
    required this.type,
    required this.provider,
    required this.openingBalance,
    required this.currentBalance,
    required this.totalIncome,
    required this.totalExpense,
    required this.transfersIn,
    required this.transfersOut,
    required this.status,
  });

  factory BusinessCashboxModel.fromJson(Map<String, dynamic> json) =>
      BusinessCashboxModel(
        id: json['id'] as String,
        businessId: json['businessId'] as String,
        name: json['name'] as String,
        type: switch (json['type']) {
          'bank' => BusinessCashboxType.bank,
          'mobile_money' => BusinessCashboxType.mobileMoney,
          _ => BusinessCashboxType.cash,
        },
        provider: json['provider'] as String?,
        openingBalance: _intValue(json['openingBalance']),
        currentBalance: _intValue(json['currentBalance']),
        totalIncome: _intValue(json['totalIncome']),
        totalExpense: _intValue(json['totalExpense']),
        transfersIn: _intValue(json['transfersIn']),
        transfersOut: _intValue(json['transfersOut']),
        status: json['status'] as String? ?? 'active',
      );
}

class BusinessJournalEntryModel {
  final String id;
  final String businessId;
  final String entryType;
  final String cashboxId;
  final String? targetCashboxId;
  final int amount;
  final String category;
  final String description;
  final DateTime date;
  final String createdBy;

  const BusinessJournalEntryModel({
    required this.id,
    required this.businessId,
    required this.entryType,
    required this.cashboxId,
    required this.targetCashboxId,
    required this.amount,
    required this.category,
    required this.description,
    required this.date,
    required this.createdBy,
  });

  factory BusinessJournalEntryModel.fromJson(Map<String, dynamic> json) =>
      BusinessJournalEntryModel(
        id: json['id'] as String,
        businessId: json['businessId'] as String,
        entryType: json['entryType'] as String,
        cashboxId: json['cashboxId'] as String,
        targetCashboxId: json['targetCashboxId'] as String?,
        amount: _intValue(json['amount']),
        category: json['category'] as String? ?? '',
        description: json['description'] as String? ?? '',
        date: DateTime.parse(json['date'] as String),
        createdBy: json['createdBy'] as String? ?? '',
      );
}

class BusinessJournalTotals {
  final int grossIncome;
  final int grossExpense;
  final int transfersIn;
  final int transfersOut;
  final int transferCount;
  final int entryCount;

  const BusinessJournalTotals({
    required this.grossIncome,
    required this.grossExpense,
    required this.transfersIn,
    required this.transfersOut,
    required this.transferCount,
    required this.entryCount,
  });

  factory BusinessJournalTotals.fromJson(Map<String, dynamic> json) =>
      BusinessJournalTotals(
        grossIncome: _intValue(json['grossIncome']),
        grossExpense: _intValue(json['grossExpense']),
        transfersIn: _intValue(json['transfersIn']),
        transfersOut: _intValue(json['transfersOut']),
        transferCount: _intValue(json['transferCount']),
        entryCount: _intValue(json['entryCount']),
      );
}

class BusinessJournalPage {
  final List<BusinessJournalEntryModel> entries;
  final BusinessJournalTotals totals;
  final int page;
  final int totalPages;

  const BusinessJournalPage({
    required this.entries,
    required this.totals,
    required this.page,
    required this.totalPages,
  });

  factory BusinessJournalPage.fromJson(Map<String, dynamic> json) {
    final pagination = Map<String, dynamic>.from(json['pagination'] as Map);
    return BusinessJournalPage(
      entries: (json['entries'] as List<dynamic>)
          .map(
            (entry) => BusinessJournalEntryModel.fromJson(
              Map<String, dynamic>.from(entry as Map),
            ),
          )
          .toList(),
      totals: BusinessJournalTotals.fromJson(
        Map<String, dynamic>.from(json['totals'] as Map),
      ),
      page: _intValue(pagination['page']),
      totalPages: _intValue(pagination['totalPages']),
    );
  }
}

class BusinessCashboxSummary {
  final BusinessCashboxModel cashbox;
  final BusinessJournalTotals period;
  final int expectedCurrentBalance;
  final int recordedCurrentBalance;
  final int difference;
  final bool balanced;

  const BusinessCashboxSummary({
    required this.cashbox,
    required this.period,
    required this.expectedCurrentBalance,
    required this.recordedCurrentBalance,
    required this.difference,
    required this.balanced,
  });

  factory BusinessCashboxSummary.fromJson(Map<String, dynamic> json) {
    final reconciliation = Map<String, dynamic>.from(
      json['reconciliation'] as Map,
    );
    return BusinessCashboxSummary(
      cashbox: BusinessCashboxModel.fromJson(
        Map<String, dynamic>.from(json['cashbox'] as Map),
      ),
      period: BusinessJournalTotals.fromJson(
        Map<String, dynamic>.from(json['period'] as Map),
      ),
      expectedCurrentBalance: _intValue(
        reconciliation['expectedCurrentBalance'],
      ),
      recordedCurrentBalance: _intValue(
        reconciliation['recordedCurrentBalance'],
      ),
      difference: _intValue(reconciliation['difference']),
      balanced: reconciliation['balanced'] == true,
    );
  }
}

int _intValue(dynamic value) {
  if (value is int) return value;
  if (value is num) return value.toInt();
  return int.tryParse(value?.toString() ?? '') ?? 0;
}
