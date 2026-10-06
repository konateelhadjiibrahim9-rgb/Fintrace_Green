import 'dart:async';
import '../../core/utils/app_logger.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/subscription_model.dart';
import '../models/payment_method_model.dart';
import 'esg_data_api_service.dart';

/// Service de tarification ESG pour la monétisation des données
/// Gère les plans tarifaires, facturation et revenus API
class ESGPricingService {
  static final ESGPricingService _instance = ESGPricingService._internal();
  factory ESGPricingService() => _instance;
  ESGPricingService._internal();

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final ESGDataAPIService _apiService = ESGDataAPIService();

  // Configuration des prix (en FCFA)
  static const double _tvaRate = 0.18; // TVA 18%

  // Plans tarifaires API
  final Map<APIPlan, APIPlanConfig> _apiPlans = {
    APIPlan.free: APIPlanConfig(
      name: 'Free',
      price: 0,
      quota: 1000,
      features: [
        'Données régionales de base',
        'Support email',
        '1,000 requêtes/mois',
      ],
      endpoints: ['regional_data'],
    ),
    APIPlan.basic: APIPlanConfig(
      name: 'Basic',
      price: 15000, // 15,000 FCFA/mois
      quota: 10000,
      features: [
        'Données régionales complètes',
        'Tendances ESG',
        'Support prioritaire',
        '10,000 requêtes/mois',
      ],
      endpoints: ['regional_data', 'trends'],
    ),
    APIPlan.pro: APIPlanConfig(
      name: 'Professional',
      price: 75000, // 75,000 FCFA/mois
      quota: 100000,
      features: [
        'Accès complet aux données',
        'Benchmarks sectoriels',
        'API avancée',
        'Support dédié',
        '100,000 requêtes/mois',
      ],
      endpoints: ['regional_data', 'trends', 'benchmarks'],
    ),
    APIPlan.enterprise: APIPlanConfig(
      name: 'Enterprise',
      price: 300000, // 300,000 FCFA/mois
      quota: 1000000,
      features: [
        'Accès illimité',
        'Données de marché',
        'API personnalisée',
        'Support 24/7',
        'SLA garanti',
        '1,000,000+ requêtes/mois',
      ],
      endpoints: ['regional_data', 'trends', 'benchmarks', 'market_data'],
    ),
  };

  /// Obtenir tous les plans tarifaires disponibles
  Map<APIPlan, APIPlanConfig> getAvailablePlans() {
    return Map.from(_apiPlans);
  }

  /// Calculer le prix avec TVA
  double calculatePriceWithTax(int basePrice) {
    return basePrice * (1 + _tvaRate);
  }

  /// Obtenir le détail de tarification pour un plan
  PricingDetails getPricingDetails(APIPlan plan, {bool isYearly = false}) {
    final config = _apiPlans[plan]!;
    final basePrice = isYearly
        ? config.price * 10
        : config.price; // 2 mois gratuits pour annuel
    final priceWithTax = calculatePriceWithTax(basePrice);
    final taxAmount = priceWithTax - basePrice;

    return PricingDetails(
      plan: plan,
      basePrice: basePrice,
      taxAmount: taxAmount,
      totalPrice: priceWithTax,
      isYearly: isYearly,
      savings: isYearly ? config.price * 2 : 0, // 2 mois gratuits
      currency: 'FCFA',
    );
  }

  /// Créer un abonnement API pour une organisation
  Future<APISubscription> createAPISubscription({
    required String organizationId,
    required String organizationName,
    required APIPlan plan,
    required String billingEmail,
    required PaymentMethodModel paymentMethod,
    bool isYearly = false,
    String? promoCode,
  }) async {
    throw UnsupportedError(
      'La création des abonnements API est réservée au backend/admin.',
    );
  }

  /// Mettre à niveau un abonnement API
  Future<APISubscription> upgradeAPISubscription({
    required String subscriptionId,
    required APIPlan newPlan,
    required PaymentMethodModel paymentMethod,
  }) async {
    throw UnsupportedError(
      'La modification des abonnements API est réservée au backend/admin.',
    );
  }

  /// Annuler un abonnement API
  Future<void> cancelAPISubscription(String subscriptionId) async {
    throw UnsupportedError(
      'La résiliation des abonnements API est réservée au backend/admin.',
    );
  }

  /// Obtenir l'abonnement API actif d'une organisation
  Future<APISubscription?> getActiveAPISubscription(
    String organizationId,
  ) async {
    try {
      final snapshot = await _firestore
          .collection('api_subscriptions')
          .where('organizationId', isEqualTo: organizationId)
          .where('status', isEqualTo: 'active')
          .limit(1)
          .get();

      if (snapshot.docs.isEmpty) {
        return null;
      }

      final subscription = APISubscription.fromFirestore(
        snapshot.docs.first.data(),
      );
      return subscription;
    } catch (e) {
      AppLogger.error(
        'Erreur lors de la récupération de l\'abonnement API actif',
        e,
      );
      return null;
    }
  }

