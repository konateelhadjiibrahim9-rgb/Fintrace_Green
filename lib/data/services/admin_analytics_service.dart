import 'dart:async';
import '../../core/utils/app_logger.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';
import '../models/transaction_model.dart';
import '../models/esg_score_model.dart';
import '../models/payment_method_model.dart';
import 'carbon_footprint_service.dart';

/// Service d'analytics pour le dashboard administrateur
/// Fournit des métriques complètes pour la gestion B2B et le support client
class AdminAnalyticsService {
  static final AdminAnalyticsService _instance =
      AdminAnalyticsService._internal();
  factory AdminAnalyticsService() => _instance;
  AdminAnalyticsService._internal();

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final CarbonFootprintService _carbonService = CarbonFootprintService();

  /// Obtenir les métriques globales pour le dashboard admin
  Future<AdminDashboardMetrics> getDashboardMetrics() async {
    try {
      final futures = await Future.wait([
        _getUserMetrics(),
        _getTransactionMetrics(),
        _getESGMetrics(),
        _getRevenueMetrics(),
        _getPartnerMetrics(),
        _getSupportMetrics(),
      ]);

      return AdminDashboardMetrics(
        userMetrics: futures[0] as UserMetrics,
        transactionMetrics: futures[1] as TransactionMetrics,
        esgMetrics: futures[2] as ESGMetrics,
        revenueMetrics: futures[3] as RevenueMetrics,
        partnerMetrics: futures[4] as PartnerMetrics,
        supportMetrics: futures[5] as SupportMetrics,
        lastUpdated: DateTime.now(),
      );
    } catch (e) {
      AppLogger.error(
        'Erreur lors de la récupération des métriques du dashboard',
        e,
      );
      rethrow;
    }
  }

  /// Obtenir les métriques utilisateurs
  Future<UserMetrics> _getUserMetrics() async {
    try {
      // Récupérer tous les utilisateurs
      final usersSnapshot = await _firestore.collection('users').get();
      final totalUsers = usersSnapshot.docs.length;

      // Utilisateurs actifs (derniers 30 jours)
      final thirtyDaysAgo = DateTime.now().subtract(const Duration(days: 30));
      final activeUsersSnapshot = await _firestore
          .collection('users')
          .where('lastLogin', isGreaterThan: thirtyDaysAgo)
          .get();
      final activeUsers = activeUsersSnapshot.docs.length;

      // Nouveaux utilisateurs (derniers 30 jours)
      final newUsersSnapshot = await _firestore
          .collection('users')
          .where('createdAt', isGreaterThan: thirtyDaysAgo)
          .get();
      final newUsers = newUsersSnapshot.docs.length;

      // Utilisateurs premium
      final premiumUsersSnapshot = await _firestore
          .collection('users')
          .where('subscription.status', isEqualTo: 'premium')
          .get();
      final premiumUsers = premiumUsersSnapshot.docs.length;

      // Taux de conversion (essai vers premium)
      final trialUsersSnapshot = await _firestore
          .collection('users')
          .where('subscription.status', isEqualTo: 'trial')
          .get();
      final trialUsers = trialUsersSnapshot.docs.length;
      final conversionRate = trialUsers > 0
          ? (premiumUsers / trialUsers) * 100
          : 0.0;

      // Rétention (utilisateurs actifs / total)
      final retentionRate = totalUsers > 0
          ? (activeUsers / totalUsers) * 100
          : 0.0;

      return UserMetrics(
        totalUsers: totalUsers,
        activeUsers: activeUsers,
        newUsers: newUsers,
        premiumUsers: premiumUsers,
        trialUsers: trialUsers,
        conversionRate: conversionRate,
        retentionRate: retentionRate,
      );
    } catch (e) {
      AppLogger.error(
        'Erreur lors de la récupération des métriques utilisateurs',
        e,
      );
      return UserMetrics(
        totalUsers: 0,
        activeUsers: 0,
        newUsers: 0,
        premiumUsers: 0,
        trialUsers: 0,
        conversionRate: 0.0,
        retentionRate: 0.0,
      );
    }
  }

