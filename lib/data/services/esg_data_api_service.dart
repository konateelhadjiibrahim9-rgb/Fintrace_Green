import 'dart:async';
import '../../core/utils/app_logger.dart';
import 'dart:math';
import 'package:intl/intl.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/esg_score_model.dart';

/// Service d'API de données ESG pour la monétisation
/// Fournit des endpoints API pour l'accès aux données ESG anonymisées
class ESGDataAPIService {
  static final ESGDataAPIService _instance = ESGDataAPIService._internal();
  factory ESGDataAPIService() => _instance;
  ESGDataAPIService._internal();

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  /// Clés API pour l'accès aux données
  final Map<String, APIKey> _apiKeys = {};

  /// Obtenir les données ESG agrégées par région
  Future<ESGRegionalData> getRegionalESGData(
    String apiKey,
    String region,
  ) async {
    try {
      // Valider la clé API
      final keyValidation = await _validateAPIKey(apiKey);
      if (!keyValidation.isValid) {
        throw APIException('Clé API invalide ou expirée', 401);
      }

      // Vérifier les quotas
      final quotaCheck = await _checkQuota(apiKey, 'regional_data');
      if (!quotaCheck.allowed) {
        throw APIException('Quota dépassé', 429);
      }

      // Récupérer les données régionales
      final regionalData = await _fetchRegionalData(region);

      // Logger l'utilisation
      await _logAPIUsage(apiKey, 'regional_data', region);

      return regionalData;
    } catch (e) {
      AppLogger.error(
        'Erreur lors de la récupération des données régionales ESG',
        e,
      );
      rethrow;
    }
  }

  /// Obtenir les tendances ESG temporelles
  Future<ESGTrendData> getESGTrends(
    String apiKey, {
    String? category,
    String? region,
    int days = 30,
  }) async {
    try {
      final keyValidation = await _validateAPIKey(apiKey);
      if (!keyValidation.isValid) {
        throw APIException('Clé API invalide ou expirée', 401);
      }

      final quotaCheck = await _checkQuota(apiKey, 'trends');
      if (!quotaCheck.allowed) {
        throw APIException('Quota dépassé', 429);
      }

      final trendData = await _fetchTrendData(category, region, days);
      await _logAPIUsage(apiKey, 'trends', '$category-$region-$days');

      return trendData;
    } catch (e) {
      AppLogger.error('Erreur lors de la récupération des tendances ESG', e);
      rethrow;
    }
  }

  /// Obtenir les benchmarks sectoriels
  Future<ESGSectorBenchmarks> getSectorBenchmarks(
    String apiKey,
    String sector,
  ) async {
    try {
      final keyValidation = await _validateAPIKey(apiKey);
      if (!keyValidation.isValid) {
        throw APIException('Clé API invalide ou expirée', 401);
      }

      final quotaCheck = await _checkQuota(apiKey, 'benchmarks');
      if (!quotaCheck.allowed) {
        throw APIException('Quota dépassé', 429);
      }

      final benchmarks = await _fetchSectorBenchmarks(sector);
      await _logAPIUsage(apiKey, 'benchmarks', sector);

      return benchmarks;
    } catch (e) {
      AppLogger.error(
        'Erreur lors de la récupération des benchmarks sectoriels',
        e,
      );
      rethrow;
    }
  }

  /// Obtenir les données de marché anonymisées
  Future<ESGMarketData> getMarketData(
    String apiKey, {
    String? category,
    String? timeframe,
  }) async {
    try {
      final keyValidation = await _validateAPIKey(apiKey);
      if (!keyValidation.isValid) {
        throw APIException('Clé API invalide ou expirée', 401);
      }

      final quotaCheck = await _checkQuota(apiKey, 'market_data');
      if (!quotaCheck.allowed) {
        throw APIException('Quota dépassé', 429);
      }

      final marketData = await _fetchMarketData(category, timeframe);
      await _logAPIUsage(apiKey, 'market_data', '$category-$timeframe');

      return marketData;
    } catch (e) {
      AppLogger.error(
        'Erreur lors de la récupération des données de marché',
        e,
      );
      rethrow;
    }
  }

