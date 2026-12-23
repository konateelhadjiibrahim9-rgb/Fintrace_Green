import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:fin_trace/core/utils/app_logger.dart';
import 'package:fin_trace/data/models/settings_model.dart';

class FirebaseSettingsRepository {
  final FirebaseFirestore _firestore;
  final SharedPreferences _prefs;

  FirebaseSettingsRepository({
    required FirebaseFirestore firestore,
    required SharedPreferences prefs,
  }) : _firestore = firestore,
       _prefs = prefs;

  static const _writableKeys = {
    'themeMode',
    'languageCode',
    'currencyDisplay',
    'dateFormat',
    'enableBiometric',
    'enableNotifications',
    'enableDataBackup',
    'autoBackup',
    'autoBackupFrequencyDays',
    'enableOfflineMode',
    'shareAnonymousAnalytics',
  };

  Map<String, dynamic> _payload(String userId, SettingsModel settings) => {
    'userId': userId,
    'themeMode': settings.themeMode.name,
    'languageCode': settings.languageCode,
    'currencyDisplay': settings.currencyDisplay.name,
    'dateFormat': settings.dateFormat.name,
    'enableBiometric': settings.enableBiometric,
    'enableNotifications': settings.enableNotifications,
    'enableDataBackup': settings.enableDataBackup,
    'autoBackup': settings.autoBackup,
    'autoBackupFrequencyDays': settings.autoBackupFrequencyDays,
    'enableOfflineMode': settings.enableOfflineMode,
    'shareAnonymousAnalytics': settings.shareAnonymousAnalytics,
  };

  void _assertOwner(String userId) {
    if (FirebaseAuth.instance.currentUser?.uid != userId) {
      throw StateError(
        'Les paramètres ne peuvent être modifiés que par leur propriétaire.',
      );
    }
  }

  void _validateSettingValue(String key, dynamic value) {
    final valid = switch (key) {
      'themeMode' =>
        value is String && ThemeMode.values.any((mode) => mode.name == value),
      'languageCode' => value is String && value.length <= 10,
      'currencyDisplay' =>
        value is String &&
            CurrencyDisplay.values.any((display) => display.name == value),
      'dateFormat' =>
        value is String &&
            DateFormat.values.any((format) => format.name == value),
      'enableBiometric' ||
      'enableNotifications' ||
      'enableDataBackup' ||
      'autoBackup' ||
      'enableOfflineMode' ||
      'shareAnonymousAnalytics' => value is bool,
      'autoBackupFrequencyDays' => value is int && value >= 1 && value <= 365,
      _ => false,
    };
    if (!valid) {
      throw ArgumentError('Valeur de paramètre invalide: $key');
    }
  }

  // Get user settings
  Future<SettingsModel> getSettings(String userId) async {
    try {
      // Try to get from local cache first
      final cached = _getCachedSettings(userId);
      if (cached != null) {
        AppLogger.info('Paramètres chargés du cache');
        return cached;
      }

      // Fetch from Firestore
      final doc = await _firestore
          .collection('users')
          .doc(userId)
          .collection('settings')
          .doc('preferences')
          .get();

      if (!doc.exists) {
        // Create default settings
        final defaultSettings = SettingsModel(userId: userId);
        await saveSettings(userId, defaultSettings);
        return defaultSettings;
      }

      final settings = SettingsModel.fromJson({
        ...doc.data() as Map<String, dynamic>,
        'userId': userId,
      });

      // Cache locally
      _cacheSettings(userId, settings);

      return settings;
    } catch (e, stackTrace) {
      AppLogger.error(
        'Erreur lors du chargement des paramètres',
        e,
        stackTrace,
      );
      return SettingsModel(userId: userId);
    }
  }

  // Save settings
  Future<void> saveSettings(String userId, SettingsModel settings) async {
    try {
      _assertOwner(userId);
      await _firestore
          .collection('users')
          .doc(userId)
          .collection('settings')
          .doc('preferences')
          .set(_payload(userId, settings), SetOptions(merge: true));

      // Cache locally
      _cacheSettings(userId, settings);

      AppLogger.info('Paramètres sauvegardés');
    } catch (e, stackTrace) {
      AppLogger.error(
        'Erreur lors de la sauvegarde des paramètres',
        e,
        stackTrace,
      );
      rethrow;
    }
  }

