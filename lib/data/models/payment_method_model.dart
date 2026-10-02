import 'package:cloud_firestore/cloud_firestore.dart';

enum PaymentMethodType { mobileMoney, bankCard, bankTransfer, cash }

enum MobileMoneyProvider { orangeMoney, moovMoney, mtnMoney, wave, freeMoney }

class PaymentMethodModel {
  final String id;
  final String userId;
  final PaymentMethodType type;
  final String name;
  final bool isDefault;
  final bool isActive;
  final DateTime createdAt;
  final DateTime updatedAt;

  // Mobile Money specific
  final MobileMoneyProvider? mobileMoneyProvider;
  final String? phoneNumber;

  // Bank Card specific
  final String? cardLastFourDigits;
  final String? cardBrand;
  final String? cardHolderName;
  final DateTime? cardExpiryDate;

  // Bank Transfer specific
  final String? bankName;
  final String? accountNumber;
  final String? accountHolderName;

  PaymentMethodModel({
    required this.id,
    required this.userId,
    required this.type,
    required this.name,
    required this.isDefault,
    required this.isActive,
    required this.createdAt,
    required this.updatedAt,
    this.mobileMoneyProvider,
    this.phoneNumber,
    this.cardLastFourDigits,
    this.cardBrand,
    this.cardHolderName,
    this.cardExpiryDate,
    this.bankName,
    this.accountNumber,
    this.accountHolderName,
  });

  String get displayName {
    switch (type) {
      case PaymentMethodType.mobileMoney:
        return '$name - ${phoneNumber ?? ''}';
      case PaymentMethodType.bankCard:
        return '$cardBrand **** ${cardLastFourDigits ?? ''}';
      case PaymentMethodType.bankTransfer:
        return '$bankName - ${accountNumber ?? ''}';
      case PaymentMethodType.cash:
        return 'Espèces';
    }
  }

  factory PaymentMethodModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return PaymentMethodModel(
      id: doc.id,
      userId: data['userId'] ?? '',
      type: PaymentMethodType.values.firstWhere(
        (e) => e.name == data['type'],
        orElse: () => PaymentMethodType.mobileMoney,
      ),
      name: data['name'] ?? '',
      isDefault: data['isDefault'] ?? false,
      isActive: data['isActive'] ?? true,
      createdAt: (data['createdAt'] as Timestamp).toDate(),
      updatedAt: (data['updatedAt'] as Timestamp).toDate(),
      mobileMoneyProvider: data['mobileMoneyProvider'] != null
          ? MobileMoneyProvider.values.firstWhere(
              (e) => e.name == data['mobileMoneyProvider'],
              orElse: () => MobileMoneyProvider.orangeMoney,
            )
          : null,
      phoneNumber: data['phoneNumber'],
      cardLastFourDigits: data['cardLastFourDigits'],
      cardBrand: data['cardBrand'],
      cardHolderName: data['cardHolderName'],
      cardExpiryDate: data['cardExpiryDate'] != null
          ? (data['cardExpiryDate'] as Timestamp).toDate()
          : null,
      bankName: data['bankName'],
      accountNumber: data['accountNumber'],
      accountHolderName: data['accountHolderName'],
    );
  }

  factory PaymentMethodModel.fromJson(
    Map<String, dynamic> data, {
    String? fallbackId,
  }) {
    DateTime parseDate(dynamic value) {
      if (value is Timestamp) return value.toDate();
      if (value is DateTime) return value;
      return DateTime.tryParse(value?.toString() ?? '') ??
          DateTime.fromMillisecondsSinceEpoch(0);
    }

    final typeName = data['type']?.toString() ?? '';
    final providerName = data['mobileMoneyProvider']?.toString();
    return PaymentMethodModel(
      id: data['id']?.toString() ?? fallbackId ?? '',
      userId: data['userId']?.toString() ?? '',
      type: PaymentMethodType.values.firstWhere(
        (value) => value.name == typeName,
        orElse: () => PaymentMethodType.mobileMoney,
      ),
      name: data['name']?.toString() ?? '',
      isDefault: data['isDefault'] == true,
      isActive: data['isActive'] != false,
      createdAt: parseDate(data['createdAt']),
      updatedAt: parseDate(data['updatedAt']),
      mobileMoneyProvider: providerName == null
          ? null
          : MobileMoneyProvider.values.firstWhere(
              (value) => value.name == providerName,
              orElse: () => MobileMoneyProvider.orangeMoney,
            ),
      phoneNumber: data['phoneNumber']?.toString(),
      cardLastFourDigits: data['cardLastFourDigits']?.toString(),
      cardBrand: data['cardBrand']?.toString(),
      cardHolderName: data['cardHolderName']?.toString(),
      bankName: data['bankName']?.toString(),
      accountNumber: data['accountNumber']?.toString(),
      accountHolderName: data['accountHolderName']?.toString(),
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'userId': userId,
      'type': type.name,
      'name': name,
      'isDefault': isDefault,
      'isActive': isActive,
      'createdAt': Timestamp.fromDate(createdAt),
      'updatedAt': Timestamp.fromDate(updatedAt),
      'mobileMoneyProvider': mobileMoneyProvider?.name,
      'phoneNumber': phoneNumber,
      'cardLastFourDigits': cardLastFourDigits,
      'cardBrand': cardBrand,
      'cardHolderName': cardHolderName,
      'cardExpiryDate': cardExpiryDate != null
          ? Timestamp.fromDate(cardExpiryDate!)
          : null,
      'bankName': bankName,
      'accountNumber': accountNumber,
      'accountHolderName': accountHolderName,
    };
  }

  PaymentMethodModel copyWith({
    String? id,
    String? userId,
    PaymentMethodType? type,
    String? name,
    bool? isDefault,
    bool? isActive,
    DateTime? createdAt,
    DateTime? updatedAt,
    MobileMoneyProvider? mobileMoneyProvider,
    String? phoneNumber,
    String? cardLastFourDigits,
    String? cardBrand,
    String? cardHolderName,
    DateTime? cardExpiryDate,
    String? bankName,
    String? accountNumber,
    String? accountHolderName,
  }) {
    return PaymentMethodModel(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      type: type ?? this.type,
      name: name ?? this.name,
      isDefault: isDefault ?? this.isDefault,
      isActive: isActive ?? this.isActive,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      mobileMoneyProvider: mobileMoneyProvider ?? this.mobileMoneyProvider,
      phoneNumber: phoneNumber ?? this.phoneNumber,
      cardLastFourDigits: cardLastFourDigits ?? this.cardLastFourDigits,
      cardBrand: cardBrand ?? this.cardBrand,
      cardHolderName: cardHolderName ?? this.cardHolderName,
      cardExpiryDate: cardExpiryDate ?? this.cardExpiryDate,
      bankName: bankName ?? this.bankName,
      accountNumber: accountNumber ?? this.accountNumber,
      accountHolderName: accountHolderName ?? this.accountHolderName,
    );
  }
}