  /// Créer une nouvelle clé API
  Future<APIKey> createAPIKey({
    required String organizationId,
    required String organizationName,
    required APIPlan plan,
    List<String> allowedEndpoints = const [],
    int? customQuota,
  }) async {
    try {
      final apiKey = APIKey(
        key: _generateAPIKey(),
        organizationId: organizationId,
        organizationName: organizationName,
        plan: plan,
        createdAt: DateTime.now(),
        expiresAt: DateTime.now().add(const Duration(days: 365)),
        isActive: true,
        allowedEndpoints: allowedEndpoints.isEmpty
            ? _getDefaultEndpoints(plan)
            : allowedEndpoints,
        quotaLimit: customQuota ?? _getDefaultQuota(plan),
        currentUsage: 0,
        lastUsed: null,
        metadata: {'created_by': 'system', 'version': '1.0'},
      );

      // Sauvegarder la clé API
      await _firestore
          .collection('api_keys')
          .doc(apiKey.key)
          .set(apiKey.toFirestore());

      _apiKeys[apiKey.key] = apiKey;

      AppLogger.info('Nouvelle clé API créée pour $organizationName');
      return apiKey;
    } catch (e) {
      AppLogger.error('Erreur lors de la création de la clé API', e);
      rethrow;
    }
  }

  /// Révoquer une clé API
  Future<void> revokeAPIKey(String apiKey) async {
    try {
      await _firestore.collection('api_keys').doc(apiKey).update({
        'isActive': false,
        'revokedAt': Timestamp.now(),
      });

      if (_apiKeys.containsKey(apiKey)) {
        final key = _apiKeys[apiKey]!;
        _apiKeys[apiKey] = key.copyWith(isActive: false);
      }

      AppLogger.info('Clé API révoquée: $apiKey');
    } catch (e) {
      AppLogger.error('Erreur lors de la révocation de la clé API', e);
      rethrow;
    }
  }

  /// Obtenir les statistiques d'utilisation d'une clé API
  Future<APIUsageStats> getAPIUsageStats(String apiKey) async {
    try {
      final usageSnapshot = await _firestore
          .collection('api_usage')
          .where('apiKey', isEqualTo: apiKey)
          .orderBy('timestamp', descending: true)
          .limit(1000)
          .get();

      final usage = usageSnapshot.docs
          .map((doc) => APIUsageLog.fromFirestore(doc.data()))
          .toList();

      return APIUsageStats(
        totalRequests: usage.length,
        requestsByEndpoint: _groupUsageByEndpoint(usage),
        requestsByDay: _groupUsageByDay(usage),
        topEndpoints: usage.map((u) => u.endpoint).fold<Map<String, int>>({}, (
          map,
          endpoint,
        ) {
          map[endpoint] = (map[endpoint] ?? 0) + 1;
          return map;
        }),
        averageResponseTime: _calculateAverageResponseTime(usage),
        errors: usage.where((u) => u.status >= 400).length,
      );
    } catch (e) {
      AppLogger.error(
        'Erreur lors de la récupération des statistiques d\'utilisation',
        e,
      );
      rethrow;
    }
  }

  // Méthodes privées

