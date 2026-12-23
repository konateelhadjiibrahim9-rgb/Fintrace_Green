import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fin_trace/data/models/mobile_money_provider.dart';
import 'package:fin_trace/data/models/transaction_model.dart';

enum MobileMoneyTransactionType {
  deposit,
  withdrawal,
  transfer,
  payment,
  refund,
  fee,
}

enum MobileMoneyTransactionStatus { pending, completed, failed, cancelled }

class MobileMoneyTransaction {
  final String id;
  final String userId;
  final String mobileMoneyAccountId;
  final MobileMoneyProvider provider;
  final String externalId;
  final MobileMoneyTransactionType type;
  final MobileMoneyTransactionStatus status;
  final double amount;
  final String currency;
  final String description;
  final String? counterparty;
  final DateTime transactionDate;
  final bool imported;
  final String? importedTransactionId;
  final Map<String, dynamic>? rawData;
  final DateTime createdAt;

  TransactionAccountType get accountType => TransactionAccountType.mobileMoney;

  MobileMoneyTransaction({
    required this.id,
    required this.userId,
    required this.mobileMoneyAccountId,
    required this.provider,
    required this.externalId,
    required this.type,
    required this.status,
    required this.amount,
    required this.currency,
    required this.description,
    this.counterparty,
    required this.transactionDate,
    this.imported = false,
    this.importedTransactionId,
    this.rawData,
    required this.createdAt,
  });

  factory MobileMoneyTransaction.fromJson(Map<String, dynamic> json) {
    DateTime parseDate(dynamic value) {
      if (value is Timestamp) return value.toDate();
      return DateTime.parse(value as String);
    }

    return MobileMoneyTransaction(
      id: json['id'] as String,
      userId: json['userId'] as String,
      mobileMoneyAccountId: json['mobileMoneyAccountId'] as String,
      provider:
          MobileMoneyProvider.fromCode(json['provider'] as String) ??
          MobileMoneyProvider.orangeMoney,
      externalId: json['externalId'] as String,
      type: MobileMoneyTransactionType.values.byName(json['type'] as String),
      status: MobileMoneyTransactionStatus.values.byName(
        json['status'] as String,
      ),
      amount: (json['amount'] as num).toDouble(),
      currency: json['currency'] as String,
      description: json['description'] as String,
      counterparty: json['counterparty'] as String?,
      transactionDate: parseDate(json['transactionDate']),
      imported: json['imported'] as bool? ?? false,
      importedTransactionId: json['importedTransactionId'] as String?,
      rawData: json['rawData'] as Map<String, dynamic>?,
      createdAt: parseDate(json['createdAt']),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'userId': userId,
      'mobileMoneyAccountId': mobileMoneyAccountId,
      'provider': provider.code,
      'externalId': externalId,
      'type': type.name,
      'status': status.name,
      'amount': amount,
      'currency': currency,
      'description': description,
      'counterparty': counterparty,
      'transactionDate': Timestamp.fromDate(transactionDate),
      'imported': imported,
      'importedTransactionId': importedTransactionId,
      'rawData': rawData,
      'createdAt': Timestamp.fromDate(createdAt),
    };
  }

  MobileMoneyTransaction copyWith({
    String? id,
    String? userId,
    String? mobileMoneyAccountId,
    MobileMoneyProvider? provider,
    String? externalId,
    MobileMoneyTransactionType? type,
    MobileMoneyTransactionStatus? status,
    double? amount,
    String? currency,
    String? description,
    String? counterparty,
    DateTime? transactionDate,
    bool? imported,
    String? importedTransactionId,
    Map<String, dynamic>? rawData,
    DateTime? createdAt,
  }) {
    return MobileMoneyTransaction(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      mobileMoneyAccountId: mobileMoneyAccountId ?? this.mobileMoneyAccountId,
      provider: provider ?? this.provider,
      externalId: externalId ?? this.externalId,
      type: type ?? this.type,
      status: status ?? this.status,
      amount: amount ?? this.amount,
      currency: currency ?? this.currency,
      description: description ?? this.description,
      counterparty: counterparty ?? this.counterparty,
      transactionDate: transactionDate ?? this.transactionDate,
      imported: imported ?? this.imported,
      importedTransactionId:
          importedTransactionId ?? this.importedTransactionId,
      rawData: rawData ?? this.rawData,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}