  /// Obtenir les métriques de transactions (bancaires + Mobile Money)
  Future<TransactionMetrics> _getTransactionMetrics() async {
    try {
      final now = DateTime.now();
      final thirtyDaysAgo = now.subtract(const Duration(days: 30));

      // 1. Transactions bancaires des 30 derniers jours
      final transactionsSnapshot = await _firestore
          .collection('transactions')
          .where('date', isGreaterThan: thirtyDaysAgo)
          .get();

      final bankTransactions = transactionsSnapshot.docs
          .map((doc) => TransactionModel.fromJson(doc.data()))
          .toList();

      // 2. Transactions Mobile Money des 30 derniers jours
      final mmTransactions = await _getMobileMoneyTransactions(thirtyDaysAgo);
      AppLogger.info(
        '📊 Admin: ${bankTransactions.length} transactions bancaires + ${mmTransactions.length} Mobile Money',
      );

      // Total transactions unifié
      final totalTransactions = bankTransactions.length + mmTransactions.length;

      // Montant total (dépenses bancaires + transactions MM)
      final bankAmount = bankTransactions
          .where((t) => t.type == TransactionType.expense)
          .fold(0.0, (total, t) => total + t.amount);

      final mmAmount = mmTransactions.fold(
        0.0,
        (total, t) => total + ((t['amount'] as num?)?.toDouble() ?? 0.0),
      );
      final totalAmount = bankAmount + mmAmount;

      // Calculer l'empreinte carbone totale
      double totalCarbonFootprint = 0;
      for (final transaction in bankTransactions) {
        final footprint = _carbonService.calculateTransactionFootprint(
          transaction,
        );
        totalCarbonFootprint += footprint.carbonKg;
      }

      // Transactions par catégorie
      final categoryBreakdown = <String, int>{};
      for (final transaction in bankTransactions) {
        final category = transaction.category;
        categoryBreakdown[category] = (categoryBreakdown[category] ?? 0) + 1;
      }

      // Moyenne par transaction
      final averageTransaction = totalTransactions > 0
          ? totalAmount / totalTransactions
          : 0.0;

      // Moyenne carbone par transaction
      final averageCarbonPerTransaction = totalTransactions > 0
          ? totalCarbonFootprint / totalTransactions
          : 0.0;

      return TransactionMetrics(
        totalTransactions: totalTransactions,
        totalAmount: totalAmount,
        totalCarbonFootprint: totalCarbonFootprint,
        categoryBreakdown: categoryBreakdown,
        averageTransaction: averageTransaction,
        averageCarbonPerTransaction: averageCarbonPerTransaction,
      );
    } catch (e) {
      AppLogger.error(
        'Erreur lors de la récupération des métriques de transactions',
        e,
      );
      return TransactionMetrics(
        totalTransactions: 0,
        totalAmount: 0.0,
        totalCarbonFootprint: 0.0,
        categoryBreakdown: {},
        averageTransaction: 0.0,
        averageCarbonPerTransaction: 0.0,
      );
    }
  }

  /// Récupérer toutes les transactions Mobile Money de tous les utilisateurs
  Future<List<Map<String, dynamic>>> _getMobileMoneyTransactions(
    DateTime since,
  ) async {
    final mmTransactions = <Map<String, dynamic>>[];

    try {
      // Récupérer tous les utilisateurs
      final usersSnapshot = await _firestore.collection('users').get();

      // Pour chaque utilisateur, récupérer ses transactions Mobile Money
      for (final userDoc in usersSnapshot.docs) {
        final userId = userDoc.id;

        final mmSnapshot = await _firestore
            .collection('users')
            .doc(userId)
            .collection('mobileMoneyTransactions')
            .where('transactionDate', isGreaterThan: since)
            .get();

        for (final doc in mmSnapshot.docs) {
          mmTransactions.add(doc.data());
        }
      }

      AppLogger.info(
        '📱 Admin: ${mmTransactions.length} transactions Mobile Money récupérées',
      );
    } catch (e) {
      AppLogger.error('Erreur récupération transactions Mobile Money', e);
    }

    return mmTransactions;
  }

