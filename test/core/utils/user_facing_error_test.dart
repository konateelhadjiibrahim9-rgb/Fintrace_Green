import 'package:dio/dio.dart';
import 'package:fin_trace/core/utils/user_facing_error.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('extracts the backend nested error message from Dio responses', () {
    final error = DioException(
      requestOptions: RequestOptions(path: '/savings-goals'),
      response: Response<dynamic>(
        requestOptions: RequestOptions(path: '/savings-goals'),
        statusCode: 409,
        data: {
          'success': false,
          'error': {
            'code': 'SAVINGS_GOAL_NOT_EMPTY',
            'message':
                'Supprimez les contributions avant de supprimer cet objectif',
          },
        },
      ),
      type: DioExceptionType.badResponse,
    );

    expect(
      userFacingErrorMessage(error),
      'Supprimez les contributions avant de supprimer cet objectif',
    );
  });

  test('uses a readable fallback for an error without a backend response', () {
    final error = DioException(
      requestOptions: RequestOptions(path: '/budgets'),
      type: DioExceptionType.connectionError,
    );

    expect(
      userFacingErrorMessage(error),
      'Connexion au serveur impossible. Vérifiez votre réseau puis réessayez.',
    );
  });
}
