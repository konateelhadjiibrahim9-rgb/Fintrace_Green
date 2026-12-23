import 'package:cloud_firestore/cloud_firestore.dart';

// Enums conservés pour la logique interne mais conversion en chaînes pour Firestore
enum SubscriptionTier { free, premium, enterprise }

enum SubscriptionStatus { active, expired, cancelled, trial }

class SubscriptionModel {
  final String id;
  final String userId;
  final SubscriptionTier tier;
  final SubscriptionStatus status;
  final DateTime startDate;
  final DateTime? endDate;
  final DateTime? trialEndDate;
  final double price;
  final String currency;
  final String? paymentMethod;
  final String? transactionId;
  final bool autoRenew;
  final Map<String, dynamic> features;
  final DateTime createdAt;
  final DateTime updatedAt;

  SubscriptionModel({
    required this.id,
    required this.userId,
    required this.tier,
    required this.status,
    required this.startDate,
    this.endDate,
    this.trialEndDate,
    required this.price,
    required this.currency,
    this.paymentMethod,
    this.transactionId,
    required this.autoRenew,
    required this.features,
    required this.createdAt,
    required this.updatedAt,
  });

  bool get isActive =>
      status == SubscriptionStatus.active || status == SubscriptionStatus.trial;
  bool get isPremium =>
      (tier == SubscriptionTier.premium ||
          tier == SubscriptionTier.enterprise) &&
      (status == SubscriptionStatus.active ||
          status == SubscriptionStatus.trial);
  bool get isExpired => endDate != null && endDate!.isBefore(DateTime.now());
  bool get isInTrial =>
      status == SubscriptionStatus.trial &&
      trialEndDate != null &&
      trialEndDate!.isAfter(DateTime.now());

