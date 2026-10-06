import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:dio/dio.dart';
import 'package:fin_trace/core/utils/app_logger.dart';
import 'package:fin_trace/data/models/account_model.dart';
import 'package:fin_trace/data/services/api_client.dart';

class AccountRepository {
  final FirebaseFirestore _firestore;
  final ApiClient _apiClient = ApiClient();

  AccountRepository({FirebaseFirestore? firestore})
    : _firestore = firestore ?? FirebaseFirestore.instance;

  Future<Options> _authorizedOptions() => _apiClient.authenticatedOptions();

  Map<String, dynamic> _responseData(Response<dynamic> response) {
    final body = response.data;
    if (body is Map && body['success'] == true && body['data'] is Map) {
      return Map<String, dynamic>.from(body['data'] as Map);
    }
    throw StateError('Réponse compte backend invalide.');
  }

  // Create account
  Future<AccountModel> createAccount(AccountModel account) async {
    try {
      if (!account.initialBalance.isFinite || account.initialBalance < 0) {
        throw ArgumentError.value(
          account.initialBalance,
          'initialBalance',
          'Le solde initial doit être positif ou nul',
        );
      }
      final accountId = account.id.trim().isEmpty
          ? 'account-${DateTime.now().microsecondsSinceEpoch}'
          : account.id;
      final isMobileMoney = account.type.trim().toUpperCase() == 'MOBILE_MONEY';
      final requestData = <String, dynamic>{
        'id': accountId,
        'name': account.name,
        'type': account.type,
        'initialBalance': account.initialBalance,
        'currency': account.currency,
        'bankName': account.bankName,
        'accountNumber': account.accountNumber,
        'isDefault': account.isDefault,
        'color': account.color,
        'icon': account.icon,
      };
      if (isMobileMoney) {
        requestData.addAll({
          'provider': account.provider,
          'phoneNumber': account.phoneNumber,
        });
      }
      final response = await _apiClient.post(
        '/accounts/me',
        data: requestData,
        options: Options(
          headers: {
            ...(await _authorizedOptions()).headers ?? {},
            'Idempotency-Key': 'account-create-$accountId',
          },
        ),
      );
      return AccountModel.fromJson(_responseData(response));
    } catch (e) {
      AppLogger.error('Error creating account', e, StackTrace.current);
      rethrow;
    }
  }

  // Get all accounts for user
  Future<List<AccountModel>> getAccountsByUserId(String userId) async {
    try {
      final querySnapshot = await _firestore
          .collection('users')
          .doc(userId)
          .collection('accounts')
          .orderBy('createdAt', descending: true)
          .get();

      final accounts = querySnapshot.docs
          .map((doc) => AccountModel.fromJson({...doc.data(), 'id': doc.id}))
          .toList();

      // Sort by isDefault first (default accounts first), then by createdAt
      accounts.sort((a, b) {
        if (a.isDefault != b.isDefault) {
          return a.isDefault ? -1 : 1;
        }
        return b.createdAt.compareTo(a.createdAt);
      });

      return accounts;
    } catch (e) {
      AppLogger.error('Error fetching accounts', e, StackTrace.current);
      rethrow;
    }
  }

  // Get single account
  Future<AccountModel?> getAccountById(String userId, String accountId) async {
    try {
      final doc = await _firestore
          .collection('users')
          .doc(userId)
          .collection('accounts')
          .doc(accountId)
          .get();
      if (doc.exists) {
        return AccountModel.fromJson({...doc.data()!, 'id': doc.id});
      }
      return null;
    } catch (e) {
      AppLogger.error('Error fetching account', e, StackTrace.current);
      rethrow;
    }
  }

  // Update account
  Future<AccountModel> updateAccount(AccountModel account) async {
    try {
      final response = await _apiClient.put(
        '/accounts/me/${account.id}',
        data: {
          'name': account.name,
          'type': account.type,
          'currency': account.currency,
          'bankName': account.bankName,
          'accountNumber': account.accountNumber,
          'isDefault': account.isDefault,
          'color': account.color,
          'icon': account.icon,
        },
        options: Options(
          headers: {
            ...(await _authorizedOptions()).headers ?? {},
            'Idempotency-Key':
                'account-update-${account.id}-${account.updatedAt.microsecondsSinceEpoch}',
          },
        ),
      );
      return AccountModel.fromJson(_responseData(response));
    } catch (e) {
      AppLogger.error('Error updating account', e, StackTrace.current);
      rethrow;
    }
  }

  // Delete account
  Future<void> deleteAccount(String userId, String accountId) async {
    try {
      await _apiClient.delete(
        '/accounts/me/$accountId',
        options: Options(
          headers: {
            ...(await _authorizedOptions()).headers ?? {},
            'Idempotency-Key': 'account-delete-$userId-$accountId',
          },
        ),
      );
    } catch (e) {
      AppLogger.error('Error deleting account', e, StackTrace.current);
      rethrow;
    }
  }

  // Stream accounts for user
  Stream<List<AccountModel>> streamAccountsByUserId(String userId) {
    return _firestore
        .collection('users')
        .doc(userId)
        .collection('accounts')
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snapshot) {
          final accounts = snapshot.docs
              .map(
                (doc) => AccountModel.fromJson({...doc.data(), 'id': doc.id}),
              )
              .toList();

          // Sort by isDefault first (default accounts first), then by createdAt
          accounts.sort((a, b) {
            if (a.isDefault != b.isDefault) {
              return a.isDefault ? -1 : 1;
            }
            return b.createdAt.compareTo(a.createdAt);
          });

          return accounts;
        });
  }

  // Update balance
  Future<void> updateBalance(
    String userId,
    String accountId,
    double newBalance,
  ) async {
    throw UnsupportedError(
      'Le solde est géré exclusivement par les transactions du registre financier.',
    );
  }

  // Get default account
  Future<AccountModel?> getDefaultAccount(String userId) async {
    try {
      final querySnapshot = await _firestore
          .collection('users')
          .doc(userId)
          .collection('accounts')
          .where('isDefault', isEqualTo: true)
          .limit(1)
          .get();

      if (querySnapshot.docs.isNotEmpty) {
        final doc = querySnapshot.docs.first;
        return AccountModel.fromJson({...doc.data(), 'id': doc.id});
      }
      return null;
    } catch (e) {
      AppLogger.error('Error fetching default account', e, StackTrace.current);
      rethrow;
    }
  }

  // Set default account
  Future<void> setDefaultAccount(String userId, String accountId) async {
    try {
      await _apiClient.put(
        '/accounts/me/$accountId',
        data: {'isDefault': true},
        options: Options(
          headers: {
            ...(await _authorizedOptions()).headers ?? {},
            'Idempotency-Key': 'account-default-$userId-$accountId',
          },
        ),
      );
    } catch (e) {
      AppLogger.error('Error setting default account', e, StackTrace.current);
      rethrow;
    }
  }
}
