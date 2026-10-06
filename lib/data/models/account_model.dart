import 'package:cloud_firestore/cloud_firestore.dart';

class AccountModel {
  final String id;
  final String userId;
  final String name;
  final String type; // CHECKING, SAVINGS, INVESTMENT
  final double initialBalance;
  final double currentBalance;
  final String currency; // XOF, EUR, USD
  final String? bankName;
  final String? accountNumber;
  final String? provider;
  final String? phoneNumber;
  final bool isDefault;
  final String color; // hex color
  final String icon; // emoji or icon name
  final DateTime createdAt;
  final DateTime updatedAt;

  AccountModel({
    required this.id,
    required this.userId,
    required this.name,
    required this.type,
    required this.initialBalance,
    required this.currentBalance,
    required this.currency,
    this.bankName,
    this.accountNumber,
    this.provider,
    this.phoneNumber,
    required this.isDefault,
    required this.color,
    required this.icon,
    required this.createdAt,
    required this.updatedAt,
  });

  static DateTime _parseDateTime(dynamic value) {
    if (value is Timestamp) return value.toDate();
    if (value is DateTime) return value;
    if (value is String) {
      return DateTime.tryParse(value) ?? DateTime.now();
    }
    return DateTime.now();
  }

  factory AccountModel.fromJson(Map<String, dynamic> json) {
    return AccountModel(
      id: json['id'] ?? '',
      userId: json['userId'] ?? '',
      name: json['name'] ?? '',
      type: json['type'] ?? 'CHECKING',
      initialBalance: (json['initialBalance'] ?? 0).toDouble(),
      currentBalance: (json['currentBalance'] ?? 0).toDouble(),
      currency: json['currency'] ?? 'XOF',
      bankName: json['bankName'],
      accountNumber: json['accountNumber'],
      provider: json['provider'],
      phoneNumber: json['phoneNumber'],
      isDefault: json['isDefault'] ?? false,
      color: json['color'] ?? '#1F77F2',
      icon: json['icon'] ?? '💰',
      createdAt: _parseDateTime(json['createdAt']),
      updatedAt: _parseDateTime(json['updatedAt']),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'userId': userId,
      'name': name,
      'type': type,
      'initialBalance': initialBalance,
      'currentBalance': currentBalance,
      'currency': currency,
      'bankName': bankName,
      'accountNumber': accountNumber,
      'provider': provider,
      'phoneNumber': phoneNumber,
      'isDefault': isDefault,
      'color': color,
      'icon': icon,
      'createdAt': createdAt,
      'updatedAt': updatedAt,
    };
  }

  AccountModel copyWith({
    String? id,
    String? userId,
    String? name,
    String? type,
    double? initialBalance,
    double? currentBalance,
    String? currency,
    String? bankName,
    String? accountNumber,
    String? provider,
    String? phoneNumber,
    bool? isDefault,
    String? color,
    String? icon,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return AccountModel(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      name: name ?? this.name,
      type: type ?? this.type,
      initialBalance: initialBalance ?? this.initialBalance,
      currentBalance: currentBalance ?? this.currentBalance,
      currency: currency ?? this.currency,
      bankName: bankName ?? this.bankName,
      accountNumber: accountNumber ?? this.accountNumber,
      provider: provider ?? this.provider,
      phoneNumber: phoneNumber ?? this.phoneNumber,
      isDefault: isDefault ?? this.isDefault,
      color: color ?? this.color,
      icon: icon ?? this.icon,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}
