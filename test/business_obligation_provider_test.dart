import 'dart:async';

import 'package:fin_trace/data/models/business_obligation_model.dart';
import 'package:fin_trace/data/repositories/business_ledger_repository.dart';
import 'package:fin_trace/presentation/providers/business_ledger_provider.dart';
import 'package:fin_trace/presentation/screens/businesses/business_ledger_screen.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

class RecordingLedgerRepository extends BusinessLedgerRepository {
  final requests = <(String, BusinessObligationKind, int)>[];
  var failNext = false;

  @override
  Future<BusinessObligationPage> getObligations(
    String businessId,
    BusinessObligationKind kind, {
    int page = 1,
    int limit = 50,
  }) async {
    requests.add((businessId, kind, page));
    if (failNext) {
      failNext = false;
      throw StateError('erreur synthétique');
    }
    return BusinessObligationPage(
      documents: const [],
      page: page,
      limit: limit,
      hasMore: page == 1,
      agingScope: 'page',
      aging: const BusinessObligationAging(
        current: 0,
        days1to30: 0,
        days31to60: 0,
        over60: 0,
        undated: 0,
        total: 0,
      ),
      currency: 'XOF',
      asOf: DateTime.utc(2026, 12, 20),
    );
  }
}

void main() {
  late RecordingLedgerRepository repository;
  late ProviderContainer container;

  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    dotenv.testLoad(
      fileInput: 'API_BASE_URL=https://example.test\nAPI_TIMEOUT=30',
    );
  });

  setUp(() {
    repository = RecordingLedgerRepository();
    container = ProviderContainer(
      overrides: [
        businessLedgerRepositoryProvider.overrideWithValue(repository),
      ],
    );
  });

  tearDown(() => container.dispose());

  test('requests the selected business, obligation kind, and page', () async {
    final first = await container.read(
      businessObligationsProvider((
        'business-a',
        BusinessObligationKind.payable,
        1,
      )).future,
    );
    final second = await container.read(
      businessObligationsProvider((
        'business-a',
        BusinessObligationKind.receivable,
        2,
      )).future,
    );
    final otherBusiness = await container.read(
      businessObligationsProvider((
        'business-b',
        BusinessObligationKind.payable,
        1,
      )).future,
    );

    expect(first.page, 1);
    expect(first.hasMore, isTrue);
    expect(second.page, 2);
    expect(second.hasMore, isFalse);
    expect(otherBusiness.page, 1);
    expect(repository.requests, [
      ('business-a', BusinessObligationKind.payable, 1),
      ('business-a', BusinessObligationKind.receivable, 2),
      ('business-b', BusinessObligationKind.payable, 1),
    ]);
  });

  test('provider can retry a failed page without changing its query', () async {
    const query = ('business-a', BusinessObligationKind.payable, 2);
    repository.failNext = true;

    await expectLater(
      container.read(businessObligationsProvider(query).future),
      throwsA(isA<StateError>()),
    );
    container.invalidate(businessObligationsProvider(query));
    final result = await container.read(
      businessObligationsProvider(query).future,
    );

    expect(result.page, 2);
    expect(repository.requests, [query, query]);
  });

  test('repository rejects page and limit values outside API bounds', () async {
    final repository = BusinessLedgerRepository();

    await expectLater(
      repository.getObligations(
        'business-a',
        BusinessObligationKind.payable,
        page: 0,
      ),
      throwsArgumentError,
    );
    await expectLater(
      repository.getObligations(
        'business-a',
        BusinessObligationKind.payable,
        limit: 0,
      ),
      throwsArgumentError,
    );
    await expectLater(
      repository.getObligations(
        'business-a',
        BusinessObligationKind.payable,
        limit: 101,
      ),
      throwsArgumentError,
    );
  });

  testWidgets(
    'obligations tab changes kind, pages, and refreshes an empty list',
    (tester) async {
      tester.view.physicalSize = const Size(1200, 1600);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final requests = <(String, BusinessObligationKind, int)>[];

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            businessCashboxesProvider.overrideWith(
              (ref, businessId) async => [],
            ),
            businessObligationsProvider.overrideWith((ref, query) async {
              requests.add(query);
              return BusinessObligationPage(
                documents: const [],
                page: query.$3,
                limit: 50,
                hasMore: query.$3 == 1,
                agingScope: 'page',
                aging: const BusinessObligationAging(
                  current: 0,
                  days1to30: 0,
                  days31to60: 0,
                  over60: 0,
                  undated: 0,
                  total: 0,
                ),
                currency: 'XOF',
                asOf: DateTime.utc(2026, 12, 20),
              );
            }),
          ],
          child: const MaterialApp(
            home: BusinessLedgerScreen(
              businessId: 'business-a',
              businessName: 'Entreprise test',
              role: 'owner',
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Obligations'));
      await tester.pumpAndSettle();

      expect(find.text('Échéancier de cette page'), findsOneWidget);
      expect(find.text('Aucune obligation sur cette page.'), findsOneWidget);
      await tester.tap(find.text('Suivante'));
      await tester.pumpAndSettle();
      expect(find.text('Page 2'), findsOneWidget);
      await tester.tap(find.text('Précédente'));
      await tester.pumpAndSettle();
      expect(find.text('Page 1'), findsOneWidget);
      await tester.tap(find.text('Suivante'));
      await tester.pumpAndSettle();
      expect(find.text('Page 2'), findsOneWidget);
      await tester.tap(find.text('Créances'));
      await tester.pumpAndSettle();
      expect(find.text('Page 1'), findsOneWidget);
      expect(
        requests,
        containsAll([
          ('business-a', BusinessObligationKind.payable, 1),
          ('business-a', BusinessObligationKind.payable, 2),
          ('business-a', BusinessObligationKind.receivable, 1),
        ]),
      );

      final beforeRefresh = requests.length;
      await tester.drag(find.byType(ListView).last, const Offset(0, 500));
      await tester.pumpAndSettle();
      expect(requests.length, greaterThan(beforeRefresh));
    },
  );

  testWidgets('obligations tab displays loading, error, and retry result', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1200, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final pending = Completer<BusinessObligationPage>();
    var attempts = 0;
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          businessCashboxesProvider.overrideWith((ref, businessId) async => []),
          businessObligationsProvider.overrideWith((ref, query) {
            attempts++;
            if (attempts == 1) return pending.future;
            return Future.value(
              BusinessObligationPage(
                documents: const [],
                page: query.$3,
                limit: 50,
                hasMore: false,
                agingScope: 'page',
                aging: const BusinessObligationAging(
                  current: 0,
                  days1to30: 0,
                  days31to60: 0,
                  over60: 0,
                  undated: 0,
                  total: 0,
                ),
                currency: 'XOF',
                asOf: DateTime.utc(2026, 12, 20),
              ),
            );
          }),
        ],
        child: const MaterialApp(
          home: BusinessLedgerScreen(
            businessId: 'business-a',
            businessName: 'Entreprise test',
            role: 'owner',
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.tap(find.text('Obligations'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(attempts, 1);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);

    pending.completeError(StateError('erreur synthétique'));
    await tester.pumpAndSettle();
    expect(find.textContaining('erreur synthétique'), findsOneWidget);

    await tester.tap(find.text('Réessayer'));
    await tester.pumpAndSettle();
    expect(find.text('Aucune obligation sur cette page.'), findsOneWidget);
    expect(attempts, 2);
  });

  test('a mutation revision refreshes only pages for its business', () async {
    const a1 = ('business-a', BusinessObligationKind.payable, 1);
    const a2 = ('business-a', BusinessObligationKind.receivable, 2);
    const b1 = ('business-b', BusinessObligationKind.payable, 1);
    final subscriptions = [a1, a2, b1]
        .map(
          (query) =>
              container.listen(businessObligationsProvider(query), (_, __) {}),
        )
        .toList();
    for (final query in [a1, a2, b1]) {
      await container.read(businessObligationsProvider(query).future);
    }
    repository.requests.clear();
    container
        .read(businessObligationsRevisionProvider('business-a').notifier)
        .state++;
    for (final query in [a1, a2, b1]) {
      await container.read(businessObligationsProvider(query).future);
    }
    expect(repository.requests, unorderedEquals([a1, a2]));
    for (final subscription in subscriptions) {
      subscription.close();
    }
  });

  testWidgets('filled obligations switch kinds, paginate and await refresh', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1200, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final refresh = Completer<BusinessObligationPage>();
    var calls = 0;
    BusinessObligationPage result(
      (String, BusinessObligationKind, int) query,
    ) => BusinessObligationPage(
      documents: [
        BusinessObligation(
          id: 'doc',
          kind: query.$2,
          counterpartyName: '${query.$2.name} page ${query.$3}',
          reference: null,
          initialAmount: 100,
          openAmount: 100,
          dueDate: null,
          currency: 'XOF',
          createdAt: null,
        ),
      ],
      page: query.$3,
      limit: 50,
      hasMore: query.$3 == 1,
      agingScope: 'page',
      aging: const BusinessObligationAging(
        current: 100,
        days1to30: 0,
        days31to60: 0,
        over60: 0,
        undated: 0,
        total: 100,
      ),
      currency: 'XOF',
      asOf: DateTime.utc(2026, 12, 20),
    );
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          businessCashboxesProvider.overrideWith((ref, id) async => []),
          businessObligationsProvider.overrideWith((ref, query) {
            calls++;
            return calls == 2 ? refresh.future : Future.value(result(query));
          }),
        ],
        child: const MaterialApp(
          home: BusinessLedgerScreen(
            businessId: 'business-a',
            businessName: 'Entreprise test',
            role: 'owner',
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Obligations'));
    await tester.pumpAndSettle();
    expect(find.text('payable page 1'), findsOneWidget);
    var completed = false;
    final shown = tester
        .state<RefreshIndicatorState>(find.byType(RefreshIndicator))
        .show()
        .then((_) => completed = true);
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(calls, 2);
    expect(completed, isFalse);
    refresh.complete(result(('business-a', BusinessObligationKind.payable, 1)));
    await tester.pumpAndSettle();
    await shown;
    expect(completed, isTrue);
    await tester.tap(find.text('Suivante'));
    await tester.pumpAndSettle();
    expect(find.text('payable page 2'), findsOneWidget);
    expect(
      tester
          .widget<OutlinedButton>(
            find.widgetWithText(OutlinedButton, 'Suivante'),
          )
          .onPressed,
      isNull,
    );
    await tester.tap(find.text('Créances'));
    await tester.pumpAndSettle();
    expect(find.text('receivable page 1'), findsOneWidget);
  });
}
