import 'package:cloud_firestore/cloud_firestore.dart';

enum PartnerCategory {
  restaurant,
  shopping,
  travel,
  entertainment,
  health,
  education,
  services,
  other,
}

enum OfferType { percentage, fixedAmount, cashback, freebie }

class PartnerModel {
  final String id;
  final String name;
  final String description;
  final String logoUrl;
  final PartnerCategory category;
  final String location;
  final String? phone;
  final String? email;
  final String? website;
  final List<PartnerOffer> offers;
  final double rating;
  final int reviewCount;
  final bool isActive;
  final bool isPremiumOnly;
  final DateTime createdAt;
  final DateTime updatedAt;

  PartnerModel({
    required this.id,
    required this.name,
    required this.description,
    required this.logoUrl,
    required this.category,
    required this.location,
    this.phone,
    this.email,
    this.website,
    required this.offers,
    required this.rating,
    required this.reviewCount,
    required this.isActive,
    required this.isPremiumOnly,
    required this.createdAt,
    required this.updatedAt,
  });

  factory PartnerModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return PartnerModel(
      id: doc.id,
      name: data['name'] ?? '',
      description: data['description'] ?? '',
      logoUrl: data['logoUrl'] ?? '',
      category: PartnerCategory.values.firstWhere(
        (e) => e.name == data['category'],
        orElse: () => PartnerCategory.other,
      ),
      location: data['location'] ?? '',
      phone: data['phone'],
      email: data['email'],
      website: data['website'],
      offers:
          (data['offers'] as List<dynamic>?)
              ?.map((e) => PartnerOffer.fromMap(e as Map<String, dynamic>))
              .toList() ??
          [],
      rating: (data['rating'] ?? 0).toDouble(),
      reviewCount: data['reviewCount'] ?? 0,
      isActive: data['isActive'] ?? true,
      isPremiumOnly: data['isPremiumOnly'] ?? false,
      createdAt: (data['createdAt'] as Timestamp).toDate(),
      updatedAt: (data['updatedAt'] as Timestamp).toDate(),
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'name': name,
      'description': description,
      'logoUrl': logoUrl,
      'category': category.name,
      'location': location,
      'phone': phone,
      'email': email,
      'website': website,
      'offers': offers.map((e) => e.toMap()).toList(),
      'rating': rating,
      'reviewCount': reviewCount,
      'isActive': isActive,
      'isPremiumOnly': isPremiumOnly,
      'createdAt': Timestamp.fromDate(createdAt),
      'updatedAt': Timestamp.fromDate(updatedAt),
    };
  }
}

class PartnerOffer {
  final String id;
  final String title;
  final String description;
  final OfferType type;
  final double value;
  final String? promoCode;
  final DateTime startDate;
  final DateTime endDate;
  final int? maxRedemptions;
  final int currentRedemptions;
  final bool isActive;

  PartnerOffer({
    required this.id,
    required this.title,
    required this.description,
    required this.type,
    required this.value,
    this.promoCode,
    required this.startDate,
    required this.endDate,
    this.maxRedemptions,
    required this.currentRedemptions,
    required this.isActive,
  });

  bool get isExpired => endDate.isBefore(DateTime.now());
  bool get isAvailable =>
      isActive &&
      !isExpired &&
      (maxRedemptions == null || currentRedemptions < maxRedemptions!);

  String get valueDisplay {
    switch (type) {
      case OfferType.percentage:
        return '${value.toInt()}%';
      case OfferType.fixedAmount:
        return '${value.toInt()} FCFA';
      case OfferType.cashback:
        return '${value.toInt()}% cashback';
      case OfferType.freebie:
        return 'Gratuit';
    }
  }

  factory PartnerOffer.fromMap(Map<String, dynamic> map) {
    return PartnerOffer(
      id: map['id'] ?? '',
      title: map['title'] ?? '',
      description: map['description'] ?? '',
      type: OfferType.values.firstWhere(
        (e) => e.name == map['type'],
        orElse: () => OfferType.percentage,
      ),
      value: (map['value'] ?? 0).toDouble(),
      promoCode: map['promoCode'],
      startDate: (map['startDate'] as Timestamp).toDate(),
      endDate: (map['endDate'] as Timestamp).toDate(),
      maxRedemptions: map['maxRedemptions'],
      currentRedemptions: map['currentRedemptions'] ?? 0,
      isActive: map['isActive'] ?? true,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'title': title,
      'description': description,
      'type': type.name,
      'value': value,
      'promoCode': promoCode,
      'startDate': Timestamp.fromDate(startDate),
      'endDate': Timestamp.fromDate(endDate),
      'maxRedemptions': maxRedemptions,
      'currentRedemptions': currentRedemptions,
      'isActive': isActive,
    };
  }
}

class PartnerRedemption {
  final String id;
  final String userId;
  final String partnerId;
  final String offerId;
  final DateTime redeemedAt;
  final String? transactionId;
  final double? amountSaved;

  PartnerRedemption({
    required this.id,
    required this.userId,
    required this.partnerId,
    required this.offerId,
    required this.redeemedAt,
    this.transactionId,
    this.amountSaved,
  });

  factory PartnerRedemption.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return PartnerRedemption(
      id: doc.id,
      userId: data['userId'] ?? '',
      partnerId: data['partnerId'] ?? '',
      offerId: data['offerId'] ?? '',
      redeemedAt: (data['redeemedAt'] as Timestamp).toDate(),
      transactionId: data['transactionId'],
      amountSaved: data['amountSaved']?.toDouble(),
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'userId': userId,
      'partnerId': partnerId,
      'offerId': offerId,
      'redeemedAt': Timestamp.fromDate(redeemedAt),
      'transactionId': transactionId,
      'amountSaved': amountSaved,
    };
  }
}
