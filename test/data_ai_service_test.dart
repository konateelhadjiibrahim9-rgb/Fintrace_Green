import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fin_trace/data/models/ai_insight_model.dart';
import 'package:fin_trace/data/models/transaction_model.dart';
import 'package:fin_trace/data/services/ai_service.dart';

TransactionModel _expense({
  required String id,
  required String category,
  required double amount,
}) {
  final now = Timestamp.now();
  return TransactionModel(
    id: id,
    userId: 'ai-test-user',
    title: category,
    description: 'Dépense de test',
    amount: amount,
    type: TransactionType.expense,
    category: category,
    date: now,
    createdAt: now,
  );
}

class _FaultyTransaction extends TransactionModel {
  _FaultyTransaction()
    : super(
        id: 'faulty',
        userId: 'ai-test-user',
        title: 'Dépense invalide',
        description: '',
        amount: 10,
        type: TransactionType.expense,
        category: 'Autre',
        date: Timestamp.now(),
        createdAt: Timestamp.now(),
      );

  @override
  String get category => throw StateError('Données de transaction invalides');
}

void main() {
  final service = AIService();

  test(
    'analyse les dépenses avec les modèles transactionnels actuels',
    () async {
      final insights = await service.generateInsights(
        userId: 'ai-test-user',
        transactions: [
          _expense(id: 'tx-1', category: 'Logement', amount: 100000),
          _expense(id: 'tx-2', category: 'Logement', amount: 50000),
          _expense(id: 'tx-3', category: 'Transport', amount: 10000),
        ],
        budgets: const {},
      );

      expect(
        insights.any((insight) => insight.type == InsightType.spending),
        isTrue,
      );
    },
  );

  test('retourne une liste vide sans transactions', () async {
    final insights = await service.generateInsights(
      userId: 'ai-test-user',
      transactions: const [],
      budgets: const {},
    );

    expect(insights, isEmpty);
  });

  test(
    'propage une erreur de calcul au lieu de la convertir en liste vide',
    () async {
      await expectLater(
        service.generateInsights(
          userId: 'ai-test-user',
          transactions: [_FaultyTransaction()],
          budgets: const {},
        ),
        throwsA(isA<StateError>()),
      );
    },
  );
}