  Future<APIKeyValidation> _validateAPIKey(String apiKey) async {
    try {
      // Vérifier en cache d'abord
      if (_apiKeys.containsKey(apiKey)) {
        final key = _apiKeys[apiKey]!;
        return APIKeyValidation(
          isValid: key.isActive && key.expiresAt.isAfter(DateTime.now()),
          organizationId: key.organizationId,
          plan: key.plan,
          remainingQuota: key.quotaLimit - key.currentUsage,
        );
      }

      // Vérifier dans Firestore
      final doc = await _firestore.collection('api_keys').doc(apiKey).get();
      if (!doc.exists) {
        return const APIKeyValidation(isValid: false);
      }

      final key = APIKey.fromFirestore(doc.data()!);
      _apiKeys[apiKey] = key;

      return APIKeyValidation(
        isValid: key.isActive && key.expiresAt.isAfter(DateTime.now()),
        organizationId: key.organizationId,
        plan: key.plan,
        remainingQuota: key.quotaLimit - key.currentUsage,
      );
    } catch (e) {
      AppLogger.error('Erreur lors de la validation de la clé API', e);
      return const APIKeyValidation(isValid: false);
    }
  }

  Future<QuotaCheck> _checkQuota(String apiKey, String endpoint) async {
    try {
      final key = _apiKeys[apiKey];
      if (key == null) {
        return const QuotaCheck(allowed: false, reason: 'Clé API non trouvée');
      }

      if (key.currentUsage >= key.quotaLimit) {
        return const QuotaCheck(allowed: false, reason: 'Quota dépassé');
      }

      if (key.allowedEndpoints.isNotEmpty &&
          !key.allowedEndpoints.contains(endpoint)) {
        return const QuotaCheck(
          allowed: false,
          reason: 'Endpoint non autorisé',
        );
      }

      return const QuotaCheck(allowed: true);
    } catch (e) {
      AppLogger.error('Erreur lors de la vérification du quota', e);
      return const QuotaCheck(allowed: false, reason: 'Erreur de vérification');
    }
  }

  Future<void> _logAPIUsage(
    String apiKey,
    String endpoint,
    String parameters,
  ) async {
    try {
      final usageLog = APIUsageLog(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        apiKey: apiKey,
        endpoint: endpoint,
        parameters: parameters,
        timestamp: DateTime.now(),
        responseTime: Random().nextInt(1000) + 100, // Simulation
        status: 200, // Success
      );

      await _firestore.collection('api_usage').add(usageLog.toFirestore());

      // Mettre à jour le compteur d'utilisation
      if (_apiKeys.containsKey(apiKey)) {
        _apiKeys[apiKey]!.currentUsage++;
        _apiKeys[apiKey]!.lastUsed = DateTime.now();

        await _firestore.collection('api_keys').doc(apiKey).update({
          'currentUsage': _apiKeys[apiKey]!.currentUsage,
          'lastUsed': Timestamp.now(),
        });
      }
    } catch (e) {
      AppLogger.error('Erreur lors du logging de l\'utilisation API', e);
    }
  }

  Future<ESGRegionalData> _fetchRegionalData(String region) async {
    // Simuler la récupération des données régionales
    await Future.delayed(const Duration(milliseconds: 500));

    // Récupérer les scores ESG par région (anonymisés)
    final scoresSnapshot = await _firestore
        .collection('esg_scores')
        .where('region', isEqualTo: region)
        .limit(1000)
        .get();

    final scores = scoresSnapshot.docs
        .map((doc) => ESGScore.fromFirestore(doc.data()))
        .toList();

    if (scores.isEmpty) {
      // Retourner des données simulées pour la démo
      return ESGRegionalData(
        region: region,
        totalUsers: Random().nextInt(5000) + 1000,
        averageESGScore: Random().nextDouble() * 30 + 50,
        averageCarbonFootprint: Random().nextDouble() * 50 + 20,
        topCategories: ['transport', 'alimentation', 'services', 'shopping'],
        monthlyTrends: List.generate(12, (index) {
          return ESGMonthlyTrend(
            month: DateTime(2024, index + 1, 1),
            averageScore: Random().nextDouble() * 30 + 50,
            carbonFootprint: Random().nextDouble() * 50 + 20,
            userCount: Random().nextInt(500) + 100,
          );
        }),
        updatedAt: DateTime.now(),
      );
    }

    // Calculer les vraies statistiques
    final averageESGScore =
        scores.map((s) => s.overallScore).reduce((a, b) => a + b) /
        scores.length;

    final averageCarbonFootprint =
        scores.map((s) => s.totalCarbonFootprint).reduce((a, b) => a + b) /
        scores.length;

    return ESGRegionalData(
      region: region,
      totalUsers: scores.length,
      averageESGScore: averageESGScore,
      averageCarbonFootprint: averageCarbonFootprint,
      topCategories: _getTopCategories(scores),
      monthlyTrends: await _calculateMonthlyTrends(region),
      updatedAt: DateTime.now(),
    );
  }

