import 'package:fin_trace/core/utils/app_logger.dart';
import 'package:fin_trace/data/models/ai_insight_model.dart';
import 'package:fin_trace/data/services/api_client.dart';

/// Calls the protected FinTrace AI API. No provider credentials or financial
/// ledger are sent from Flutter: the backend derives the context from the
/// authenticated Firebase UID.
class AiAnalysisApiService {
  AiAnalysisApiService({ApiClient? client}) : _client = client ?? ApiClient();

  final ApiClient _client;

  Future<List<AIInsightModel>> generateBudgetInsights(String userId) async {
    final response = await _client.post(
      '/ai/budget',
      data: const <String, dynamic>{},
      options: await _client.authenticatedOptions(),
    );
    final responseData = response.data;
    if (responseData is! Map) return const [];
    final data = responseData['data'];
    if (data is! Map) return const [];
    return parseInsights(Map<String, dynamic>.from(data), userId);
  }

  Future<Map<String, dynamic>> generateEsgAnalysis() async {
    final response = await _client.post(
      '/ai/esg',
      data: const <String, dynamic>{},
      options: await _client.authenticatedOptions(),
    );
    if (response.data is! Map || response.data['data'] is! Map) return const {};
    return Map<String, dynamic>.from(response.data['data'] as Map);
  }

  static List<AIInsightModel> parseInsights(
    Map<String, dynamic> analysis,
    String userId,
  ) {
    final rawInsights = analysis['insights'];
    if (rawInsights is! List) return const [];

    final createdAt = DateTime.now();
    final parsed = <AIInsightModel>[];
    for (final raw in rawInsights) {
      if (raw is! Map) continue;
      final insight = Map<String, dynamic>.from(raw);
      final title = insight['title']?.toString().trim() ?? '';
      final description = insight['description']?.toString().trim() ?? '';
      if (title.isEmpty || description.isEmpty) continue;

      parsed.add(
        AIInsightModel(
          id: '',
          userId: userId,
          type: _insightType(insight['type']),
          priority: _priority(insight['priority']),
          title: title,
          description: description,
          data: insight['data'] is Map
              ? Map<String, dynamic>.from(insight['data'] as Map)
              : const <String, dynamic>{},
          actionableSteps: insight['actionableSteps'] is List
              ? (insight['actionableSteps'] as List)
                    .map((step) => step.toString().trim())
                    .where((step) => step.isNotEmpty)
                    .take(5)
                    .toList(growable: false)
              : const <String>[],
          potentialSavings: _asDouble(insight['potentialSavings']),
          createdAt: createdAt,
          isRead: false,
          isDismissed: false,
        ),
      );
    }
    return parsed;
  }

  static InsightType _insightType(Object? value) {
    return InsightType.values.firstWhere(
      (type) => type.name == value?.toString(),
      orElse: () => InsightType.recommendation,
    );
  }

  static InsightPriority _priority(Object? value) {
    return InsightPriority.values.firstWhere(
      (priority) => priority.name == value?.toString(),
      orElse: () => InsightPriority.medium,
    );
  }

  static double? _asDouble(Object? value) {
    if (value == null) return null;
    final number = value is num ? value.toDouble() : double.tryParse('$value');
    if (number == null || !number.isFinite || number < 0) return null;
    return number;
  }

  void logFallback(Object error) {
    AppLogger.warning(
      'Analyse IA distante indisponible; analyse locale utilisée: $error',
    );
  }
}
