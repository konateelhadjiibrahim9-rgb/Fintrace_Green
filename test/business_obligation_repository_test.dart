import 'package:dio/dio.dart';
import 'package:fin_trace/data/models/business_obligation_model.dart';
import 'package:fin_trace/data/repositories/business_ledger_repository.dart';
import 'package:fin_trace/data/services/api_client.dart';
import 'package:flutter_test/flutter_test.dart';

class FakeObligationsApiClient implements ApiClient {
  int responsePage = 2;
  int responseLimit = 25;
  String? requestedPath;
  Map<String, dynamic>? requestedQuery;

  @override
  void setAuthToken(String token) {}

  @override
  void removeAuthToken() {}

  @override
  Future<Options> authenticatedOptions() async => Options();

  @override
  Future<Response> get(
    String path, {
    Map<String, dynamic>? queryParameters,
    Options? options,
  }) async {
    requestedPath = path;
    requestedQuery = queryParameters;
    return Response(
      requestOptions: RequestOptions(path: path),
      statusCode: 200,
      data: {
        'success': true,
        'data': {
          'asOf': '2026-12-20',
          'currency': 'XOF',
          'documents': const [],
          'pagination': {
            'page': responsePage,
            'limit': responseLimit,
            'hasMore': true,
            'agingScope': 'page',
          },
          'aging': {
            'current': 0,
            'days1to30': 0,
            'days31to60': 0,
            'over60': 0,
            'undated': 0,
            'total': 0,
          },
        },
      },
    );
  }

  @override
  Future<Response> post(
    String path, {
    dynamic data,
    Map<String, dynamic>? queryParameters,
    Options? options,
  }) => throw UnimplementedError();

  @override
  Future<Response> put(
    String path, {
    dynamic data,
    Map<String, dynamic>? queryParameters,
    Options? options,
  }) => throw UnimplementedError();

  @override
  Future<Response> patch(
    String path, {
    dynamic data,
    Map<String, dynamic>? queryParameters,
    Options? options,
  }) => throw UnimplementedError();

  @override
  Future<Response> delete(
    String path, {
    dynamic data,
    Map<String, dynamic>? queryParameters,
    Options? options,
  }) => throw UnimplementedError();
}

void main() {
  test('requests and decodes the selected obligation page', () async {
    final api = FakeObligationsApiClient();
    final repository = BusinessLedgerRepository(apiClient: api);

    final page = await repository.getObligations(
      'business-a',
      BusinessObligationKind.receivable,
      page: 2,
      limit: 25,
    );

    expect(api.requestedPath, '/businesses/business-a/obligations/receivable');
    expect(api.requestedQuery, {'page': 2, 'limit': 25});
    expect(page.page, 2);
    expect(page.limit, 25);
    expect(page.hasMore, isTrue);
    expect(page.agingScope, 'page');
  });

  test('rejects mismatched response page and limit', () async {
    final api = FakeObligationsApiClient();
    final repository = BusinessLedgerRepository(apiClient: api);
    api.responsePage = 3;
    await expectLater(
      repository.getObligations(
        'business-a',
        BusinessObligationKind.payable,
        page: 2,
        limit: 25,
      ),
      throwsFormatException,
    );
    api.responsePage = 2;
    api.responseLimit = 50;
    await expectLater(
      repository.getObligations(
        'business-a',
        BusinessObligationKind.payable,
        page: 2,
        limit: 25,
      ),
      throwsFormatException,
    );
  });
}