  /// Obtenir tous les abonnements API
  Future<List<APISubscription>> getAllAPISubscriptions() async {
    try {
      final snapshot = await _firestore.collection('api_subscriptions').get();
      return snapshot.docs
          .map((doc) => APISubscription.fromFirestore(doc.data()))
          .toList();
    } catch (e) {
      AppLogger.error('Erreur lors de la récupération des abonnements API', e);
      return [];
    }
  }

  /// Calculer les revenus mensuels récurrents (MRR)
  Future<double> calculateMRR() async {
    try {
      final subscriptions = await getAllAPISubscriptions();
      final activeSubscriptions = subscriptions
          .where((s) => s.status == SubscriptionStatus.active)
          .toList();

      double mrr = 0;
      for (final subscription in activeSubscriptions) {
        final monthlyPrice = subscription.isYearly
            ? subscription.price / 12
            : subscription.price;
        mrr += monthlyPrice;
      }

      return mrr;
    } catch (e) {
      AppLogger.error('Erreur lors du calcul du MRR', e);
      return 0.0;
    }
  }

  /// Obtenir les métriques de revenus API
  Future<APIRevenueMetrics> getRevenueMetrics({int days = 30}) async {
    try {
      final startDate = DateTime.now().subtract(Duration(days: days));

      // Récupérer les transactions de paiement API
      final paymentsSnapshot = await _firestore
          .collection('payment_transactions')
          .where('metadata.type', isEqualTo: 'api_subscription')
          .where('status', isEqualTo: 'completed')
          .where('completedAt', isGreaterThanOrEqualTo: startDate)
          .get();

      final payments = paymentsSnapshot.docs
          .map((doc) => PaymentTransaction.fromFirestore(doc))
          .toList();

      double totalRevenue = payments.fold(
        0,
        (total, payment) => total + payment.amount,
      );

      // Regrouper par plan
      final revenueByPlan = <APIPlan, double>{};
      for (final payment in payments) {
        // Utiliser subscriptionId pour identifier le type de paiement
        if (payment.subscriptionId != null) {
          // Pour l'instant, on suppose que tous sont des api_subscription
          // Dans un vrai système, on stockerait le plan dans la transaction
          final plan = APIPlan.basic; // Valeur par défaut
          revenueByPlan[plan] = (revenueByPlan[plan] ?? 0) + payment.amount;
        }
      }

      // Compter les nouveaux abonnements
      final newSubscriptions = payments
          .where((p) => p.subscriptionId != null)
          .length;

      // Calculer le churn
      final churnedSubscriptions = await _getChurnedSubscriptions(days);

      return APIRevenueMetrics(
        totalRevenue: totalRevenue,
        revenueByPlan: revenueByPlan,
        newSubscriptions: newSubscriptions,
        churnedSubscriptions: churnedSubscriptions,
        averageRevenuePerSubscription: newSubscriptions > 0
            ? totalRevenue / newSubscriptions
            : 0,
        period: '$days jours',
        calculatedAt: DateTime.now(),
      );
    } catch (e) {
      AppLogger.error(
        'Erreur lors de la récupération des métriques de revenus',
        e,
      );
      return APIRevenueMetrics(
        totalRevenue: 0,
        revenueByPlan: {},
        newSubscriptions: 0,
        churnedSubscriptions: 0,
        averageRevenuePerSubscription: 0,
        period: '$days jours',
        calculatedAt: DateTime.now(),
      );
    }
  }

  /// Générer un rapport de facturation
  Future<BillingReport> generateBillingReport(
    String organizationId,
    int month,
    int year,
  ) async {
    try {
      final subscription = await getActiveAPISubscription(organizationId);
      if (subscription == null) {
        throw Exception('Aucun abonnement actif trouvé');
      }

      // Calculer l'utilisation pour la période
      final usageStats = await _apiService.getAPIUsageStats(
        subscription.apiKeys.first,
      );

      // Calculer les coûts supplémentaires si dépassement de quota
      final overageCost = _calculateOverageCost(
        subscription,
        usageStats.totalRequests,
      );

      final totalAmount = subscription.price + overageCost;

      return BillingReport(
        organizationId: organizationId,
        organizationName: subscription.organizationName,
        subscriptionId: subscription.id,
        plan: subscription.plan,
        billingPeriod: DateTime(year, month),
        basePrice: subscription.price,
        overageCost: overageCost,
        totalAmount: totalAmount,
        usage: usageStats,
        generatedAt: DateTime.now(),
      );
    } catch (e) {
      AppLogger.error(
        'Erreur lors de la génération du rapport de facturation',
        e,
      );
      rethrow;
    }
  }

