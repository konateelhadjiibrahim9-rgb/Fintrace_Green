import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:fin_trace/data/repositories/user_preferences_repository.dart';
import 'package:fin_trace/data/models/user_preferences_model.dart';
import 'package:fin_trace/presentation/providers/firebase_auth_provider.dart';

// Get SharedPreferences
final sharedPreferencesProvider = FutureProvider<SharedPreferences>((
  ref,
) async {
  return SharedPreferences.getInstance();
});

// User preferences repository provider
final userPreferencesRepositoryProvider =
    FutureProvider<UserPreferencesRepository>((ref) async {
      final prefs = await ref.watch(sharedPreferencesProvider.future);
      return UserPreferencesRepository(prefs);
    });

// Current user preferences
final userPreferencesProvider = FutureProvider<UserPreferences>((ref) async {
  final auth = ref.watch(firebaseAuthProvider);
  final repo = await ref.watch(userPreferencesRepositoryProvider.future);

  final user = auth.asData?.value;
  if (user == null) return UserPreferences.empty('');

  var prefs = repo.getPreferences();

  // Si aucune préférence sauvegardée, en créer une nouvelle
  if (prefs == null) {
    prefs = UserPreferences.empty(user.uid);
    await repo.savePreferences(prefs);
  }

  return prefs;
});

// User preferences notifier for updates (use watch userPreferencesProvider for initial state)
final userPreferencesNotifierProvider =
    StateNotifierProvider<
      _UserPreferencesNotifier,
      AsyncValue<UserPreferences>
    >((ref) {
      final initialPrefs = ref.watch(userPreferencesProvider);
      return _UserPreferencesNotifier(ref, initialPrefs);
    });

class _UserPreferencesNotifier
    extends StateNotifier<AsyncValue<UserPreferences>> {
  final Ref ref;

  _UserPreferencesNotifier(this.ref, AsyncValue<UserPreferences> initialState)
    : super(initialState);

  Future<void> updateLanguage(String language) async {
    try {
      final repo = await ref.read(userPreferencesRepositoryProvider.future);
      await repo.updateLanguage(language);

      final current = state.asData?.value ?? UserPreferences.empty('');
      state = AsyncValue.data(
        current.copyWith(language: language, updatedAt: DateTime.now()),
      );
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }

  Future<void> updateCurrency(String currency) async {
    try {
      final repo = await ref.read(userPreferencesRepositoryProvider.future);
      await repo.updateCurrency(currency);

      final current = state.asData?.value ?? UserPreferences.empty('');
      state = AsyncValue.data(
        current.copyWith(currency: currency, updatedAt: DateTime.now()),
      );
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }

  Future<void> toggleNotifications(bool enabled) async {
    try {
      final repo = await ref.read(userPreferencesRepositoryProvider.future);
      await repo.toggleNotifications(enabled);

      final current = state.asData?.value ?? UserPreferences.empty('');
      state = AsyncValue.data(
        current.copyWith(
          enableNotifications: enabled,
          updatedAt: DateTime.now(),
        ),
      );
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }
}

// Getters that watch the StateNotifier for real-time updates
final languageProvider = Provider<String>((ref) {
  final prefs = ref.watch(userPreferencesNotifierProvider);
  return prefs.asData?.value.language ?? 'fr';
});

final currencyProvider = Provider<String>((ref) {
  final prefs = ref.watch(userPreferencesNotifierProvider);
  return prefs.asData?.value.currency ?? 'XOF';
});

final notificationsEnabledProvider = Provider<bool>((ref) {
  final prefs = ref.watch(userPreferencesNotifierProvider);
  return prefs.asData?.value.enableNotifications ?? true;
});
