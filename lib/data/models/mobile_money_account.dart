import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fin_trace/data/models/mobile_money_provider.dart';

DateTime? _parseMobileMoneyDate(dynamic value) {
  if (value == null) return null;
  if (value is Timestamp) return value.toDate();
  if (value is DateTime) return value;
  if (value is String) return DateTime.tryParse(value);
  return null;
}

class MobileMoneyAccount {
  final String id;
  final String userId;
  final MobileMoneyProvider provider;
  final String phoneNumber;
  final String accountName;
  final bool isActive;
  final DateTime? lastSyncDate;
  final String? lastSyncError;
  final DateTime createdAt;
  final DateTime updatedAt;

  // Champs ajoutés pour uniformisation avec AccountModel
  final double currentBalance;
  final String currency;
  final bool isDefault;
  final String color;
  final String icon;

  // Champs API
  final bool apiEnabled;
  final String? apiKey;
  final String? apiSyncStatus;

  // Champs de sécurité
  final Map<String, dynamic>? permissions;
  final bool securityVerified;
  final String? securityVerificationMethod;

  MobileMoneyAccount({
    required this.id,
    required this.userId,
    required this.provider,
    required this.phoneNumber,
    required this.accountName,
    this.isActive = true,
    this.lastSyncDate,
    this.lastSyncError,
    required this.createdAt,
    required this.updatedAt,
    this.currentBalance = 0.0,
    this.currency = 'XOF',
    this.isDefault = false,
    this.color = '#FF6B35',
    this.icon = '📱',
    this.apiEnabled = false,
    this.apiKey,
    this.apiSyncStatus,
    this.permissions,
    this.securityVerified = false,
    this.securityVerificationMethod,
  });

  factory MobileMoneyAccount.fromJson(Map<String, dynamic> json) {
    return MobileMoneyAccount(
      id: json['id'] as String,
      userId: json['userId'] as String,
      provider:
          MobileMoneyProvider.fromCode(json['provider'] as String) ??
          MobileMoneyProvider.orangeMoney,
      phoneNumber: json['phoneNumber'] as String,
      accountName: json['accountName'] as String,
      isActive: json['isActive'] as bool? ?? true,
      lastSyncDate: _parseMobileMoneyDate(json['lastSyncDate']),
      lastSyncError: json['lastSyncError'] as String?,
      createdAt: _parseMobileMoneyDate(json['createdAt']) ?? DateTime.now(),
      updatedAt: _parseMobileMoneyDate(json['updatedAt']) ?? DateTime.now(),
      // Champs ajoutés pour uniformisation
      currentBalance: (json['currentBalance'] ?? 0.0).toDouble(),
      currency: json['currency'] as String? ?? 'XOF',
      isDefault: json['isDefault'] as bool? ?? false,
      color: json['color'] as String? ?? '#FF6B35',
      icon: json['icon'] as String? ?? '📱',
      // Champs API
      apiEnabled: json['api']?['enabled'] as bool? ?? false,
      apiKey: json['api']?['apiKey'] as String?,
      apiSyncStatus: json['api']?['syncStatus'] as String?,
      // Champs de sécurité
      permissions: json['permissions'] as Map<String, dynamic>?,
      securityVerified: json['security']?['verified'] as bool? ?? false,
      securityVerificationMethod:
          json['security']?['verificationMethod'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'userId': userId,
      'provider': provider.code,
      'phoneNumber': phoneNumber,
      'accountName': accountName,
      'isActive': isActive,
      'lastSyncDate': lastSyncDate != null
          ? Timestamp.fromDate(lastSyncDate!)
          : null,
      'lastSyncError': lastSyncError,
      'createdAt': Timestamp.fromDate(createdAt),
      'updatedAt': Timestamp.fromDate(updatedAt),
      // Champs ajoutés pour uniformisation
      'currentBalance': currentBalance,
      'currency': currency,
      'isDefault': isDefault,
      'color': color,
      'icon': icon,
      // Champs API
      'api': {
        'enabled': apiEnabled,
        'apiKey': apiKey,
        'syncStatus': apiSyncStatus,
      },
      // Champs de sécurité
      'permissions': permissions,
      'security': {
        'verified': securityVerified,
        'verificationMethod': securityVerificationMethod,
      },
    };
  }

  MobileMoneyAccount copyWith({
    String? id,
    String? userId,
    MobileMoneyProvider? provider,
    String? phoneNumber,
    String? accountName,
    bool? isActive,
    DateTime? lastSyncDate,
    String? lastSyncError,
    DateTime? createdAt,
    DateTime? updatedAt,
    double? currentBalance,
    String? currency,
    bool? isDefault,
    String? color,
    String? icon,
    bool? apiEnabled,
    String? apiKey,
    String? apiSyncStatus,
    Map<String, dynamic>? permissions,
    bool? securityVerified,
    String? securityVerificationMethod,
  }) {
    return MobileMoneyAccount(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      provider: provider ?? this.provider,
      phoneNumber: phoneNumber ?? this.phoneNumber,
      accountName: accountName ?? this.accountName,
      isActive: isActive ?? this.isActive,
      lastSyncDate: lastSyncDate ?? this.lastSyncDate,
      lastSyncError: lastSyncError ?? this.lastSyncError,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      currentBalance: currentBalance ?? this.currentBalance,
      currency: currency ?? this.currency,
      isDefault: isDefault ?? this.isDefault,
      color: color ?? this.color,
      icon: icon ?? this.icon,
      apiEnabled: apiEnabled ?? this.apiEnabled,
      apiKey: apiKey ?? this.apiKey,
      apiSyncStatus: apiSyncStatus ?? this.apiSyncStatus,
      permissions: permissions ?? this.permissions,
      securityVerified: securityVerified ?? this.securityVerified,
      securityVerificationMethod:
          securityVerificationMethod ?? this.securityVerificationMethod,
    );
  }
}
