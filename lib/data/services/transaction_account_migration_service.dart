import 'package:dio/dio.dart';
import 'package:fin_trace/core/utils/app_logger.dart';
import 'package:fin_trace/data/repositories/account_repository.dart';
import 'package:fin_trace/data/services/api_client.dart';

class TransactionAccountMigrationService {
  static const String _migrationId = 'transactionAccountId_v1';

  final AccountRepository _accountRepository;
  final ApiClient _apiClient;

  TransactionAccountMigrationService({
    AccountRepository? accountRepository,
    ApiClient? apiClient,
  }) : _accountRepository = accountRepository ?? AccountRepository(),
       _apiClient = apiClient ?? ApiClient();

  Future<bool> migrateMissingAccountId({required String userId}) async {
    final defaultAccount = await _accountRepository.getDefaultAccount(userId);
    if (defaultAccount == null) {
      AppLogger.info('⚠️ Migration accountId ignorée: aucun compte par défaut');
      return false;
    }

    AppLogger.info('🔄 Migration accountId (backfill) démarrée');
    final authOptions = await _apiClient.authenticatedOptions();
    final response = await _apiClient.post(
      '/transactions/migrate-account-id',
      data: {'defaultAccountId': defaultAccount.id},
      options: Options(
        headers: {
          ...authOptions.headers ?? {},
          'Idempotency-Key': '$_migrationId-${defaultAccount.id}',
        },
      ),
    );
    final body = response.data;
    if (body is! Map || body['success'] != true || body['data'] is! Map) {
      throw StateError('Réponse de migration accountId invalide');
    }
    final result = Map<String, dynamic>.from(body['data'] as Map);
    final updatedCount = result['updatedCount'] ?? 0;
    AppLogger.info(
      '✅ Migration accountId terminée: $updatedCount transaction(s) mises à jour',
    );
    return result['done'] == true;
  }
}
