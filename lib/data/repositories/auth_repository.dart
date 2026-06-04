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
    try {
      final response = await _apiClient.post(
        '/auth/login',
        data: {'email': email, 'password': password},
      );

      final data = response.data;
      final user = UserModel.fromJson(data['user']);
      final token = data['token'];

      // Sauvegarder les données
      await _storageService.saveToken(token);
      await _storageService.saveUserId(user.id);
      await _storageService.saveUserEmail(user.email);
      await _storageService.saveUserName(user.fullName);

      // Définir le token dans le client API
      _apiClient.setAuthToken(token);

      return user;
    } on DioException catch (e) {
      throw _handleError(e);
    }
  }

  // Signup
  Future<UserModel> signup({
    required String email,
    required String password,
    required String fullName,
  }) async {
    try {
      final response = await _apiClient.post(
        '/auth/signup',
        data: {'email': email, 'password': password, 'fullName': fullName},
      );

      final data = response.data;
      final user = UserModel.fromJson(data['user']);
      final token = data['token'];

      // Sauvegarder les données
      await _storageService.saveToken(token);
      await _storageService.saveUserId(user.id);
      await _storageService.saveUserEmail(user.email);
      await _storageService.saveUserName(user.fullName);

      // Définir le token dans le client API
      _apiClient.setAuthToken(token);

      return user;
    } on DioException catch (e) {
      throw _handleError(e);
    }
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
      return UserModel.fromJson(response.data);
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
      return UserModel.fromJson(response.data);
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
