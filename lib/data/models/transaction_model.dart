import 'package:cloud_firestore/cloud_firestore.dart';

enum TransactionType { income, expense, transfer }

/// Compte financier auquel une transaction est rattachée.
///
/// Les valeurs sont celles du contrat backend. Le type est porté par le
/// modèle afin qu'un identifiant ne soit jamais utilisé pour deviner la
/// collection Firestore cible.
enum TransactionAccountType {
  bank('bank'),
  mobileMoney('mobileMoney');

  const TransactionAccountType(this.wireValue);

  final String wireValue;

  static TransactionAccountType fromWireValue(Object? value) {
    final normalized = value?.toString().trim().toLowerCase();
    return switch (normalized) {
      null || '' || 'bank' => TransactionAccountType.bank,
      'mobilemoney' ||
      'mobile_money' ||
      'mobile-money' => TransactionAccountType.mobileMoney,
      _ => throw FormatException('Type de compte transaction invalide: $value'),
    };
  }
}

class TransactionModel {
  final String id;
  final String uid; // Pour compatibilité backend
  final String userId;
  final String? accountId;
  final String? toAccountId;
  final TransactionAccountType accountType;
  final String title;
  final String description;
  final double amount;
  final TransactionType type;
  final String category;
  final String? source;
  final String currency;
  final Timestamp date;
  final Timestamp createdAt;
  final Timestamp? updatedAt;

  // Champs ESG
  final double? esgCarbonFootprint;
  final double? esgScore;
  final String? esgImpact;
  final String? esgCategory;
  final Map<String, dynamic>? esgFactors;

  // Champs de synchronisation
  final String? syncStatus;
  final Timestamp? syncLastSyncAt;

  TransactionModel({
    required this.id,
    required this.userId,
    String? uid,
    this.accountId,
    this.toAccountId,
    this.accountType = TransactionAccountType.bank,
    required this.title,
    required this.description,
    required this.amount,
    required this.type,
    required this.category,
    this.source,
    this.currency = 'XOF',
    required this.date,
    required this.createdAt,
    this.updatedAt,
    this.esgCarbonFootprint,
    this.esgScore,
    this.esgImpact,
    this.esgCategory,
    this.esgFactors,
    this.syncStatus,
    this.syncLastSyncAt,
  }) : uid = uid ?? id; // uid par défaut à id si non fourni

  factory TransactionModel.fromJson(Map<String, dynamic> json) {
    return TransactionModel(
      id: json['id'] as String,
      uid: json['uid'] as String? ?? json['id'] as String,
      userId: json['userId'] as String,
      accountId: json['accountId'] as String?,
      toAccountId: json['toAccountId'] as String?,
      accountType: TransactionAccountType.fromWireValue(json['accountType']),
      title: json['title'] as String,
      description: json['description'] as String,
      amount: (json['amount'] as num).toDouble(),
      type: TransactionType.values.byName(json['type'] as String),
      category: json['category'] as String,
      source: json['source'] as String?,
      currency: json['currency'] as String? ?? 'XOF',
      date: json['date'] is Timestamp
          ? json['date'] as Timestamp
          : Timestamp.fromDate(DateTime.parse(json['date'] as String)),
      createdAt: json['createdAt'] is Timestamp
          ? json['createdAt'] as Timestamp
          : Timestamp.fromDate(DateTime.parse(json['createdAt'] as String)),
      updatedAt: json['updatedAt'] != null
          ? (json['updatedAt'] is Timestamp
                ? json['updatedAt'] as Timestamp
                : Timestamp.fromDate(
                    DateTime.parse(json['updatedAt'] as String),
                  ))
          : null,
      esgCarbonFootprint: json['esg']?['carbonFootprint']?.toDouble(),
      esgScore: json['esg']?['esgScore']?.toDouble(),
      esgImpact: json['esg']?['impact'] as String?,
      esgCategory: json['esg']?['category'] as String?,
      esgFactors: json['esg']?['factors'] as Map<String, dynamic>?,
      syncStatus: json['sync']?['status'] as String?,
      syncLastSyncAt: json['sync']?['lastSyncAt'] is Timestamp
          ? json['sync']['lastSyncAt'] as Timestamp
          : null,
    );
  }

