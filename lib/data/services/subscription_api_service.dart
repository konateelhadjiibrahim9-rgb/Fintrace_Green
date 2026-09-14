import 'package:dio/dio.dart';
import 'package:firebase_auth/firebase_auth.dart';

import 'api_client.dart';

/// Mutations d’abonnement autorisées uniquement par l’API authentifiée.
class SubscriptionApiService {
  SubscriptionApiService({ApiClient? apiClient, FirebaseAuth? auth})
      : _apiClient = apiClient ?? ApiClient(),
        _auth = auth ?? FirebaseAuth.instance;

  final ApiClient _apiClient;
  final FirebaseAuth _auth;

  Future<void> cancelCurrentSubscription() async {
    final user = _auth.currentUser;
    if (user == null) throw StateError('Une session est requise.');
    final token = await user.getIdToken(true);
    if (token == null || token.isEmpty) {
      throw StateError('Session d’authentification invalide.');
    }
    await _apiClient.post(
      '/subscriptions/me/cancel',
      options: Options(headers: {'Authorization': 'Bearer $token'}),
    );
  }
}
