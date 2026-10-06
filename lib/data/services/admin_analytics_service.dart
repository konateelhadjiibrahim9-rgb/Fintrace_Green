import 'package:dio/dio.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../../core/utils/app_logger.dart';
import 'api_client.dart';

/// Client des statistiques d'administration.
/// Les collections globales restent privées dans Firestore : cette classe ne
/// lit que les agrégats de l'API après contrôle serveur du rôle.
class AdminAnalyticsService {
  AdminAnalyticsService({ApiClient? apiClient, FirebaseAuth? auth})
    : _apiClient = apiClient ?? ApiClient(),
      _auth = auth ?? FirebaseAuth.instance;

  final ApiClient _apiClient;
  final FirebaseAuth _auth;

  Future<AdminDashboardMetrics> getDashboardMetrics() async {
    final response = await _apiClient.get(
      '/analytics/dashboard',
      options: await _authorizedOptions(),
    );
    return AdminAnalyticsMapper.dashboard(_dataMap(response));
  }

  Future<Map<String, List<double>>> getTimeSeriesData(
    String metric,
    int days,
  ) async {
    final response = await _apiClient.get(
      '/analytics/timeseries',
      queryParameters: {'metric': metric, 'days': days},
      options: await _authorizedOptions(),
    );
    return AdminAnalyticsMapper.timeSeries(_dataList(response));
  }

  /// A raw client-side admin export would bypass server-side authorization.
  /// Re-enable this only with a dedicated, audited backend export endpoint.
  Future<String> exportDataToCSV(String dataType) => Future.error(
    StateError(
      'Export administratif indisponible tant qu’un endpoint sécurisé n’est pas disponible.',
    ),
  );

  Future<Options> _authorizedOptions() async {
    final user = _auth.currentUser;
    if (user == null)
      throw StateError('Une session administrateur est requise.');
    final token = await user.getIdToken(true);
    if (token == null || token.isEmpty) {
      throw StateError('Impossible de renouveler la session administrateur.');
    }
    return Options(headers: {'Authorization': 'Bearer $token'});
  }

  Map<String, dynamic> _dataMap(Response<dynamic> response) {
    final body = response.data;
    if (body is Map && body['success'] == true && body['data'] is Map) {
      return Map<String, dynamic>.from(body['data'] as Map);
    }
    AppLogger.error('Réponse analytics invalide: ${response.statusCode}');
    throw StateError('Réponse analytics invalide.');
  }

  List<dynamic> _dataList(Response<dynamic> response) {
    final body = response.data;
    if (body is Map && body['success'] == true && body['data'] is List) {
      return List<dynamic>.from(body['data'] as List);
    }
    throw StateError('Série temporelle analytics invalide.');
  }
}