  // Update single setting
  Future<void> updateSetting(String userId, String key, dynamic value) async {
    try {
      _assertOwner(userId);
      if (!_writableKeys.contains(key) || key == 'userId') {
        throw ArgumentError('Paramètre non modifiable côté client: $key');
      }
      _validateSettingValue(key, value);
      await _firestore
          .collection('users')
          .doc(userId)
          .collection('settings')
          .doc('preferences')
          .update({key: value});

      AppLogger.info('Paramètre mis à jour: $key');
    } catch (e, stackTrace) {
      AppLogger.error(
        'Erreur lors de la mise à jour du paramètre',
        e,
        stackTrace,
      );
      rethrow;
    }
  }

  // Watch settings changes (real-time)
  Stream<SettingsModel> watchSettings(String userId) {
    return _firestore
        .collection('users')
        .doc(userId)
        .collection('settings')
        .doc('preferences')
        .snapshots()
        .map((doc) {
          if (!doc.exists) {
            return SettingsModel(userId: userId);
          }

          return SettingsModel.fromJson({
            ...doc.data() as Map<String, dynamic>,
            'userId': userId,
          });
        });
  }

  // Backup settings
  Future<void> backupSettings(String userId, SettingsModel settings) async {
    try {
      _assertOwner(userId);
      await _firestore
          .collection('users')
          .doc(userId)
          .collection('settings')
          .doc('backup_${DateTime.now().millisecondsSinceEpoch}')
          .set({
            ..._payload(userId, settings),
            'backupDate': FieldValue.serverTimestamp(),
          });

      AppLogger.info('Sauvegarde des paramètres créée');
    } catch (e, stackTrace) {
      AppLogger.error('Erreur lors de la sauvegarde', e, stackTrace);
      rethrow;
    }
  }

  // Export all data
  Future<Map<String, dynamic>> exportAllData(String userId) async {
    try {
      final settings = await getSettings(userId);

      return {
        'settings': settings.toJson(),
        'exportDate': DateTime.now().toIso8601String(),
        'version': '1.0',
      };
    } catch (e, stackTrace) {
      AppLogger.error('Erreur lors de l\'export des données', e, stackTrace);
      rethrow;
    }
  }

  // Import settings
  Future<void> importSettings(String userId, Map<String, dynamic> data) async {
    try {
      final settings = SettingsModel.fromJson({...data, 'userId': userId});

      await saveSettings(userId, settings);
      AppLogger.info('Paramètres importés');
    } catch (e, stackTrace) {
      AppLogger.error('Erreur lors de l\'import', e, stackTrace);
      rethrow;
    }
  }

  // Delete all data
  Future<void> deleteAllData(String userId) async {
    try {
      _assertOwner(userId);
      // Delete settings
      await _firestore
          .collection('users')
          .doc(userId)
          .collection('settings')
          .doc('preferences')
          .delete();

      // Clear cache
      await _prefs.remove('settings_$userId');

      AppLogger.info('Données supprimées');
    } catch (e, stackTrace) {
      AppLogger.error('Erreur lors de la suppression', e, stackTrace);
      rethrow;
    }
  }

  // Local cache helpers
  SettingsModel? _getCachedSettings(String userId) {
    final cached = _prefs.getString('settings_$userId');
    if (cached == null) return null;

    try {
      return SettingsModel.fromJson({
        ...Map<String, dynamic>.from(cached.split(',').asMap()),
        'userId': userId,
      });
    } catch (e) {
      return null;
    }
  }

  void _cacheSettings(String userId, SettingsModel settings) {
    try {
      _prefs.setString('settings_$userId', settings.toJson().toString());
    } catch (e) {
      AppLogger.error('Erreur cache', e, StackTrace.current);
    }
  }
}
