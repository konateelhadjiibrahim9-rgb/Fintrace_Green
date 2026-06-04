import 'package:dio/dio.dart';
import 'package:fin_trace/core/utils/app_logger.dart';
import 'package:fin_trace/data/models/mobile_money_provider.dart';

class MobileMoneyApiService {
  final Dio _dio = Dio();

  // Mode simulation pour les tests (à désactiver en production)
  static const bool _simulationMode = true;

  Future<String?> authenticate({
    required MobileMoneyProvider provider,
    required String phoneNumber,
    required String pin,
  }) async {
    // Mode simulation pour les tests
    if (_simulationMode) {
      await Future.delayed(const Duration(seconds: 1)); // Simuler délai réseau

      // Valider le format du numéro et PIN
      if (phoneNumber.isEmpty || pin.length != 4) {
        AppLogger.warning('Validation échouée: numéro ou PIN invalide');
        return null;
      }

      // Générer un token simulé
      final token =
          'sim_token_${provider.code}_${DateTime.now().millisecondsSinceEpoch}';
      AppLogger.info(
        '🔧 [SIMULATION] Authentification réussie pour ${provider.displayName}',
      );
      return token;
    }

    // Mode production (APIs réelles)
    try {
      final endpoint = _getAuthEndpoint(provider);

      final response = await _dio.post(
        endpoint,
        data: {'phoneNumber': phoneNumber, 'pin': pin},
        options: Options(headers: {'Content-Type': 'application/json'}),
      );

      if (response.statusCode == 200 && response.data['token'] != null) {
        AppLogger.info('Authentification réussie pour ${provider.displayName}');
        return response.data['token'] as String;
      }

      AppLogger.warning('Échec authentification: ${response.statusCode}');
      return null;
    } catch (e, st) {
      AppLogger.error('Erreur authentification Mobile Money', e, st);
      return null;
    }
  }

  Future<List<Map<String, dynamic>>> fetchTransactions({
    required MobileMoneyProvider provider,
    required String token,
    required String phoneNumber,
    DateTime? startDate,
    DateTime? endDate,
    int limit = 100,
  }) async {
    // Mode simulation pour les tests
    if (_simulationMode) {
      await Future.delayed(const Duration(seconds: 1));

      // Retourner une liste vide - les transactions doivent être ajoutées manuellement
      AppLogger.info(
        '🔧 [SIMULATION] Aucune transaction générée automatiquement - mode manuel activé',
      );
      return [];
    }

    // Mode production (APIs réelles)
    try {
      final endpoint = _getTransactionsEndpoint(provider);

      final response = await _dio.get(
        endpoint,
        queryParameters: {
          'phoneNumber': phoneNumber,
          'startDate': startDate?.toIso8601String(),
          'endDate': endDate?.toIso8601String(),
          'limit': limit,
        },
        options: Options(
          headers: {
            'Authorization': 'Bearer $token',
            'Content-Type': 'application/json',
          },
        ),
      );

      if (response.statusCode == 200 && response.data['transactions'] != null) {
        final transactions = (response.data['transactions'] as List)
            .cast<Map<String, dynamic>>();

        AppLogger.info(
          'Récupéré ${transactions.length} transactions de ${provider.displayName}',
        );
        return transactions;
      }

      AppLogger.warning(
        'Échec récupération transactions: ${response.statusCode}',
      );
      return [];
    } catch (e, st) {
      AppLogger.error('Erreur récupération transactions Mobile Money', e, st);
      return [];
    }
  }

  Future<double?> getBalance({
    required MobileMoneyProvider provider,
    required String token,
    required String phoneNumber,
  }) async {
    // Mode simulation pour les tests
    if (_simulationMode) {
      await Future.delayed(const Duration(milliseconds: 500));

      // Générer un solde simulé aléatoire
      final balance =
          50000.0 + (DateTime.now().millisecondsSinceEpoch % 100000);
      AppLogger.info('🔧 [SIMULATION] Solde simulé: $balance FCFA');
      return balance;
    }

    // Mode production (APIs réelles)
    try {
      final endpoint = _getBalanceEndpoint(provider);

      final response = await _dio.get(
        endpoint,
        queryParameters: {'phoneNumber': phoneNumber},
        options: Options(
          headers: {
            'Authorization': 'Bearer $token',
            'Content-Type': 'application/json',
          },
        ),
      );

      if (response.statusCode == 200 && response.data['balance'] != null) {
        final balance = (response.data['balance'] as num).toDouble();
        AppLogger.info('Solde récupéré: $balance ${provider.displayName}');
        return balance;
      }

      return null;
    } catch (e, st) {
      AppLogger.error('Erreur récupération solde Mobile Money', e, st);
      return null;
    }
  }

  String _getAuthEndpoint(MobileMoneyProvider provider) {
    switch (provider) {
      case MobileMoneyProvider.orangeMoney:
        return 'https://api.orange.com/orange-money-webpay/ci/v1/auth';
      case MobileMoneyProvider.moovMoney:
        return 'https://api.moov-africa.ci/v1/auth';
      case MobileMoneyProvider.mtnMoney:
        return 'https://api.mtn.ci/collection/v1/auth';
      case MobileMoneyProvider.wave:
        return 'https://api.wave.com/v1/auth';
      case MobileMoneyProvider.airtelMoney:
        return 'https://api.airtel.ci/merchant/v1/auth';
    }
  }