  factory TransactionModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return TransactionModel(
      id: doc.id,
      uid: doc.id,
      userId: data['userId'] ?? '',
      accountId: data['accountId'],
      toAccountId: data['toAccountId'],
      accountType: TransactionAccountType.fromWireValue(data['accountType']),
      title: data['title'] ?? '',
      description: data['description'] ?? '',
      amount: (data['amount'] ?? 0).toDouble(),
      type: TransactionType.values.byName(data['type'] ?? 'expense'),
      category: data['category'] ?? 'Autre',
      source: data['source'],
      currency: data['currency'] ?? 'XOF',
      date: data['date'] is Timestamp ? data['date'] : Timestamp.now(),
      createdAt: data['createdAt'] is Timestamp
          ? data['createdAt']
          : Timestamp.now(),
      updatedAt: data['updatedAt'],
      esgCarbonFootprint: data['esg']?['carbonFootprint']?.toDouble(),
      esgScore: data['esg']?['esgScore']?.toDouble(),
      esgImpact: data['esg']?['impact'] as String?,
      esgCategory: data['esg']?['category'] as String?,
      esgFactors: data['esg']?['factors'] as Map<String, dynamic>?,
      syncStatus: data['sync']?['status'] as String?,
      syncLastSyncAt: data['sync']?['lastSyncAt'] is Timestamp
          ? data['sync']['lastSyncAt']
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'uid': uid,
      'userId': userId,
      'accountId': accountId,
      'toAccountId': toAccountId,
      'accountType': accountType.wireValue,
      'title': title,
      'description': description,
      'amount': amount,
      'type': type.name,
      'category': category,
      'source': source,
      'currency': currency,
      'date': date,
      'createdAt': createdAt,
      'updatedAt': updatedAt,
      'esg': {
        'carbonFootprint': esgCarbonFootprint,
        'esgScore': esgScore,
        'impact': esgImpact,
        'category': esgCategory,
        'factors': esgFactors,
      },
      'sync': {'status': syncStatus, 'lastSyncAt': syncLastSyncAt},
    };
  }

  Map<String, dynamic> toSyncJson() {
    return {
      'id': id,
      'uid': uid,
      'userId': userId,
      'accountId': accountId,
      'toAccountId': toAccountId,
      'accountType': accountType.wireValue,
      'title': title,
      'description': description,
      'amount': amount,
      'type': type.name,
      'category': category,
      'source': source,
      'currency': currency,
      'date': date.toDate().toIso8601String(),
      'createdAt': createdAt.toDate().toIso8601String(),
      'updatedAt': updatedAt?.toDate().toIso8601String(),
      'esg': {
        'carbonFootprint': esgCarbonFootprint,
        'esgScore': esgScore,
        'impact': esgImpact,
        'category': esgCategory,
        'factors': esgFactors,
      },
      'sync': {
        'status': syncStatus,
        'lastSyncAt': syncLastSyncAt?.toDate().toIso8601String(),
      },
    };
  }

  factory TransactionModel.fromSyncJson(Map<String, dynamic> json) {
    return TransactionModel(
      id: json['id'] as String,
      uid: json['uid'] as String? ?? json['id'] as String,
      userId: json['userId'] as String,
      accountId: json['accountId'] as String?,
      toAccountId: json['toAccountId'] as String?,
      accountType: TransactionAccountType.fromWireValue(json['accountType']),
      title: json['title'] as String,
      description: json['description'] as String,
      amount: (json['amount'] as num).toDouble(),
      type: TransactionType.values.byName(json['type'] as String),
      category: json['category'] as String,
      source: json['source'] as String?,
      currency: json['currency'] as String? ?? 'XOF',
      date: Timestamp.fromDate(DateTime.parse(json['date'] as String)),
      createdAt: Timestamp.fromDate(
        DateTime.parse(json['createdAt'] as String),
      ),
      updatedAt: json['updatedAt'] != null
          ? Timestamp.fromDate(DateTime.parse(json['updatedAt'] as String))
          : null,
      esgCarbonFootprint: json['esg']?['carbonFootprint']?.toDouble(),
      esgScore: json['esg']?['esgScore']?.toDouble(),
      esgImpact: json['esg']?['impact'] as String?,
      esgCategory: json['esg']?['category'] as String?,
      esgFactors: json['esg']?['factors'] as Map<String, dynamic>?,
      syncStatus: json['sync']?['status'] as String?,
      syncLastSyncAt: json['sync']?['lastSyncAt'] != null
          ? Timestamp.fromDate(
              DateTime.parse(json['sync']['lastSyncAt'] as String),
            )
          : null,
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'userId': userId,
      'accountId': accountId,
      'toAccountId': toAccountId,
      'accountType': accountType.wireValue,
      'title': title,
      'description': description,
      'amount': amount,
      'type': type.name,
      'category': category,
      'source': source,
      'currency': currency,
      'date': date,
      'createdAt': createdAt,
      'updatedAt': updatedAt ?? FieldValue.serverTimestamp(),
      'esg': {
        'carbonFootprint': esgCarbonFootprint,
        'esgScore': esgScore,
        'impact': esgImpact,
        'category': esgCategory,
        'factors': esgFactors,
      },
      'sync': {'status': syncStatus, 'lastSyncAt': syncLastSyncAt},
    };
  }

  TransactionModel copyWith({
    String? id,
    String? uid,
    String? userId,
    String? accountId,
    String? toAccountId,
    TransactionAccountType? accountType,
    String? title,
    String? description,
    double? amount,
    TransactionType? type,
    String? category,
    String? source,
    String? currency,
    Timestamp? date,
    Timestamp? createdAt,
    Timestamp? updatedAt,
    double? esgCarbonFootprint,
    double? esgScore,
    String? esgImpact,
    String? esgCategory,
    Map<String, dynamic>? esgFactors,
    String? syncStatus,
    Timestamp? syncLastSyncAt,
  }) {
    return TransactionModel(
      id: id ?? this.id,
      uid: uid ?? this.uid,
      userId: userId ?? this.userId,
      accountId: accountId ?? this.accountId,
      toAccountId: toAccountId ?? this.toAccountId,
      accountType: accountType ?? this.accountType,
      title: title ?? this.title,
      description: description ?? this.description,
      amount: amount ?? this.amount,
      type: type ?? this.type,
      category: category ?? this.category,
      source: source ?? this.source,
      currency: currency ?? this.currency,
      date: date ?? this.date,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      esgCarbonFootprint: esgCarbonFootprint ?? this.esgCarbonFootprint,
      esgScore: esgScore ?? this.esgScore,
      esgImpact: esgImpact ?? this.esgImpact,
      esgCategory: esgCategory ?? this.esgCategory,
      esgFactors: esgFactors ?? this.esgFactors,
      syncStatus: syncStatus ?? this.syncStatus,
      syncLastSyncAt: syncLastSyncAt ?? this.syncLastSyncAt,
    );
  }
}