  /// Obtenir les métriques ESG
  Future<ESGMetrics> _getESGMetrics() async {
    try {
      // Récupérer tous les scores ESG
      final esgScoresSnapshot = await _firestore.collection('esg_scores').get();
      final esgScores = esgScoresSnapshot.docs
          .map((doc) => ESGScore.fromFirestore(doc.data()))
          .toList();

      if (esgScores.isEmpty) {
        return ESGMetrics(
          totalESGUsers: 0,
          averageESGScore: 0.0,
          averageEnvironmentalScore: 0.0,
          averageSocialScore: 0.0,
          averageGovernanceScore: 0.0,
          totalCarbonOffset: 0.0,
          usersByGrade: {},
        );
      }

      final totalESGUsers = esgScores.length;
      final averageESGScore =
          esgScores.map((s) => s.overallScore).reduce((a, b) => a + b) /
          totalESGUsers;

      final averageEnvironmentalScore =
          esgScores.map((s) => s.environmentalScore).reduce((a, b) => a + b) /
          totalESGUsers;

      final averageSocialScore =
          esgScores.map((s) => s.socialScore).reduce((a, b) => a + b) /
          totalESGUsers;

      final averageGovernanceScore =
          esgScores.map((s) => s.governanceScore).reduce((a, b) => a + b) /
          totalESGUsers;

      final totalCarbonOffset = esgScores
          .map((s) => s.totalCarbonFootprint)
          .reduce((a, b) => a + b);

      // Distribution par grade
      final usersByGrade = <String, int>{};
      for (final score in esgScores) {
        usersByGrade[score.grade] = (usersByGrade[score.grade] ?? 0) + 1;
      }

      return ESGMetrics(
        totalESGUsers: totalESGUsers,
        averageESGScore: averageESGScore,
        averageEnvironmentalScore: averageEnvironmentalScore,
        averageSocialScore: averageSocialScore,
        averageGovernanceScore: averageGovernanceScore,
        totalCarbonOffset: totalCarbonOffset,
        usersByGrade: usersByGrade,
      );
    } catch (e) {
      AppLogger.error('Erreur lors de la récupération des métriques ESG', e);
      return ESGMetrics(
        totalESGUsers: 0,
        averageESGScore: 0.0,
        averageEnvironmentalScore: 0.0,
        averageSocialScore: 0.0,
        averageGovernanceScore: 0.0,
        totalCarbonOffset: 0.0,
        usersByGrade: {},
      );
    }
  }

  /// Obtenir les métriques de revenus
  Future<RevenueMetrics> _getRevenueMetrics() async {
    try {
      final now = DateTime.now();
      final thirtyDaysAgo = now.subtract(const Duration(days: 30));
      final ninetyDaysAgo = now.subtract(const Duration(days: 90));

      // Revenus des 30 derniers jours
      final paymentsSnapshot = await _firestore
          .collection('payment_transactions')
          .where('status', isEqualTo: 'completed')
          .where('completedAt', isGreaterThan: thirtyDaysAgo)
          .get();

      double monthlyRevenue = 0;
      int monthlySubscriptions = 0;
      final paymentMethods = <String, int>{};

      for (final doc in paymentsSnapshot.docs) {
        final payment = PaymentTransaction.fromFirestore(doc);
        monthlyRevenue += payment.amount;
        monthlySubscriptions++;
        paymentMethods[payment.paymentMethodId] =
            (paymentMethods[payment.paymentMethodId] ?? 0) + 1;
      }

      // Revenus des 90 derniers jours pour calculer MRR
      final quarterlyPaymentsSnapshot = await _firestore
          .collection('payment_transactions')
          .where('status', isEqualTo: 'completed')
          .where('completedAt', isGreaterThan: ninetyDaysAgo)
          .get();

      double quarterlyRevenue = 0;
      for (final doc in quarterlyPaymentsSnapshot.docs) {
        final payment = PaymentTransaction.fromFirestore(doc);
        quarterlyRevenue += payment.amount;
      }

      final monthlyRecurringRevenue = quarterlyRevenue / 3;

      // Valeur vie client (LTV) - estimation simplifiée
      final averageSubscriptionValue = monthlySubscriptions > 0
          ? monthlyRevenue / monthlySubscriptions
          : 0.0;
      final customerLifetimeValue =
          averageSubscriptionValue * 12; // Estimation 12 mois

      // Taux de churn - estimation basée sur les abonnements expirés
      final churnedSubscriptionsSnapshot = await _firestore
          .collection('subscriptions')
          .where('status', isEqualTo: 'cancelled')
          .where('cancelledAt', isGreaterThan: thirtyDaysAgo)
          .get();

      final churnedSubscriptions = churnedSubscriptionsSnapshot.docs.length;
      final churnRate = monthlySubscriptions > 0
          ? (churnedSubscriptions / monthlySubscriptions) * 100
          : 0.0;

      return RevenueMetrics(
        monthlyRevenue: monthlyRevenue,
        monthlyRecurringRevenue: monthlyRecurringRevenue,
        customerLifetimeValue: customerLifetimeValue,
        churnRate: churnRate,
        monthlySubscriptions: monthlySubscriptions,
        paymentMethods: paymentMethods,
      );
    } catch (e) {
      AppLogger.error(
        'Erreur lors de la récupération des métriques de revenus',
        e,
      );
      return RevenueMetrics(
        monthlyRevenue: 0.0,
        monthlyRecurringRevenue: 0.0,
        customerLifetimeValue: 0.0,
        churnRate: 0.0,
        monthlySubscriptions: 0,
        paymentMethods: {},
      );
    }
  }

