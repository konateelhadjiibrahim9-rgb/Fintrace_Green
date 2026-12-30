import 'package:fin_trace/data/models/business_obligation_model.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  Map<String, dynamic> response({String? agingScope = 'page'}) => {
    'asOf': '2026-12-20T00:00:00.000Z',
    'currency': 'XOF',
    'documents': [
      {
        'id': 'bill-1',
        'kind': 'payable',
        'counterpartyName': 'Fournisseur A',
        'reference': 'FAC-01',
        'initialAmount': 50000,
        'openAmount': 25000,
        'dueDate': '2026-12-30',
        'currency': 'XOF',
        'status': 'open',
        'createdAt': '2026-12-01T00:00:00.000Z',
        'updatedAt': '2026-12-02T00:00:00.000Z',
      },
    ],
    'pagination': {
      'page': 2,
      'limit': 50,
      'hasMore': true,
      if (agingScope != null) 'agingScope': agingScope,
    },
    'aging': {
      'current': 10000,
      'days1to30': 5000,
      'days31to60': 3000,
      'over60': 2000,
      'undated': 5000,
      'total': 25000,
    },
  };

  test('decodes the backend page and its page-scoped aging', () {
    final page = BusinessObligationPage.fromJson(
      response(),
      BusinessObligationKind.payable,
    );

    expect(page.page, 2);
    expect(page.hasMore, isTrue);
    expect(page.agingScope, 'page');
    expect(page.documents.single.openAmount, 25000);
    expect(page.documents.single.kind, BusinessObligationKind.payable);
    expect(page.aging.over60, 2000);
  });

  test('rejects a missing or unexpected aging scope', () {
    expect(
      () => BusinessObligationPage.fromJson(
        response(agingScope: null),
        BusinessObligationKind.payable,
      ),
      throwsFormatException,
    );
    expect(
      () => BusinessObligationPage.fromJson(
        response(agingScope: 'global'),
        BusinessObligationKind.payable,
      ),
      throwsFormatException,
    );
  });

  test('rejects non-XOF response currency', () {
    final payload = response()..['currency'] = 'USD';

    expect(
      () => BusinessObligationPage.fromJson(
        payload,
        BusinessObligationKind.payable,
      ),
      throwsFormatException,
    );
  });

  test('rejects zero pagination page and limit', () {
    final zeroPage = response()..['pagination']['page'] = 0;
    final zeroLimit = response()..['pagination']['limit'] = 0;

    expect(
      () => BusinessObligationPage.fromJson(
        zeroPage,
        BusinessObligationKind.payable,
      ),
      throwsFormatException,
    );
    expect(
      () => BusinessObligationPage.fromJson(
        zeroLimit,
        BusinessObligationKind.payable,
      ),
      throwsFormatException,
    );
  });

  test('rejects a response limit above the backend maximum', () {
    final overLimit = response()..['pagination']['limit'] = 101;

    expect(
      () => BusinessObligationPage.fromJson(
        overLimit,
        BusinessObligationKind.payable,
      ),
      throwsFormatException,
    );
  });

  test('rejects invalid dates and preserves absent optional dates', () {
    for (final invalid in ['2026-02-30', 'not-a-date', '', 123]) {
      final data = response();
      (data['documents'] as List).first['dueDate'] = invalid;
      expect(
        () => BusinessObligationPage.fromJson(
          data,
          BusinessObligationKind.payable,
        ),
        throwsFormatException,
      );
    }
    final data = response();
    final document =
        Map<String, dynamic>.from((data['documents'] as List).first as Map)
          ..['dueDate'] = null
          ..['createdAt'] = null;
    final withNullDates = {
      ...data,
      'documents': [document],
    };
    final page = BusinessObligationPage.fromJson(
      withNullDates,
      BusinessObligationKind.payable,
    );
    expect(page.documents.single.dueDate, isNull);
    expect(page.documents.single.createdAt, isNull);
  });
}