  Future<ESGTrendData> _fetchTrendData(
    String? category,
    String? region,
    int days,
  ) async {
    await Future.delayed(const Duration(milliseconds: 300));

    // Simuler les données de tendances
    final startDate = DateTime.now().subtract(Duration(days: days));
    final trends = <ESGDailyTrend>[];

    for (int i = 0; i < days; i++) {
      final date = startDate.add(Duration(days: i));
      trends.add(
        ESGDailyTrend(
          date: date,
          averageESGScore: Random().nextDouble() * 30 + 50,
          carbonFootprint: Random().nextDouble() * 50 + 20,
          transactionCount: Random().nextInt(1000) + 500,
          userCount: Random().nextInt(200) + 50,
        ),
      );
    }

    return ESGTrendData(
      category: category,
      region: region,
      period: '$days jours',
      trends: trends,
      summary: ESGTrendSummary(
        averageScore:
            trends.map((t) => t.averageESGScore).reduce((a, b) => a + b) /
            trends.length,
        totalCarbonFootprint: trends
            .map((t) => t.carbonFootprint)
            .reduce((a, b) => a + b),
        totalTransactions: trends
            .map((t) => t.transactionCount)
            .reduce((a, b) => a + b),
        averageUsers:
            trends.map((t) => t.userCount).reduce((a, b) => a + b) /
            trends.length,
      ),
    );
  }

  Future<ESGSectorBenchmarks> _fetchSectorBenchmarks(String sector) async {
    await Future.delayed(const Duration(milliseconds: 400));

    return ESGSectorBenchmarks(
      sector: sector,
      overallAverage: Random().nextDouble() * 30 + 50,
      environmentalAverage: Random().nextDouble() * 30 + 40,
      socialAverage: Random().nextDouble() * 30 + 60,
      governanceAverage: Random().nextDouble() * 30 + 70,
      topPerformers: List.generate(5, (index) {
        return SectorPerformer(
          company: 'Entreprise ${index + 1}',
          score: Random().nextDouble() * 20 + 70,
          rank: index + 1,
        );
      }),
      industryAverages: {
        'Technologie': Random().nextDouble() * 30 + 55,
        'Finance': Random().nextDouble() * 30 + 60,
        'Énergie': Random().nextDouble() * 30 + 45,
        'Transport': Random().nextDouble() * 30 + 50,
        'Agriculture': Random().nextDouble() * 30 + 65,
      },
      updatedAt: DateTime.now(),
    );
  }

  Future<ESGMarketData> _fetchMarketData(
    String? category,
    String? timeframe,
  ) async {
    await Future.delayed(const Duration(milliseconds: 600));

    return ESGMarketData(
      category: category ?? 'all',
      timeframe: timeframe ?? 'monthly',
      totalMarketSize: Random().nextInt(1000000) + 500000,
      averageESGScore: Random().nextDouble() * 30 + 50,
      marketGrowth: Random().nextDouble() * 20 - 5, // -5% to +15%
      topRegions: ['Dakar', 'Thiès', 'Kaolack', 'Saint-Louis', 'Ziguinchor'],
      categoryBreakdown: {
        'transport': Random().nextDouble() * 30 + 20,
        'alimentation': Random().nextDouble() * 25 + 25,
        'services': Random().nextDouble() * 20 + 15,
        'shopping': Random().nextDouble() * 15 + 10,
        'energie': Random().nextDouble() * 10 + 5,
      },
      competitorAnalysis: List.generate(3, (index) {
        return CompetitorData(
          name: 'Concurrent ${index + 1}',
          marketShare: Random().nextDouble() * 20 + 5,
          esgScore: Random().nextDouble() * 30 + 45,
          strengths: ['Force ${index + 1}', 'Avantage ${index + 1}'],
        );
      }),
      updatedAt: DateTime.now(),
    );
  }