class PaymentTransaction {
  final String id;
  final String userId;
  final String paymentMethodId;
  final double amount;
  final String currency;
  final String description;
  final PaymentStatus status;
  final String? subscriptionId;
  final String? partnerId;
  final String? externalTransactionId;
  final DateTime createdAt;
  final DateTime? completedAt;
  final String? failureReason;

  PaymentTransaction({
    required this.id,
    required this.userId,
    required this.paymentMethodId,
    required this.amount,
    required this.currency,
    required this.description,
    required this.status,
    this.subscriptionId,
    this.partnerId,
    this.externalTransactionId,
    required this.createdAt,
    this.completedAt,
    this.failureReason,
  });

  factory PaymentTransaction.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return PaymentTransaction(
      id: doc.id,
      userId: data['userId'] ?? '',
      paymentMethodId: data['paymentMethodId'] ?? '',
      amount: (data['amount'] ?? 0).toDouble(),
      currency: data['currency'] ?? 'XOF',
      description: data['description'] ?? '',
      status: PaymentStatus.values.firstWhere(
        (e) => e.name == data['status'],
        orElse: () => PaymentStatus.pending,
      ),
      subscriptionId: data['subscriptionId'],
      partnerId: data['partnerId'],
      externalTransactionId: data['externalTransactionId'],
      createdAt: (data['createdAt'] as Timestamp).toDate(),
      completedAt: data['completedAt'] != null
          ? (data['completedAt'] as Timestamp).toDate()
          : null,
      failureReason: data['failureReason'],
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'userId': userId,
      'paymentMethodId': paymentMethodId,
      'amount': amount,
      'currency': currency,
      'description': description,
      'status': status.name,
      'subscriptionId': subscriptionId,
      'partnerId': partnerId,
      'externalTransactionId': externalTransactionId,
      'createdAt': Timestamp.fromDate(createdAt),
      'completedAt': completedAt != null
          ? Timestamp.fromDate(completedAt!)
          : null,
      'failureReason': failureReason,
    };
  }
}

enum PaymentStatus {
  pending,
  processing,
  completed,
  failed,
  cancelled,
  refunded,
}