  /// Obtenir les métriques partenaires
  Future<PartnerMetrics> _getPartnerMetrics() async {
    try {
      // Récupérer tous les partenaires
      final partnersSnapshot = await _firestore.collection('partners').get();
      final totalPartners = partnersSnapshot.docs.length;

      // Partenaires actifs
      final activePartnersSnapshot = await _firestore
          .collection('partners')
          .where('status', isEqualTo: 'active')
          .get();
      final activePartners = activePartnersSnapshot.docs.length;

      // Nouveaux partenaires (30 derniers jours)
      final thirtyDaysAgo = DateTime.now().subtract(const Duration(days: 30));
      final newPartnersSnapshot = await _firestore
          .collection('partners')
          .where('createdAt', isGreaterThan: thirtyDaysAgo)
          .get();
      final newPartners = newPartnersSnapshot.docs.length;

      // Revenus générés par les partenaires
      double partnerRevenue = 0;
      final partnerBreakdown = <String, double>{};

      for (final doc in partnersSnapshot.docs) {
        final partnerData = doc.data() as Map<String, dynamic>?;
        if (partnerData == null) continue;
        final revenue = (partnerData['totalRevenue'] ?? 0).toDouble();
        partnerRevenue += revenue;
        partnerBreakdown[partnerData['name'] ?? 'Unknown'] = revenue;
      }

      // Taux de conversion partenaires
      final partnerApplicationsSnapshot = await _firestore
          .collection('partner_applications')
          .get();
      final totalApplications = partnerApplicationsSnapshot.docs.length;
      final conversionRate = totalApplications > 0
          ? (totalPartners / totalApplications) * 100
          : 0.0;

      return PartnerMetrics(
        totalPartners: totalPartners,
        activePartners: activePartners,
        newPartners: newPartners,
        partnerRevenue: partnerRevenue,
        partnerBreakdown: partnerBreakdown,
        conversionRate: conversionRate,
      );
    } catch (e) {
      AppLogger.error(
        'Erreur lors de la récupération des métriques partenaires',
        e,
      );
      return PartnerMetrics(
        totalPartners: 0,
        activePartners: 0,
        newPartners: 0,
        partnerRevenue: 0.0,
        partnerBreakdown: {},
        conversionRate: 0.0,
      );
    }
  }

