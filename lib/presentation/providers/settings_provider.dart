import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:fin_trace/data/models/settings_model.dart';
import 'package:fin_trace/data/repositories/firebase_settings_repository.dart';

final firebaseSettingsRepositoryProvider =
    FutureProvider<FirebaseSettingsRepository>((ref) async {
      final firestore = FirebaseFirestore.instance;
      final prefs = await SharedPreferences.getInstance();
      return FirebaseSettingsRepository(firestore: firestore, prefs: prefs);
    });

final userSettingsProvider = FutureProvider<SettingsModel>((ref) async {
  final auth = FirebaseAuth.instance;
  final repositoryFuture = ref.watch(firebaseSettingsRepositoryProvider.future);

  final user = auth.currentUser;
  if (user == null) return SettingsModel(userId: '');

  final repository = await repositoryFuture;
  return await repository.getSettings(user.uid);
});

final userSettingsStreamProvider = StreamProvider<SettingsModel>((ref) {
  final auth = FirebaseAuth.instance;
  final user = auth.currentUser;

  if (user == null) {
    return Stream.value(SettingsModel(userId: ''));
  }

  return FirebaseFirestore.instance
      .collection('users')
      .doc(user.uid)
      .collection('settings')
      .doc('preferences')
      .snapshots()
      .map((doc) {
        if (!doc.exists) {
          return SettingsModel(userId: user.uid);
        }

        return SettingsModel.fromJson({
          ...doc.data() as Map<String, dynamic>,
          'userId': user.uid,
        });
      });
});

class SettingsNotifier extends StateNotifier<SettingsModel> {
  final FirebaseSettingsRepository _repository;
  final String userId;

  SettingsNotifier({
    required FirebaseSettingsRepository repository,
    required this.userId,
    required SettingsModel initialSettings,
  }) : _repository = repository,
       super(initialSettings);

  Future<void> setThemeMode(ThemeMode mode) async {
    state = state.copyWith(themeMode: mode);
    await _repository.updateSetting(userId, 'themeMode', mode.name);
  }

  Future<void> setLanguage(String code) async {
    state = state.copyWith(languageCode: code);
    await _repository.updateSetting(userId, 'languageCode', code);
  }

  Future<void> setCurrencyDisplay(CurrencyDisplay display) async {
    state = state.copyWith(currencyDisplay: display);
    await _repository.updateSetting(userId, 'currencyDisplay', display.name);
  }

  Future<void> setDateFormat(DateFormat format) async {
    state = state.copyWith(dateFormat: format);
    await _repository.updateSetting(userId, 'dateFormat', format.name);
  }

  Future<void> setBiometricEnabled(bool enabled) async {
    state = state.copyWith(enableBiometric: enabled);
    await _repository.updateSetting(userId, 'enableBiometric', enabled);
  }

  Future<void> setNotificationsEnabled(bool enabled) async {
    state = state.copyWith(enableNotifications: enabled);
    await _repository.updateSetting(userId, 'enableNotifications', enabled);
  }

  Future<void> setAutoBackup(bool enabled) async {
    state = state.copyWith(autoBackup: enabled);
    await _repository.updateSetting(userId, 'autoBackup', enabled);
  }

  Future<void> setAutoBackupFrequency(int days) async {
    state = state.copyWith(autoBackupFrequencyDays: days);
    await _repository.updateSetting(userId, 'autoBackupFrequencyDays', days);
  }

  Future<void> performBackup() async {
    state = state.copyWith(lastBackupDate: DateTime.now());
    await _repository.backupSettings(userId, state);
  }

  Future<void> deleteAllUserData() async {
    await _repository.deleteAllData(userId);
    state = SettingsModel(userId: userId);
  }
}

final settingsNotifierProvider =
    StateNotifierProvider<SettingsNotifier, SettingsModel>((ref) {
      final auth = FirebaseAuth.instance;
      final user = auth.currentUser;

      // This is a placeholder - in production, you'd handle async initialization
      return SettingsNotifier(
        repository: FirebaseSettingsRepository(
          firestore: FirebaseFirestore.instance,
          prefs: ref.watch(sharedPreferencesProvider) as SharedPreferences,
        ),
        userId: user?.uid ?? '',
        initialSettings: SettingsModel(userId: user?.uid ?? ''),
      );
    });

final sharedPreferencesProvider = FutureProvider<SharedPreferences>((
  ref,
) async {
  return await SharedPreferences.getInstance();
});
