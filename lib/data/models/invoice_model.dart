import 'package:cloud_firestore/cloud_firestore.dart';

class InvoiceModel {
  final String id;
  final String userId;
  final String accountId;
  final String title;
  final String? description;
  final double amount;
  final String category;
  final DateTime dueDate;
  final String status; // PENDING, PAID, OVERDUE, CANCELLED
  final DateTime createdAt;
  final DateTime? paidAt;
  final String? paymentNote;

  InvoiceModel({
    required this.id,
    required this.userId,
    required this.accountId,
    required this.title,
    this.description,
    required this.amount,
    required this.category,
    required this.dueDate,
    required this.status,
    required this.createdAt,
    this.paidAt,
    this.paymentNote,
  });

  bool get isOverdue => status != 'PAID' && DateTime.now().isAfter(dueDate);

  int get daysUntilDue {
    return dueDate.difference(DateTime.now()).inDays;
  }

  factory InvoiceModel.fromJson(Map<String, dynamic> json) {
    return InvoiceModel(
      id: json['id'] ?? '',
      userId: json['userId'] ?? '',
      accountId: json['accountId'] ?? '',
      title: json['title'] ?? '',
      description: json['description'],
      amount: (json['amount'] ?? 0).toDouble(),
      category: json['category'] ?? '',
      dueDate: json['dueDate'] is Timestamp
          ? (json['dueDate'] as Timestamp).toDate()
          : DateTime.parse(json['dueDate'] ?? DateTime.now().toIso8601String()),
      status: json['status'] ?? 'PENDING',
      createdAt: json['createdAt'] is Timestamp
          ? (json['createdAt'] as Timestamp).toDate()
          : DateTime.parse(
              json['createdAt'] ?? DateTime.now().toIso8601String(),
            ),
      paidAt: json['paidAt'] != null
          ? (json['paidAt'] is Timestamp
                ? (json['paidAt'] as Timestamp).toDate()
                : DateTime.parse(json['paidAt']))
          : null,
      paymentNote: json['paymentNote'],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'userId': userId,
      'accountId': accountId,
      'title': title,
      'description': description,
      'amount': amount,
      'category': category,
      'dueDate': dueDate,
      'status': status,
      'createdAt': createdAt,
      'paidAt': paidAt,
      'paymentNote': paymentNote,
    };
  }

  InvoiceModel copyWith({
    String? id,
    String? userId,
    String? accountId,
    String? title,
    String? description,
    double? amount,
    String? category,
    DateTime? dueDate,
    String? status,
    DateTime? createdAt,
    DateTime? paidAt,
    String? paymentNote,
  }) {
    return InvoiceModel(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      accountId: accountId ?? this.accountId,
      title: title ?? this.title,
      description: description ?? this.description,
      amount: amount ?? this.amount,
      category: category ?? this.category,
      dueDate: dueDate ?? this.dueDate,
      status: status ?? this.status,
      createdAt: createdAt ?? this.createdAt,
      paidAt: paidAt ?? this.paidAt,
      paymentNote: paymentNote ?? this.paymentNote,
    );
  }
}