  /// Obtenir les métriques de support client
  Future<SupportMetrics> _getSupportMetrics() async {
    try {
      final now = DateTime.now();
      final thirtyDaysAgo = now.subtract(const Duration(days: 30));

      // Tickets de support des 30 derniers jours
      final ticketsSnapshot = await _firestore
          .collection('support_tickets')
          .where('createdAt', isGreaterThan: thirtyDaysAgo)
          .get();

      final tickets = ticketsSnapshot.docs;
      final totalTickets = tickets.length;

      // Tickets par statut
      final ticketsByStatus = <String, int>{};
      final ticketsByPriority = <String, int>{};

      for (final doc in tickets) {
        final ticketData = doc.data() as Map<String, dynamic>?;
        if (ticketData == null) continue;
        final status = ticketData['status'] as String? ?? 'unknown';
        final priority = ticketData['priority'] as String? ?? 'medium';

        ticketsByStatus[status] = (ticketsByStatus[status] ?? 0) + 1;
        ticketsByPriority[priority] = (ticketsByPriority[priority] ?? 0) + 1;
      }

      // Tickets résolus
      final resolvedTickets = ticketsByStatus['resolved'] ?? 0;
      final resolutionRate = totalTickets > 0
          ? (resolvedTickets / totalTickets) * 100
          : 0.0;

      // Temps de réponse moyen (simulation)
      final averageResponseTime = _calculateAverageResponseTime(tickets);

      // Satisfaction client (simulation)
      final customerSatisfaction = _calculateCustomerSatisfaction(tickets);

      return SupportMetrics(
        totalTickets: totalTickets,
        ticketsByStatus: ticketsByStatus,
        ticketsByPriority: ticketsByPriority,
        resolutionRate: resolutionRate,
        averageResponseTime: averageResponseTime,
        customerSatisfaction: customerSatisfaction,
      );
    } catch (e) {
      AppLogger.error(
        'Erreur lors de la récupération des métriques de support',
        e,
      );
      return SupportMetrics(
        totalTickets: 0,
        ticketsByStatus: {},
        ticketsByPriority: {},
        resolutionRate: 0.0,
        averageResponseTime: 0.0,
        customerSatisfaction: 0.0,
      );
    }
  }

  /// Calculer le temps de réponse moyen
  double _calculateAverageResponseTime(List<QueryDocumentSnapshot> tickets) {
    if (tickets.isEmpty) return 0.0;

    double totalResponseTime = 0;
    int ticketsWithResponse = 0;

    for (final doc in tickets) {
      final ticketData = doc.data() as Map<String, dynamic>?;
      if (ticketData == null) continue;
      final createdAt = (ticketData['createdAt'] as Timestamp?)?.toDate();
      final firstResponseAt = (ticketData['firstResponseAt'] as Timestamp?)
          ?.toDate();

      if (createdAt != null && firstResponseAt != null) {
        totalResponseTime += firstResponseAt.difference(createdAt).inHours;
        ticketsWithResponse++;
      }
    }

    return ticketsWithResponse > 0
        ? totalResponseTime / ticketsWithResponse
        : 0.0;
  }

  /// Calculer la satisfaction client
  double _calculateCustomerSatisfaction(List<QueryDocumentSnapshot> tickets) {
    if (tickets.isEmpty) return 0.0;

    double totalSatisfaction = 0;
    int ticketsWithRating = 0;

    for (final doc in tickets) {
      final ticketData = doc.data() as Map<String, dynamic>?;
      if (ticketData == null) continue;
      final rating = ticketData['customerRating'] as int?;

      if (rating != null) {
        totalSatisfaction += rating;
        ticketsWithRating++;
      }
    }

    return ticketsWithRating > 0
        ? (totalSatisfaction / ticketsWithRating) * 20
        : 0.0; // Convertir en pourcentage
  }

  /// Obtenir les tendances temporelles pour les graphiques
  Future<Map<String, double>> getTimeSeriesData(String metric, int days) async {
    try {
      final Map<String, double> data = {};
      final now = DateTime.now();

      for (int i = days - 1; i >= 0; i--) {
        final date = now.subtract(Duration(days: i));
        final dateKey = DateFormat('yyyy-MM-dd').format(date);

        switch (metric) {
          case 'users':
            data[dateKey] = await _getDailyUsers(date);
            break;
          case 'transactions':
            data[dateKey] = await _getDailyTransactions(date);
            break;
          case 'revenue':
            data[dateKey] = await _getDailyRevenue(date);
            break;
          case 'esg_score':
            data[dateKey] = await _getDailyESGScores(date);
            break;
        }
      }

      return data;
    } catch (e) {
      AppLogger.error(
        'Erreur lors de la récupération des données temporelles',
        e,
      );
      return {};
    }
  }

  Future<double> _getDailyUsers(DateTime date) async {
    final startOfDay = DateTime(date.year, date.month, date.day);
    final endOfDay = startOfDay.add(const Duration(days: 1));

    final snapshot = await _firestore
        .collection('users')
        .where('createdAt', isGreaterThanOrEqualTo: startOfDay)
        .where('createdAt', isLessThan: endOfDay)
        .get();

    return snapshot.docs.length.toDouble();
  }