  List<String> _getTopCategories(List<ESGScore> scores) {
    final categoryCounts = <String, int>{};

    for (final score in scores) {
      for (final category in score.categoryBreakdown.keys) {
        categoryCounts[category] = (categoryCounts[category] ?? 0) + 1;
      }
    }

    final sortedEntries = categoryCounts.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    return sortedEntries.take(4).map((e) => e.key).toList();
  }

  Future<List<ESGMonthlyTrend>> _calculateMonthlyTrends(String region) async {
    final trends = <ESGMonthlyTrend>[];
    final now = DateTime.now();

    for (int i = 11; i >= 0; i--) {
      final month = DateTime(now.year, now.month - i, 1);
      trends.add(
        ESGMonthlyTrend(
          month: month,
          averageScore: Random().nextDouble() * 30 + 50,
          carbonFootprint: Random().nextDouble() * 50 + 20,
          userCount: Random().nextInt(500) + 100,
        ),
      );
    }

    return trends;
  }

  String _generateAPIKey() {
    const chars = 'ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789';
    final random = Random();
    return List.generate(
      32,
      (index) => chars[random.nextInt(chars.length)],
    ).join();
  }

  List<String> _getDefaultEndpoints(APIPlan plan) {
    switch (plan) {
      case APIPlan.free:
        return ['regional_data'];
      case APIPlan.basic:
        return ['regional_data', 'trends'];
      case APIPlan.pro:
        return ['regional_data', 'trends', 'benchmarks'];
      case APIPlan.enterprise:
        return ['regional_data', 'trends', 'benchmarks', 'market_data'];
    }
  }

  int _getDefaultQuota(APIPlan plan) {
    switch (plan) {
      case APIPlan.free:
        return 1000;
      case APIPlan.basic:
        return 10000;
      case APIPlan.pro:
        return 100000;
      case APIPlan.enterprise:
        return 1000000;
    }
  }

  Map<String, int> _groupUsageByEndpoint(List<APIUsageLog> usage) {
    final grouped = <String, int>{};
    for (final log in usage) {
      grouped[log.endpoint] = (grouped[log.endpoint] ?? 0) + 1;
    }
    return grouped;
  }

  Map<String, int> _groupUsageByDay(List<APIUsageLog> usage) {
    final grouped = <String, int>{};
    for (final log in usage) {
      final day = DateFormat('yyyy-MM-dd').format(log.timestamp);
      grouped[day] = (grouped[day] ?? 0) + 1;
    }
    return grouped;
  }

  double _calculateAverageResponseTime(List<APIUsageLog> usage) {
    if (usage.isEmpty) return 0.0;
    final total = usage.map((u) => u.responseTime).reduce((a, b) => a + b);
    return total / usage.length;
  }

  /// Endpoint HTTP pour l'API REST
  Future<Map<String, dynamic>> handleAPIRequest(
    String endpoint,
    String apiKey,
    Map<String, dynamic> parameters,
  ) async {
    try {
      switch (endpoint) {
        case 'regional_data':
          final data = await getRegionalESGData(
            apiKey,
            parameters['region'] ?? 'senegal',
          );
          return data.toJson();
        case 'trends':
          final data = await getESGTrends(
            apiKey,
            category: parameters['category'],
            region: parameters['region'],
            days: parameters['days'] ?? 30,
          );
          return data.toJson();
        case 'benchmarks':
          final data = await getSectorBenchmarks(
            apiKey,
            parameters['sector'] ?? 'technology',
          );
          return data.toJson();
        case 'market_data':
          final data = await getMarketData(
            apiKey,
            category: parameters['category'],
            timeframe: parameters['timeframe'],
          );
          return data.toJson();
        default:
          throw APIException('Endpoint non trouvé', 404);
      }
    } catch (e) {
      AppLogger.error('Erreur lors du traitement de la requête API', e);
      rethrow;
    }
  }
}

