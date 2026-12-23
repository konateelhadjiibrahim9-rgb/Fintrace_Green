import 'package:dio/dio.dart';
import '../models/user_model.dart';
import '../services/api_client.dart';
import '../services/local_storage_service.dart';

class AuthRepository {
  final ApiClient _apiClient = ApiClient();
  final LocalStorageService _storageService = LocalStorageService();

  // Login
  Future<UserModel> login({
    required String email,
    required String password,
  }) async {
    throw UnsupportedError(
      'Utilisez FirebaseAuthNotifier pour la connexion. '
      'Le flux API par mot de passe a été retiré pour des raisons de sécurité.',
    );
  }

  // Signup
  Future<UserModel> signup({
    required String email,
    required String password,
    required String fullName,
  }) async {
    throw UnsupportedError(
      'Utilisez FirebaseAuthNotifier pour l’inscription. '
      'Le flux API par mot de passe a été retiré pour des raisons de sécurité.',
    );
  }

  // Logout
  Future<void> logout() async {
    try {
      await _apiClient.post('/auth/logout');
      await _storageService.clearAll();
      _apiClient.removeAuthToken();
    } on DioException catch (e) {
      throw _handleError(e);
    }
  }

  // Get current user
  Future<UserModel> getCurrentUser() async {
    try {
      final response = await _apiClient.get('/auth/me');
      return UserModel.fromJson(response.data['data'] as Map<String, dynamic>);
    } on DioException catch (e) {
      throw _handleError(e);
    }
  }

  // Update profile
  Future<UserModel> updateProfile({
    required String fullName,
    String? phoneNumber,
  }) async {
    try {
      final response = await _apiClient.put(
        '/auth/profile',
        data: {'fullName': fullName, 'phoneNumber': phoneNumber},
      );
      return UserModel.fromJson(response.data['data'] as Map<String, dynamic>);
    } on DioException catch (e) {
      throw _handleError(e);
    }
  }

  Exception _handleError(DioException error) {
    String message = 'Une erreur est survenue';

    if (error.response != null) {
      message = error.response?.data['message'] ?? message;
    }

    return Exception(message);
  }
}