  /// Créer un code promo
  Future<PromoCode> createPromoCode({
    required String code,
    required double discountPercentage,
    required APIPlan? applicablePlan,
    required DateTime expiresAt,
    int? maxUses,
  }) async {
    throw UnsupportedError(
      'La gestion des codes promo est réservée au backend/admin.',
    );
  }

  /// Calculer les coûts de dépassement
  double _calculateOverageCost(APISubscription subscription, int currentUsage) {
    if (currentUsage <= subscription.usage.quotaLimit) {
      return 0.0;
    }

    final overageRequests = currentUsage - subscription.usage.quotaLimit;
    const overagePricePerRequest = 0.5; // 0.5 FCFA par requête supplémentaire

    return overageRequests * overagePricePerRequest;
  }

  /// Obtenir le nombre d'abonnements résiliés
  Future<int> _getChurnedSubscriptions(int days) async {
    try {
      final startDate = DateTime.now().subtract(Duration(days: days));

      final snapshot = await _firestore
          .collection('api_subscriptions')
          .where('cancelledAt', isGreaterThanOrEqualTo: startDate)
          .get();

      return snapshot.docs.length;
    } catch (e) {
      AppLogger.error('Erreur lors du calcul du churn', e);
      return 0;
    }
  }

  /// Réinitialiser l'utilisation mensuelle
  Future<void> resetMonthlyUsage() async {
    throw UnsupportedError(
      'La réinitialisation des quotas API est réservée au backend/admin.',
    );
  }
}

// Classes de données pour la tarification

class APIPlanConfig {
  final String name;
  final int price; // en FCFA
  final int quota;
  final List<String> features;
  final List<String> endpoints;

  APIPlanConfig({
    required this.name,
    required this.price,
    required this.quota,
    required this.features,
    required this.endpoints,
  });
}

class PricingDetails {
  final APIPlan plan;
  final int basePrice;
  final double taxAmount;
  final double totalPrice;
  final bool isYearly;
  final int savings;
  final String currency;

  PricingDetails({
    required this.plan,
    required this.basePrice,
    required this.taxAmount,
    required this.totalPrice,
    required this.isYearly,
    required this.savings,
    required this.currency,
  });
}

class APISubscription {
  final String id;
  final String organizationId;
  final String organizationName;
  final APIPlan plan;
  final SubscriptionStatus status;
  final DateTime createdAt;
  final DateTime currentPeriodStart;
  final DateTime currentPeriodEnd;
  final String billingEmail;
  final PaymentMethodModel paymentMethod;
  final bool isYearly;
  final double price;
  List<String> apiKeys;
  final APIUsage usage;
  final Map<String, dynamic> metadata;
  final DateTime? updatedAt;

  APISubscription({
    required this.id,
    required this.organizationId,
    required this.organizationName,
    required this.plan,
    required this.status,
    required this.createdAt,
    required this.currentPeriodStart,
    required this.currentPeriodEnd,
    required this.billingEmail,
    required this.paymentMethod,
    required this.isYearly,
    required this.price,
    required this.apiKeys,
    required this.usage,
    required this.metadata,
    this.updatedAt,
  });

  Map<String, dynamic> toFirestore() {
    return {
      'id': id,
      'organizationId': organizationId,
      'organizationName': organizationName,
      'plan': plan.name,
      'status': status.name,
      'createdAt': Timestamp.fromDate(createdAt),
      'currentPeriodStart': Timestamp.fromDate(currentPeriodStart),
      'currentPeriodEnd': Timestamp.fromDate(currentPeriodEnd),
      'billingEmail': billingEmail,
      'paymentMethod': paymentMethod.toFirestore(),
      'isYearly': isYearly,
      'price': price,
      'apiKeys': apiKeys,
      'usage': usage.toFirestore(),
      'metadata': metadata,
      'updatedAt': updatedAt != null ? Timestamp.fromDate(updatedAt!) : null,
    };
  }