  Future<double> _getDailyTransactions(DateTime date) async {
    final startOfDay = DateTime(date.year, date.month, date.day);
    final endOfDay = startOfDay.add(const Duration(days: 1));

    // 1. Transactions bancaires
    final bankSnapshot = await _firestore
        .collection('transactions')
        .where('date', isGreaterThanOrEqualTo: startOfDay)
        .where('date', isLessThan: endOfDay)
        .get();

    final bankCount = bankSnapshot.docs.length;

    // 2. Transactions Mobile Money
    final usersSnapshot = await _firestore.collection('users').get();
    int mmCount = 0;

    for (final userDoc in usersSnapshot.docs) {
      final userId = userDoc.id;
      final mmSnapshot = await _firestore
          .collection('users')
          .doc(userId)
          .collection('mobileMoneyTransactions')
          .where('transactionDate', isGreaterThanOrEqualTo: startOfDay)
          .where('transactionDate', isLessThan: endOfDay)
          .get();

      mmCount += mmSnapshot.docs.length;
    }

    return (bankCount + mmCount).toDouble();
  }

  Future<double> _getDailyRevenue(DateTime date) async {
    final startOfDay = DateTime(date.year, date.month, date.day);
    final endOfDay = startOfDay.add(const Duration(days: 1));

    final snapshot = await _firestore
        .collection('payment_transactions')
        .where('status', isEqualTo: 'completed')
        .where('completedAt', isGreaterThanOrEqualTo: startOfDay)
        .where('completedAt', isLessThan: endOfDay)
        .get();

    double totalRevenue = 0;
    for (final doc in snapshot.docs) {
      final payment = PaymentTransaction.fromFirestore(doc);
      totalRevenue += payment.amount;
    }

    return totalRevenue;
  }

  Future<double> _getDailyESGScores(DateTime date) async {
    final startOfDay = DateTime(date.year, date.month, date.day);
    final endOfDay = startOfDay.add(const Duration(days: 1));

    final snapshot = await _firestore
        .collection('esg_scores')
        .where('lastCalculated', isGreaterThanOrEqualTo: startOfDay)
        .where('lastCalculated', isLessThan: endOfDay)
        .get();

    if (snapshot.docs.isEmpty) return 0.0;

    double totalScore = 0;
    for (final doc in snapshot.docs) {
      final score = ESGScore.fromFirestore(doc.data());
      totalScore += score.overallScore;
    }

    return totalScore / snapshot.docs.length;
  }

  /// Exporter les données en format CSV
  Future<String> exportDataToCSV(String dataType) async {
    try {
      switch (dataType) {
        case 'users':
          return await _exportUsersCSV();
        case 'transactions':
          return await _exportTransactionsCSV();
        case 'partners':
          return await _exportPartnersCSV();
        case 'support_tickets':
          return await _exportSupportTicketsCSV();
        default:
          throw Exception('Type de données non supporté: $dataType');
      }
    } catch (e) {
      AppLogger.error('Erreur lors de l\'export CSV', e);
      rethrow;
    }
  }

  Future<String> _exportUsersCSV() async {
    final snapshot = await _firestore.collection('users').get();
    final csv = <String>[];
    csv.add(
      'ID,Email,Nom,Date de création,Statut abonnement,Dernière connexion',
    );

    for (final doc in snapshot.docs) {
      final data = doc.data();
      csv.add(
        '${doc.id},${data['email']},${data['name']},${data['createdAt']},${data['subscription']['status']},${data['lastLogin']}',
      );
    }

    return csv.join('\n');
  }

  Future<String> _exportTransactionsCSV() async {
    final snapshot = await _firestore
        .collection('transactions')
        .limit(1000)
        .get();
    final csv = <String>[];
    csv.add('ID,Utilisateur,Montant,Catégorie,Type,Date');

    for (final doc in snapshot.docs) {
      final data = doc.data();
      csv.add(
        '${doc.id},${data['userId']},${data['amount']},${data['category']},${data['type']},${data['date']}',
      );
    }

    return csv.join('\n');
  }

  Future<String> _exportPartnersCSV() async {
    final snapshot = await _firestore.collection('partners').get();
    final csv = <String>[];
    csv.add('ID,Nom,Email,Statut,Date de création,Revenus totaux');

    for (final doc in snapshot.docs) {
      final data = doc.data();
      csv.add(
        '${doc.id},${data['name']},${data['email']},${data['status']},${data['createdAt']},${data['totalRevenue']}',
      );
    }

    return csv.join('\n');
  }

