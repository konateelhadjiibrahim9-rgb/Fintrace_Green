import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fin_trace/data/models/user_model.dart';
import 'package:fin_trace/data/repositories/auth_repository.dart';

// Provider pour AuthRepository
final authRepositoryProvider = Provider((ref) => AuthRepository());

// Provider pour l'état utilisateur actuel
final currentUserProvider =
    StateNotifierProvider<CurrentUserNotifier, UserModel?>((ref) {
      final authRepository = ref.watch(authRepositoryProvider);
      return CurrentUserNotifier(authRepository);
    });

class CurrentUserNotifier extends StateNotifier<UserModel?> {
  final AuthRepository _authRepository;

  CurrentUserNotifier(this._authRepository) : super(null);

  Future<void> getCurrentUser() async {
    try {
      final user = await _authRepository.getCurrentUser();
      state = user;
    } catch (e) {
      state = null;
    }
  }

  Future<UserModel> login(String email, String password) async {
    try {
      final user = await _authRepository.login(
        email: email,
        password: password,
      );
      state = user;
      return user;
    } catch (e) {
      state = null;
      rethrow;
    }
  }

  Future<UserModel> signup(
    String email,
    String password,
    String fullName,
  ) async {
    try {
      final user = await _authRepository.signup(
        email: email,
        password: password,
        fullName: fullName,
      );
      state = user;
      return user;
    } catch (e) {
      state = null;
      rethrow;
    }
  }

  Future<void> logout() async {
    try {
      await _authRepository.logout();
      state = null;
    } catch (e) {
      rethrow;
    }
  }

  Future<void> updateProfile(String fullName, String? phoneNumber) async {
    try {
      final user = await _authRepository.updateProfile(
        fullName: fullName,
        phoneNumber: phoneNumber,
      );
      state = user;
    } catch (e) {
      rethrow;
    }
  }
}