// Classes de données pour l'API ESG

class APIKey {
  final String key;
  final String organizationId;
  final String organizationName;
  final APIPlan plan;
  final DateTime createdAt;
  final DateTime expiresAt;
  final bool isActive;
  final List<String> allowedEndpoints;
  final int quotaLimit;
  int currentUsage;
  DateTime? lastUsed;
  final Map<String, dynamic> metadata;

  APIKey({
    required this.key,
    required this.organizationId,
    required this.organizationName,
    required this.plan,
    required this.createdAt,
    required this.expiresAt,
    required this.isActive,
    required this.allowedEndpoints,
    required this.quotaLimit,
    required this.currentUsage,
    this.lastUsed,
    required this.metadata,
  });

  Map<String, dynamic> toFirestore() {
    return {
      'key': key,
      'organizationId': organizationId,
      'organizationName': organizationName,
      'plan': plan.name,
      'createdAt': Timestamp.fromDate(createdAt),
      'expiresAt': Timestamp.fromDate(expiresAt),
      'isActive': isActive,
      'allowedEndpoints': allowedEndpoints,
      'quotaLimit': quotaLimit,
      'currentUsage': currentUsage,
      'lastUsed': lastUsed != null ? Timestamp.fromDate(lastUsed!) : null,
      'metadata': metadata,
    };
  }

  factory APIKey.fromFirestore(Map<String, dynamic> data) {
    return APIKey(
      key: data['key'],
      organizationId: data['organizationId'],
      organizationName: data['organizationName'],
      plan: APIPlan.values.byName(data['plan']),
      createdAt: (data['createdAt'] as Timestamp).toDate(),
      expiresAt: (data['expiresAt'] as Timestamp).toDate(),
      isActive: data['isActive'],
      allowedEndpoints: List<String>.from(data['allowedEndpoints'] ?? []),
      quotaLimit: data['quotaLimit'],
      currentUsage: data['currentUsage'],
      lastUsed: data['lastUsed'] != null
          ? (data['lastUsed'] as Timestamp).toDate()
          : null,
      metadata: Map<String, dynamic>.from(data['metadata'] ?? {}),
    );
  }

  APIKey copyWith({
    String? key,
    String? organizationId,
    String? organizationName,
    APIPlan? plan,
    DateTime? createdAt,
    DateTime? expiresAt,
    bool? isActive,
    List<String>? allowedEndpoints,
    int? quotaLimit,
    int? currentUsage,
    DateTime? lastUsed,
    Map<String, dynamic>? metadata,
  }) {
    return APIKey(
      key: key ?? this.key,
      organizationId: organizationId ?? this.organizationId,
      organizationName: organizationName ?? this.organizationName,
      plan: plan ?? this.plan,
      createdAt: createdAt ?? this.createdAt,
      expiresAt: expiresAt ?? this.expiresAt,
      isActive: isActive ?? this.isActive,
      allowedEndpoints: allowedEndpoints ?? this.allowedEndpoints,
      quotaLimit: quotaLimit ?? this.quotaLimit,
      currentUsage: currentUsage ?? this.currentUsage,
      lastUsed: lastUsed ?? this.lastUsed,
      metadata: metadata ?? this.metadata,
    );
  }
}

class APIKeyValidation {
  final bool isValid;
  final String? organizationId;
  final APIPlan? plan;
  final int? remainingQuota;