  factory APISubscription.fromFirestore(Map<String, dynamic> data) {
    return APISubscription(
      id: data['id'],
      organizationId: data['organizationId'],
      organizationName: data['organizationName'],
      plan: APIPlan.values.byName(data['plan']),
      status: SubscriptionStatus.values.byName(data['status']),
      createdAt: (data['createdAt'] as Timestamp).toDate(),
      currentPeriodStart: (data['currentPeriodStart'] as Timestamp).toDate(),
      currentPeriodEnd: (data['currentPeriodEnd'] as Timestamp).toDate(),
      billingEmail: data['billingEmail'],
      paymentMethod: PaymentMethodModel.fromFirestore(data['paymentMethod']),
      isYearly: data['isYearly'],
      price: data['price'],
      apiKeys: List<String>.from(data['apiKeys'] ?? []),
      usage: APIUsage.fromFirestore(data['usage']),
      metadata: Map<String, dynamic>.from(data['metadata'] ?? {}),
      updatedAt: data['updatedAt'] != null
          ? (data['updatedAt'] as Timestamp).toDate()
          : null,
    );
  }

  APISubscription copyWith({
    APIPlan? plan,
    double? price,
    APIUsage? usage,
    DateTime? updatedAt,
  }) {
    return APISubscription(
      id: id,
      organizationId: organizationId,
      organizationName: organizationName,
      plan: plan ?? this.plan,
      status: status,
      createdAt: createdAt,
      currentPeriodStart: currentPeriodStart,
      currentPeriodEnd: currentPeriodEnd,
      billingEmail: billingEmail,
      paymentMethod: paymentMethod,
      isYearly: isYearly,
      price: price ?? this.price,
      apiKeys: apiKeys,
      usage: usage ?? this.usage,
      metadata: metadata,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}

class APIUsage {
  final int currentUsage;
  final int quotaLimit;
  final DateTime lastReset;

  APIUsage({
    required this.currentUsage,
    required this.quotaLimit,
    required this.lastReset,
  });

  Map<String, dynamic> toFirestore() {
    return {
      'currentUsage': currentUsage,
      'quotaLimit': quotaLimit,
      'lastReset': Timestamp.fromDate(lastReset),
    };
  }

  factory APIUsage.fromFirestore(Map<String, dynamic> data) {
    return APIUsage(
      currentUsage: data['currentUsage'],
      quotaLimit: data['quotaLimit'],
      lastReset: (data['lastReset'] as Timestamp).toDate(),
    );
  }
}

class APIRevenueMetrics {
  final double totalRevenue;
  final Map<APIPlan, double> revenueByPlan;
  final int newSubscriptions;
  final int churnedSubscriptions;
  final double averageRevenuePerSubscription;
  final String period;
  final DateTime calculatedAt;

  APIRevenueMetrics({
    required this.totalRevenue,
    required this.revenueByPlan,
    required this.newSubscriptions,
    required this.churnedSubscriptions,
    required this.averageRevenuePerSubscription,
    required this.period,
    required this.calculatedAt,
  });
}

class BillingReport {
  final String organizationId;
  final String organizationName;
  final String subscriptionId;
  final APIPlan plan;
  final DateTime billingPeriod;
  final double basePrice;
  final double overageCost;
  final double totalAmount;
  final APIUsageStats usage;
  final DateTime generatedAt;

  BillingReport({
    required this.organizationId,
    required this.organizationName,
    required this.subscriptionId,
    required this.plan,
    required this.billingPeriod,
    required this.basePrice,
    required this.overageCost,
    required this.totalAmount,
    required this.usage,
    required this.generatedAt,
  });
}

class PromoCode {
  final String code;
  final double discountPercentage;
  final APIPlan? applicablePlan;
  final DateTime createdAt;
  final DateTime expiresAt;
  final int? maxUses;
  final int currentUses;
  final bool isActive;

  PromoCode({
    required this.code,
    required this.discountPercentage,
    this.applicablePlan,
    required this.createdAt,
    required this.expiresAt,
    this.maxUses,
    required this.currentUses,
    required this.isActive,
  });

  Map<String, dynamic> toFirestore() {
    return {
      'code': code,
      'discountPercentage': discountPercentage,
      'applicablePlan': applicablePlan?.name,
      'createdAt': Timestamp.fromDate(createdAt),
      'expiresAt': Timestamp.fromDate(expiresAt),
      'maxUses': maxUses,
      'currentUses': currentUses,
      'isActive': isActive,
    };
  }

  factory PromoCode.fromFirestore(Map<String, dynamic> data) {
    return PromoCode(
      code: data['code'],
      discountPercentage: data['discountPercentage'],
      applicablePlan: data['applicablePlan'] != null
          ? APIPlan.values.byName(data['applicablePlan'])
          : null,
      createdAt: (data['createdAt'] as Timestamp).toDate(),
      expiresAt: (data['expiresAt'] as Timestamp).toDate(),
      maxUses: data['maxUses'],
      currentUses: data['currentUses'],
      isActive: data['isActive'],
    );
  }
}
