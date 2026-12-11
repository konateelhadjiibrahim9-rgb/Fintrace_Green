import 'dart:convert';

enum BusinessJournalOutboxStatus { pending, syncing, synced, failed, conflict }

class BusinessJournalOutboxItem {
  final String id;
  final String ownerUid;
  final String businessId;
  final String idempotencyKey;
  final String entryType;
  final String cashboxId;
  final String? targetCashboxId;
  final int amount;
  final String? category;
  final String? description;
  final DateTime date;
  final DateTime createdAt;
  final BusinessJournalOutboxStatus status;
  final int attempts;
  final String? lastError;
  final String? resolutionItemId;

  const BusinessJournalOutboxItem({
    required this.id,
    required this.ownerUid,
    required this.businessId,
    required this.idempotencyKey,
    required this.entryType,
    required this.cashboxId,
    this.targetCashboxId,
    required this.amount,
    this.category,
    this.description,
    required this.date,
    required this.createdAt,
    this.status = BusinessJournalOutboxStatus.pending,
    this.attempts = 0,
    this.lastError,
    this.resolutionItemId,
  });

  Map<String, dynamic> get payload => {
    'entryType': entryType,
    'cashboxId': cashboxId,
    if (targetCashboxId != null) 'targetCashboxId': targetCashboxId,
    'amount': amount,
    if (category != null) 'category': category,
    if (description != null && description!.isNotEmpty)
      'description': description,
    'date': date.toUtc().toIso8601String(),
  };

  BusinessJournalOutboxItem copyWith({
    String? ownerUid,
    BusinessJournalOutboxStatus? status,
    int? attempts,
    String? lastError,
    String? resolutionItemId,
    bool clearLastError = false,
  }) => BusinessJournalOutboxItem(
    id: id,
    businessId: businessId,
    idempotencyKey: idempotencyKey,
    entryType: entryType,
    cashboxId: cashboxId,
    targetCashboxId: targetCashboxId,
    amount: amount,
    category: category,
    description: description,
    date: date,
    createdAt: createdAt,
    status: status ?? this.status,
    attempts: attempts ?? this.attempts,
    lastError: clearLastError ? null : lastError ?? this.lastError,
    resolutionItemId: resolutionItemId ?? this.resolutionItemId,
    ownerUid: ownerUid ?? this.ownerUid,
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'ownerUid': ownerUid,
    'businessId': businessId,
    'idempotencyKey': idempotencyKey,
    ...payload,
    'createdAt': createdAt.toUtc().toIso8601String(),
    'status': status.name,
    'attempts': attempts,
    if (lastError != null) 'lastError': lastError,
    if (resolutionItemId != null) 'resolutionItemId': resolutionItemId,
  };

  String encode() => jsonEncode(toJson());

  factory BusinessJournalOutboxItem.fromJson(Map<String, dynamic> json) {
    final statusName = json['status'] as String? ?? 'pending';
    final status = BusinessJournalOutboxStatus.values.firstWhere(
      (value) => value.name == statusName,
      orElse: () => BusinessJournalOutboxStatus.pending,
    );
    return BusinessJournalOutboxItem(
      id: json['id'] as String,
      ownerUid: json['ownerUid'] as String? ?? '',
      businessId: json['businessId'] as String,
      idempotencyKey: json['idempotencyKey'] as String,
      entryType: json['entryType'] as String,
      cashboxId: json['cashboxId'] as String,
      targetCashboxId: json['targetCashboxId'] as String?,
      amount: (json['amount'] as num).toInt(),
      category: json['category'] as String?,
      description: json['description'] as String?,
      date: DateTime.parse(json['date'] as String),
      createdAt: DateTime.parse(json['createdAt'] as String),
      status: status,
      attempts: (json['attempts'] as num?)?.toInt() ?? 0,
      lastError: json['lastError'] as String?,
      resolutionItemId: json['resolutionItemId'] as String?,
    );
  }
}