class AdminAnalyticsMapper {
  static AdminDashboardMetrics dashboard(Map<String, dynamic> data) {
    final users = _map(data['users']);
    final transactions = _map(data['transactions']);
    final subscriptions = _map(data['subscriptions']);
    final esg = _map(data['esg']);
    final partners = _map(data['partners']);
    final support = _map(data['support']);
    final transactionCount = _int(transactions['total']);
    final transactionVolume =
        _number(transactions['totalIncome']) +
        _number(transactions['totalExpense']) +
        _number(transactions['totalTransfers']);

    return AdminDashboardMetrics(
      userMetrics: UserMetrics(
        totalUsers: _int(users['total']),
        activeUsers: _int(users['active']),
        newUsers: _int(users['newThisMonth']),
        premiumUsers: _int(users['premium']),
        trialUsers: _int(users['trial']),
        conversionRate: _number(users['conversionRate']),
        retentionRate: _number(users['retentionRate']),
      ),
      transactionMetrics: TransactionMetrics(
        totalTransactions: transactionCount,
        totalAmount: transactionVolume,
        totalCarbonFootprint: 0,
        categoryBreakdown: _intMap(transactions['categoryBreakdown']),
        averageTransaction: transactionCount == 0
            ? 0
            : transactionVolume / transactionCount,
        averageCarbonPerTransaction: 0,
      ),
      esgMetrics: ESGMetrics(
        totalESGUsers: _int(esg['totalUsers']),
        averageESGScore: _number(esg['averageScore']),
        averageEnvironmentalScore: _number(esg['averageEnvironmentalScore']),
        averageSocialScore: _number(esg['averageSocialScore']),
        averageGovernanceScore: _number(esg['averageGovernanceScore']),
        totalCarbonOffset: _number(esg['totalCarbonOffset']),
        usersByGrade: _intMap(esg['usersByGrade']),
      ),
      revenueMetrics: RevenueMetrics(
        // This is the estimated recurring value from subscriptions, not a payment.
        monthlyRevenue: _number(subscriptions['revenue']),
        monthlyRecurringRevenue: _number(subscriptions['revenue']),
        customerLifetimeValue: _int(users['premium']) == 0
            ? 0
            : _number(subscriptions['revenue']) / _int(users['premium']),
        churnRate: 0,
        monthlySubscriptions: _int(subscriptions['active']),
        paymentMethods: const {},
      ),
      partnerMetrics: PartnerMetrics(
        totalPartners: _int(partners['total']),
        activePartners: _int(partners['active']),
        newPartners: _int(partners['newThisMonth']),
        partnerRevenue: _number(partners['revenue']),
        partnerBreakdown: const {},
        conversionRate: _number(partners['conversionRate']),
      ),
      supportMetrics: SupportMetrics(
        totalTickets: _int(support['total']),
        ticketsByStatus: _intMap(support['ticketsByStatus']),
        ticketsByPriority: _intMap(support['ticketsByPriority']),
        resolutionRate: _number(support['resolutionRate']),
        averageResponseTime: _number(support['averageResponseTime']),
        customerSatisfaction: _number(support['customerSatisfaction']),
      ),
      lastUpdated:
          DateTime.tryParse('${data['generatedAt']}') ?? DateTime.now(),
    );
  }

  static Map<String, List<double>> timeSeries(List<dynamic> values) {
    final result = <String, List<double>>{};
    for (final item in values) {
      if (item is Map && item['date'] is String) {
        result[item['date'] as String] = [_number(item['value'])];
      }
    }
    return result;
  }

  static Map<String, dynamic> _map(Object? value) => value is Map
      ? Map<String, dynamic>.from(value)
      : const <String, dynamic>{};
  static int _int(Object? value) => _number(value).round();
  static double _number(Object? value) =>
      value is num ? value.toDouble() : double.tryParse('$value') ?? 0;
  static Map<String, int> _intMap(Object? value) => value is Map
      ? value.map((key, item) => MapEntry('$key', _int(item)))
      : const {};
}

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
  final int totalUsers, activeUsers, newUsers, premiumUsers, trialUsers;
  final double conversionRate, retentionRate;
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
  final double totalAmount,
      totalCarbonFootprint,
      averageTransaction,
      averageCarbonPerTransaction;
  final Map<String, int> categoryBreakdown;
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
  final double averageESGScore,
      averageEnvironmentalScore,
      averageSocialScore,
      averageGovernanceScore,
      totalCarbonOffset;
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
  final double monthlyRevenue,
      monthlyRecurringRevenue,
      customerLifetimeValue,
      churnRate;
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
  final int totalPartners, activePartners, newPartners;
  final double partnerRevenue, conversionRate;
  final Map<String, double> partnerBreakdown;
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
  final Map<String, int> ticketsByStatus, ticketsByPriority;
  final double resolutionRate, averageResponseTime, customerSatisfaction;
  SupportMetrics({
    required this.totalTickets,
    required this.ticketsByStatus,
    required this.ticketsByPriority,
    required this.resolutionRate,
    required this.averageResponseTime,
    required this.customerSatisfaction,
  });
}
