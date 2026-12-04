import 'package:fin_trace/data/models/ai_insight_model.dart';
import 'package:fin_trace/data/services/ai_analysis_api_service.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('AiAnalysisApiService.parseInsights', () {
    test(
      'maps the server allowlisted AI result into presentation insights',
      () {
        final insights = AiAnalysisApiService.parseInsights({
          'insights': [
            {
              'type': 'budget',
              'priority': 'high',
              'title': 'Transport',
              'description': 'Votre budget transport approche de sa limite.',
              'actionableSteps': ['Réduire les trajets non essentiels'],
              'potentialSavings': 12000,
              'data': {'category': 'Transport'},
            },
          ],
        }, 'alice');

        expect(insights, hasLength(1));
        expect(insights.single.userId, 'alice');
        expect(insights.single.type, InsightType.budget);
        expect(insights.single.priority, InsightPriority.high);
        expect(insights.single.potentialSavings, 12000);
      },
    );

    test('drops incomplete or malformed model output', () {
      final insights = AiAnalysisApiService.parseInsights({
        'insights': [
          {'title': '', 'description': 'Missing title'},
          {'title': 'Missing description'},
          'not-an-object',
        ],
      }, 'alice');

      expect(insights, isEmpty);
    });

    test('uses safe defaults for unknown enum values and invalid savings', () {
      final insights = AiAnalysisApiService.parseInsights({
        'insights': [
          {
            'type': 'unknown',
            'priority': 'unknown',
            'title': 'Conseil',
            'description': 'Description',
            'potentialSavings': -1,
          },
        ],
      }, 'alice');

      expect(insights.single.type, InsightType.recommendation);
      expect(insights.single.priority, InsightPriority.medium);
      expect(insights.single.potentialSavings, isNull);
    });
  });
}