  Future<String> _exportSupportTicketsCSV() async {
    final snapshot = await _firestore
        .collection('support_tickets')
        .limit(1000)
        .get();
    final csv = <String>[];
    csv.add(
      'ID,Utilisateur,Sujet,Statut,Priorité,Date de création,Date de résolution',
    );

    for (final doc in snapshot.docs) {
      final data = doc.data();
      csv.add(
        '${doc.id},${data['userId']},${data['subject']},${data['status']},${data['priority']},${data['createdAt']},${data['resolvedAt']}',
      );
    }

    return csv.join('\n');
  }
}

// Classes de données pour les métriques admin

class AdminDashboardMetrics {
  final UserMetrics userMetrics;
  final TransactionMetrics transactionMetrics;
  final ESGMetrics esgMetrics;
  final RevenueMetrics revenueMetrics;
  final PartnerMetrics partnerMetrics;
  final SupportMetrics supportMetrics;
  final DateTime lastUpdated;

  AdminDashboardMetrics({
    required this.userMetrics,
    required this.transactionMetrics,
    required this.esgMetrics,
    required this.revenueMetrics,
    required this.partnerMetrics,
    required this.supportMetrics,
    required this.lastUpdated,
  });
}

class UserMetrics {
  final int totalUsers;
  final int activeUsers;
  final int newUsers;
  final int premiumUsers;
  final int trialUsers;
  final double conversionRate;
  final double retentionRate;

  UserMetrics({
    required this.totalUsers,
    required this.activeUsers,
    required this.newUsers,
    required this.premiumUsers,
    required this.trialUsers,
    required this.conversionRate,
    required this.retentionRate,
  });
}

class TransactionMetrics {
  final int totalTransactions;
  final double totalAmount;
  final double totalCarbonFootprint;
  final Map<String, int> categoryBreakdown;
  final double averageTransaction;
  final double averageCarbonPerTransaction;

  TransactionMetrics({
    required this.totalTransactions,
    required this.totalAmount,
    required this.totalCarbonFootprint,
    required this.categoryBreakdown,
    required this.averageTransaction,
    required this.averageCarbonPerTransaction,
  });
}

class ESGMetrics {
  final int totalESGUsers;
  final double averageESGScore;
  final double averageEnvironmentalScore;
  final double averageSocialScore;
  final double averageGovernanceScore;
  final double totalCarbonOffset;
  final Map<String, int> usersByGrade;

  ESGMetrics({
    required this.totalESGUsers,
    required this.averageESGScore,
    required this.averageEnvironmentalScore,
    required this.averageSocialScore,
    required this.averageGovernanceScore,
    required this.totalCarbonOffset,
    required this.usersByGrade,
  });
}

class RevenueMetrics {
  final double monthlyRevenue;
  final double monthlyRecurringRevenue;
  final double customerLifetimeValue;
  final double churnRate;
  final int monthlySubscriptions;
  final Map<String, int> paymentMethods;

  RevenueMetrics({
    required this.monthlyRevenue,
    required this.monthlyRecurringRevenue,
    required this.customerLifetimeValue,
    required this.churnRate,
    required this.monthlySubscriptions,
    required this.paymentMethods,
  });
}

class PartnerMetrics {
  final int totalPartners;
  final int activePartners;
  final int newPartners;
  final double partnerRevenue;
  final Map<String, double> partnerBreakdown;
  final double conversionRate;

  PartnerMetrics({
    required this.totalPartners,
    required this.activePartners,
    required this.newPartners,
    required this.partnerRevenue,
    required this.partnerBreakdown,
    required this.conversionRate,
  });
}

class SupportMetrics {
  final int totalTickets;
  final Map<String, int> ticketsByStatus;
  final Map<String, int> ticketsByPriority;
  final double resolutionRate;
  final double averageResponseTime;
  final double customerSatisfaction;

  SupportMetrics({
    required this.totalTickets,
    required this.ticketsByStatus,
    required this.ticketsByPriority,
    required this.resolutionRate,
    required this.averageResponseTime,
    required this.customerSatisfaction,
  });
}