  const APIKeyValidation({
    required this.isValid,
    this.organizationId,
    this.plan,
    this.remainingQuota,
  });
}

class QuotaCheck {
  final bool allowed;
  final String? reason;

  const QuotaCheck({required this.allowed, this.reason});
}

class APIUsageLog {
  final String id;
  final String apiKey;
  final String endpoint;
  final String parameters;
  final DateTime timestamp;
  final int responseTime;
  final int status;

  APIUsageLog({
    required this.id,
    required this.apiKey,
    required this.endpoint,
    required this.parameters,
    required this.timestamp,
    required this.responseTime,
    required this.status,
  });

  Map<String, dynamic> toFirestore() {
    return {
      'apiKey': apiKey,
      'endpoint': endpoint,
      'parameters': parameters,
      'timestamp': Timestamp.fromDate(timestamp),
      'responseTime': responseTime,
      'status': status,
    };
  }

  factory APIUsageLog.fromFirestore(Map<String, dynamic> data) {
    return APIUsageLog(
      id: data['id'] ?? '',
      apiKey: data['apiKey'],
      endpoint: data['endpoint'],
      parameters: data['parameters'],
      timestamp: (data['timestamp'] as Timestamp).toDate(),
      responseTime: data['responseTime'],
      status: data['status'],
    );
  }
}

class APIUsageStats {
  final int totalRequests;
  final Map<String, int> requestsByEndpoint;
  final Map<String, int> requestsByDay;
  final Map<String, int> topEndpoints;
  final double averageResponseTime;
  final int errors;

  APIUsageStats({
    required this.totalRequests,
    required this.requestsByEndpoint,
    required this.requestsByDay,
    required this.topEndpoints,
    required this.averageResponseTime,
    required this.errors,
  });
}

class ESGRegionalData {
  final String region;
  final int totalUsers;
  final double averageESGScore;
  final double averageCarbonFootprint;
  final List<String> topCategories;
  final List<ESGMonthlyTrend> monthlyTrends;
  final DateTime updatedAt;

  ESGRegionalData({
    required this.region,
    required this.totalUsers,
    required this.averageESGScore,
    required this.averageCarbonFootprint,
    required this.topCategories,
    required this.monthlyTrends,
    required this.updatedAt,
  });

  Map<String, dynamic> toJson() {
    return {
      'region': region,
      'totalUsers': totalUsers,
      'averageESGScore': averageESGScore,
      'averageCarbonFootprint': averageCarbonFootprint,
      'topCategories': topCategories,
      'monthlyTrends': monthlyTrends.map((t) => t.toJson()).toList(),
      'updatedAt': updatedAt.toIso8601String(),
    };
  }
}

class ESGMonthlyTrend {
  final DateTime month;
  final double averageScore;
  final double carbonFootprint;
  final int userCount;

  ESGMonthlyTrend({
    required this.month,
    required this.averageScore,
    required this.carbonFootprint,
    required this.userCount,
  });

  Map<String, dynamic> toJson() {
    return {
      'month': month.toIso8601String(),
      'averageScore': averageScore,
      'carbonFootprint': carbonFootprint,
      'userCount': userCount,
    };
  }
}

class ESGTrendData {
  final String? category;
  final String? region;
  final String period;
  final List<ESGDailyTrend> trends;
  final ESGTrendSummary summary;

  ESGTrendData({
    this.category,
    this.region,
    required this.period,
    required this.trends,
    required this.summary,
  });

  Map<String, dynamic> toJson() {
    return {
      'category': category,
      'region': region,
      'period': period,
      'trends': trends.map((t) => t.toJson()).toList(),
      'summary': summary.toJson(),
    };
  }
}

class ESGDailyTrend {
  final DateTime date;
  final double averageESGScore;
  final double carbonFootprint;
  final int transactionCount;
  final int userCount;

  ESGDailyTrend({
    required this.date,
    required this.averageESGScore,
    required this.carbonFootprint,
    required this.transactionCount,
    required this.userCount,
  });

