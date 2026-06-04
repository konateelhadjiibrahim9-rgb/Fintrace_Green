import 'package:shared_preferences/shared_preferences.dart';
import 'package:fin_trace/core/utils/app_logger.dart';
import 'package:fin_trace/data/models/user_preferences_model.dart';
import 'dart:convert';

class UserPreferencesRepository {
  final SharedPreferences _prefs;
  static const String _prefsKey = 'user_preferences';

  UserPreferencesRepository(this._prefs);

  Future<void> savePreferences(UserPreferences preferences) async {
    try {
      AppLogger.info('⚙️ Sauvegarde préférences utilisateur');
      final json = jsonEncode(preferences.toJson());
      await _prefs.setString(_prefsKey, json);
      AppLogger.info('✅ Préférences sauvegardées');
    } catch (e, st) {
      AppLogger.error('❌ Erreur sauvegarde préférences', e, st);
      rethrow;
    }
  }

  UserPreferences? getPreferences() {
    try {
      final json = _prefs.getString(_prefsKey);
      if (json == null) return null;

      final decoded = jsonDecode(json) as Map<String, dynamic>;
      return UserPreferences.fromJson(decoded);
    } catch (e, st) {
      AppLogger.error('❌ Erreur lecture préférences', e, st);
      return null;
    }
  }

  Future<void> updateLanguage(String language) async {
    try {
      final prefs = getPreferences();
      if (prefs != null) {
        final updated = prefs.copyWith(
          language: language,
          updatedAt: DateTime.now(),
        );
        await savePreferences(updated);
        AppLogger.info('✅ Langue mise à jour: $language');
      }
    } catch (e, st) {
      AppLogger.error('❌ Erreur mise à jour langue', e, st);
    }
  }

  Future<void> updateCurrency(String currency) async {
    try {
      final prefs = getPreferences();
      if (prefs != null) {
        final updated = prefs.copyWith(
          currency: currency,
          updatedAt: DateTime.now(),
        );
        await savePreferences(updated);
        AppLogger.info('✅ Devise mise à jour: $currency');
      }
    } catch (e, st) {
      AppLogger.error('❌ Erreur mise à jour devise', e, st);
    }
  }

  Future<void> toggleNotifications(bool enabled) async {
    try {
      final prefs = getPreferences();
      if (prefs != null) {
        final updated = prefs.copyWith(
          enableNotifications: enabled,
          updatedAt: DateTime.now(),
        );
        await savePreferences(updated);
        AppLogger.info(
          '✅ Notifications: ${enabled ? 'activées' : 'désactivées'}',
        );
      }
    } catch (e, st) {
      AppLogger.error('❌ Erreur toggle notifications', e, st);
    }
  }

  String getLanguage() => getPreferences()?.language ?? 'fr';
  String getCurrency() => getPreferences()?.currency ?? 'XOF';
  bool areNotificationsEnabled() =>
      getPreferences()?.enableNotifications ?? true;
}