  factory SubscriptionModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return SubscriptionModel(
      id: doc.id,
      userId: data['userId'] ?? '',
      tier: SubscriptionTier.values.firstWhere(
        (e) => e.name == data['tier'],
        orElse: () => SubscriptionTier.free,
      ),
      status: SubscriptionStatus.values.firstWhere(
        (e) => e.name == data['status'],
        orElse: () => SubscriptionStatus.expired,
      ),
      startDate: (data['startDate'] as Timestamp).toDate(),
      endDate: data['endDate'] != null
          ? (data['endDate'] as Timestamp).toDate()
          : null,
      trialEndDate: data['trialEndDate'] != null
          ? (data['trialEndDate'] as Timestamp).toDate()
          : null,
      price: (data['price'] ?? 0).toDouble(),
      currency: data['currency'] ?? 'XOF',
      paymentMethod: data['paymentMethod'],
      transactionId: data['transactionId'],
      autoRenew: data['autoRenew'] ?? false,
      features: Map<String, dynamic>.from(data['features'] ?? {}),
      createdAt: (data['createdAt'] as Timestamp).toDate(),
      updatedAt: (data['updatedAt'] as Timestamp).toDate(),
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'userId': userId,
      'tier': tier.name,
      'status': status.name,
      'startDate': Timestamp.fromDate(startDate),
      'endDate': endDate != null ? Timestamp.fromDate(endDate!) : null,
      'trialEndDate': trialEndDate != null
          ? Timestamp.fromDate(trialEndDate!)
          : null,
      'price': price,
      'currency': currency,
      'paymentMethod': paymentMethod,
      'transactionId': transactionId,
      'autoRenew': autoRenew,
      'features': features,
      'createdAt': Timestamp.fromDate(createdAt),
      'updatedAt': Timestamp.fromDate(updatedAt),
    };
  }

  SubscriptionModel copyWith({
    String? id,
    String? userId,
    SubscriptionTier? tier,
    SubscriptionStatus? status,
    DateTime? startDate,
    DateTime? endDate,
    DateTime? trialEndDate,
    double? price,
    String? currency,
    String? paymentMethod,
    String? transactionId,
    bool? autoRenew,
    Map<String, dynamic>? features,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return SubscriptionModel(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      tier: tier ?? this.tier,
      status: status ?? this.status,
      startDate: startDate ?? this.startDate,
      endDate: endDate ?? this.endDate,
      trialEndDate: trialEndDate ?? this.trialEndDate,
      price: price ?? this.price,
      currency: currency ?? this.currency,
      paymentMethod: paymentMethod ?? this.paymentMethod,
      transactionId: transactionId ?? this.transactionId,
      autoRenew: autoRenew ?? this.autoRenew,
      features: features ?? this.features,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}

class SubscriptionPlan {
  final SubscriptionTier tier;
  final String name;
  final String description;
  final double monthlyPrice;
  final double yearlyPrice;
  final String currency;
  final List<String> features;
  final Map<String, bool> featureFlags;

  SubscriptionPlan({
    required this.tier,
    required this.name,
    required this.description,
    required this.monthlyPrice,
    required this.yearlyPrice,
    required this.currency,
    required this.features,
    required this.featureFlags,
  });

  static List<SubscriptionPlan> getAvailablePlans() {
    return [
      SubscriptionPlan(
        tier: SubscriptionTier.free,
        name: 'Gratuit',
        description: 'Pour commencer avec les fonctionnalités de base',
        monthlyPrice: 0,
        yearlyPrice: 0,
        currency: 'XOF',
        features: [
          'Jusqu\'à 10 créations de transactions par mois',
          'Gestion de 2 comptes',
          'Rapports mensuels basiques',
          'Support par email',
        ],
        featureFlags: {
          'unlimited_transactions': false,
          'unlimited_accounts': false,
          'advanced_analytics': false,
          'export_data': false,
          'priority_support': false,
          'custom_categories': false,
          'recurring_transactions': false,
          'budget_alerts': false,
          'mobile_money_sync': false,
          'partner_offers': false,
        },
      ),
      SubscriptionPlan(
        tier: SubscriptionTier.premium,
        name: 'Premium',
        description: 'Pour une gestion financière complète',
        monthlyPrice: 2500,
        yearlyPrice: 25000,
        currency: 'XOF',
        features: [
          'Transactions illimitées',
          'Comptes illimités',
          'Analyses avancées et prévisions',
          'Export de données (PDF, Excel)',
          'Support prioritaire 24/7',
          'Catégories personnalisées',
          'Transactions récurrentes',
          'Alertes budgétaires',
          'Synchronisation Mobile Money',
          'Accès aux offres partenaires',
        ],
        featureFlags: {
          'unlimited_transactions': true,
          'unlimited_accounts': true,
          'advanced_analytics': true,
          'export_data': true,
          'priority_support': true,
          'custom_categories': true,
          'recurring_transactions': true,
          'budget_alerts': true,
          'mobile_money_sync': true,
          'partner_offers': true,
        },
      ),
      SubscriptionPlan(
        tier: SubscriptionTier.enterprise,
        name: 'Entreprise',
        description: 'Pour les équipes et entreprises',
        monthlyPrice: 10000,
        yearlyPrice: 100000,
        currency: 'XOF',
        features: [
          'Toutes les fonctionnalités Premium',
          'Multi-utilisateurs (jusqu\'à 10)',
          'API d\'intégration',
          'Rapports personnalisés',
          'Gestionnaire de compte dédié',
          'Formation et onboarding',
          'SLA garanti',
        ],
        featureFlags: {
          'unlimited_transactions': true,
          'unlimited_accounts': true,
          'advanced_analytics': true,
          'export_data': true,
          'priority_support': true,
          'custom_categories': true,
          'recurring_transactions': true,
          'budget_alerts': true,
          'mobile_money_sync': true,
          'partner_offers': true,
          'multi_users': true,
          'api_access': true,
          'custom_reports': true,
          'dedicated_manager': true,
        },
      ),
    ];
  }
}