  Map<String, dynamic> toJson() {
    return {
      'date': date.toIso8601String(),
      'averageESGScore': averageESGScore,
      'carbonFootprint': carbonFootprint,
      'transactionCount': transactionCount,
      'userCount': userCount,
    };
  }
}

class ESGTrendSummary {
  final double averageScore;
  final double totalCarbonFootprint;
  final int totalTransactions;
  final double averageUsers;

  ESGTrendSummary({
    required this.averageScore,
    required this.totalCarbonFootprint,
    required this.totalTransactions,
    required this.averageUsers,
  });

  Map<String, dynamic> toJson() {
    return {
      'averageScore': averageScore,
      'totalCarbonFootprint': totalCarbonFootprint,
      'totalTransactions': totalTransactions,
      'averageUsers': averageUsers,
    };
  }
}

class ESGSectorBenchmarks {
  final String sector;
  final double overallAverage;
  final double environmentalAverage;
  final double socialAverage;
  final double governanceAverage;
  final List<SectorPerformer> topPerformers;
  final Map<String, double> industryAverages;
  final DateTime updatedAt;

  ESGSectorBenchmarks({
    required this.sector,
    required this.overallAverage,
    required this.environmentalAverage,
    required this.socialAverage,
    required this.governanceAverage,
    required this.topPerformers,
    required this.industryAverages,
    required this.updatedAt,
  });

  Map<String, dynamic> toJson() {
    return {
      'sector': sector,
      'overallAverage': overallAverage,
      'environmentalAverage': environmentalAverage,
      'socialAverage': socialAverage,
      'governanceAverage': governanceAverage,
      'topPerformers': topPerformers.map((p) => p.toJson()).toList(),
      'industryAverages': industryAverages,
      'updatedAt': updatedAt.toIso8601String(),
    };
  }
}

class SectorPerformer {
  final String company;
  final double score;
  final int rank;

  SectorPerformer({
    required this.company,
    required this.score,
    required this.rank,
  });

  Map<String, dynamic> toJson() {
    return {'company': company, 'score': score, 'rank': rank};
  }
}

class ESGMarketData {
  final String category;
  final String timeframe;
  final int totalMarketSize;
  final double averageESGScore;
  final double marketGrowth;
  final List<String> topRegions;
  final Map<String, double> categoryBreakdown;
  final List<CompetitorData> competitorAnalysis;
  final DateTime updatedAt;

  ESGMarketData({
    required this.category,
    required this.timeframe,
    required this.totalMarketSize,
    required this.averageESGScore,
    required this.marketGrowth,
    required this.topRegions,
    required this.categoryBreakdown,
    required this.competitorAnalysis,
    required this.updatedAt,
  });

  Map<String, dynamic> toJson() {
    return {
      'category': category,
      'timeframe': timeframe,
      'totalMarketSize': totalMarketSize,
      'averageESGScore': averageESGScore,
      'marketGrowth': marketGrowth,
      'topRegions': topRegions,
      'categoryBreakdown': categoryBreakdown,
      'competitorAnalysis': competitorAnalysis.map((c) => c.toJson()).toList(),
      'updatedAt': updatedAt.toIso8601String(),
    };
  }
}

class CompetitorData {
  final String name;
  final double marketShare;
  final double esgScore;
  final List<String> strengths;

  CompetitorData({
    required this.name,
    required this.marketShare,
    required this.esgScore,
    required this.strengths,
  });

  Map<String, dynamic> toJson() {
    return {
      'name': name,
      'marketShare': marketShare,
      'esgScore': esgScore,
      'strengths': strengths,
    };
  }
}

enum APIPlan { free, basic, pro, enterprise }

class APIException implements Exception {
  final String message;
  final int statusCode;

  APIException(this.message, this.statusCode);

  @override
  String toString() => 'APIException: $message (Status: $statusCode)';
}