  String _getTransactionsEndpoint(MobileMoneyProvider provider) {
    switch (provider) {
      case MobileMoneyProvider.orangeMoney:
        return 'https://api.orange.com/orange-money-webpay/ci/v1/transactions';
      case MobileMoneyProvider.moovMoney:
        return 'https://api.moov-africa.ci/v1/transactions';
      case MobileMoneyProvider.mtnMoney:
        return 'https://api.mtn.ci/collection/v1/transactions';
      case MobileMoneyProvider.wave:
        return 'https://api.wave.com/v1/transactions';
      case MobileMoneyProvider.airtelMoney:
        return 'https://api.airtel.ci/merchant/v1/transactions';
    }
  }

  String _getBalanceEndpoint(MobileMoneyProvider provider) {
    switch (provider) {
      case MobileMoneyProvider.orangeMoney:
        return 'https://api.orange.com/orange-money-webpay/ci/v1/balance';
      case MobileMoneyProvider.moovMoney:
        return 'https://api.moov-africa.ci/v1/balance';
      case MobileMoneyProvider.mtnMoney:
        return 'https://api.mtn.ci/collection/v1/balance';
      case MobileMoneyProvider.wave:
        return 'https://api.wave.com/v1/balance';
      case MobileMoneyProvider.airtelMoney:
        return 'https://api.airtel.ci/merchant/v1/balance';
    }
  }

  /// Initier un paiement Mobile Money
  Future<Map<String, dynamic>> initiatePayment({
    required MobileMoneyProvider provider,
    required String phoneNumber,
    required double amount,
    required String currency,
    required String description,
    String? otp,
  }) async {
    if (_simulationMode) {
      await Future.delayed(const Duration(seconds: 2));

      final transactionId =
          'txn_${provider.code}_${DateTime.now().millisecondsSinceEpoch}';

      AppLogger.info(
        '🔧 [SIMULATION] Paiement initié: $amount $currency vers $phoneNumber',
      );

      return {
        'success': true,
        'transactionId': transactionId,
        'status': 'pending',
        'requiresOTP': otp == null,
        'message': 'Veuillez confirmer avec le code OTP reçu par SMS',
      };
    }

    try {
      final response = await _dio.post(
        _getPaymentEndpoint(provider),
        data: {
          'amount': amount,
          'currency': currency,
          'phoneNumber': phoneNumber,
          'description': description,
          'otp': otp,
        },
        options: Options(
          headers: {
            'Authorization': 'Bearer ${await _getAuthToken(provider)}',
            'Content-Type': 'application/json',
          },
        ),
      );

      return response.data;
    } catch (e) {
      AppLogger.error('Erreur lors de l\'initiation du paiement', e);
      throw Exception('Échec de l\'initiation du paiement: $e');
    }
  }

  /// Confirmer un paiement avec OTP
  Future<Map<String, dynamic>> confirmPayment({
    required MobileMoneyProvider provider,
    required String transactionId,
    required String otp,
  }) async {
    if (_simulationMode) {
      await Future.delayed(const Duration(seconds: 1));

      AppLogger.info('🔧 [SIMULATION] Paiement confirmé: $transactionId');

      return {
        'success': true,
        'transactionId': transactionId,
        'status': 'completed',
        'message': 'Paiement effectué avec succès',
      };
    }

    try {
      final response = await _dio.post(
        '${_getPaymentEndpoint(provider)}/confirm',
        data: {'transactionId': transactionId, 'otp': otp},
        options: Options(
          headers: {
            'Authorization': 'Bearer ${await _getAuthToken(provider)}',
            'Content-Type': 'application/json',
          },
        ),
      );

      return response.data;
    } catch (e) {
      AppLogger.error('Erreur lors de la confirmation du paiement', e);
      throw Exception('Échec de la confirmation du paiement: $e');
    }
  }

  /// Vérifier le statut d'une transaction
  Future<Map<String, dynamic>> checkPaymentStatus({
    required MobileMoneyProvider provider,
    required String transactionId,
  }) async {
    if (_simulationMode) {
      await Future.delayed(const Duration(milliseconds: 500));

      // Simuler différents statuts
      final random = DateTime.now().millisecondsSinceEpoch % 3;
      String status;
      switch (random) {
        case 0:
          status = 'pending';
          break;
        case 1:
          status = 'completed';
          break;
        default:
          status = 'failed';
      }

      AppLogger.info(
        '🔧 [SIMULATION] Statut vérifié: $transactionId -> $status',
      );

      return {
        'success': true,
        'transactionId': transactionId,
        'status': status,
        'message': 'Statut de la transaction: $status',
      };
    }

    try {
      final response = await _dio.get(
        '${_getPaymentEndpoint(provider)}/status/$transactionId',
        options: Options(
          headers: {'Authorization': 'Bearer ${await _getAuthToken(provider)}'},
        ),
      );

      return response.data;
    } catch (e) {
      AppLogger.error('Erreur lors de la vérification du statut', e);
      throw Exception('Échec de la vérification du statut: $e');
    }
  }

  String _getPaymentEndpoint(MobileMoneyProvider provider) {
    switch (provider) {
      case MobileMoneyProvider.orangeMoney:
        return 'https://api.orange.com/orange-money-webpay/ci/v1/payments';
      case MobileMoneyProvider.moovMoney:
        return 'https://api.moov-africa.ci/v1/payments';
      case MobileMoneyProvider.mtnMoney:
        return 'https://api.mtn.ci/collection/v1/payments';
      case MobileMoneyProvider.wave:
        return 'https://api.wave.com/v1/payments';
      case MobileMoneyProvider.airtelMoney:
        return 'https://api.airtel.ci/merchant/v1/payments';
    }
  }

  Future<String> _getAuthToken(MobileMoneyProvider provider) async {
    // En mode réel, implémenter l'authentification OAuth2
    return 'sim_auth_token_${provider.code}';
  }
}
