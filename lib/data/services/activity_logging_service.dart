import '../models/activity_log_model.dart';
import '../repositories/firebase_activity_log_repository.dart';
import '../../core/utils/app_logger.dart';

/// Service pour enregistrer automatiquement les activités des utilisateurs
class ActivityLoggingService {
  final FirebaseActivityLogRepository _repository;

  ActivityLoggingService(this._repository);

  /// Enregistrer une connexion réussie
  Future<void> logLoginSuccess(
    String userId, {
    String? ipAddress,
    String? deviceInfo,
  }) async {
    try {
      final activity = ActivityLogModel(
        id: '',
        userId: userId,
        type: ActivityType.loginSuccess,
        status: ActivityStatus.success,
        description: 'Connexion réussie',
        ipAddress: ipAddress,
        deviceInfo: deviceInfo,
        timestamp: DateTime.now(),
      );
      await _repository.logActivity(activity);
      AppLogger.info('Activité loggée: Connexion réussie');
    } catch (e) {
      AppLogger.error('Erreur log connexion', e, StackTrace.current);
    }
  }

  /// Enregistrer un échec de connexion
  Future<void> logLoginFailed(
    String userId,
    String error, {
    String? ipAddress,
  }) async {
    try {
      final activity = ActivityLogModel(
        id: '',
        userId: userId,
        type: ActivityType.loginFailed,
        status: ActivityStatus.failed,
        description: 'Tentative de connexion échouée',
        error: error,
        ipAddress: ipAddress,
        timestamp: DateTime.now(),
      );
      await _repository.logActivity(activity);
      AppLogger.warning('Activité loggée: Connexion échouée - $error');
    } catch (e) {
      AppLogger.error('Erreur log échec connexion', e, StackTrace.current);
    }
  }

  /// Enregistrer une déconnexion
  Future<void> logLogout(String userId) async {
    try {
      final activity = ActivityLogModel(
        id: '',
        userId: userId,
        type: ActivityType.logoutSuccess,
        status: ActivityStatus.success,
        description: 'Déconnexion',
        timestamp: DateTime.now(),
      );
      await _repository.logActivity(activity);
      AppLogger.info('Activité loggée: Déconnexion');
    } catch (e) {
      AppLogger.error('Erreur log déconnexion', e, StackTrace.current);
    }
  }

  /// Enregistrer la création d'une transaction
  Future<void> logTransactionCreated(
    String userId,
    String transactionId,
    String description,
    double amount,
    String category,
  ) async {
    try {
      final activity = ActivityLogModel(
        id: '',
        userId: userId,
        type: ActivityType.transactionCreated,
        status: ActivityStatus.success,
        description: 'Transaction créée: $description ($amount)',
        changedField: 'transaction',
        newValue: transactionId,
        detailsJson: '{"category": "$category"}',
        timestamp: DateTime.now(),
      );
      await _repository.logActivity(activity);
      AppLogger.info('Activité loggée: Transaction créée - $transactionId');
    } catch (e) {
      AppLogger.error('Erreur log création transaction', e, StackTrace.current);
    }
  }

  /// Enregistrer la modification d'une transaction
  Future<void> logTransactionUpdated(
    String userId,
    String transactionId,
    String changedField,
    dynamic oldValue,
    dynamic newValue,
  ) async {
    try {
      final activity = ActivityLogModel(
        id: '',
        userId: userId,
        type: ActivityType.transactionUpdated,
        status: ActivityStatus.success,
        description: 'Transaction modifiée: $changedField',
        changedField: changedField,
        oldValue: oldValue.toString(),
        newValue: newValue.toString(),
        timestamp: DateTime.now(),
      );
      await _repository.logActivity(activity);
      AppLogger.info('Activité loggée: Transaction modifiée - $transactionId');
    } catch (e) {
      AppLogger.error('Erreur log modif transaction', e, StackTrace.current);
    }
  }

  /// Enregistrer la suppression d'une transaction
  Future<void> logTransactionDeleted(
    String userId,
    String transactionId,
    String description,
  ) async {
    try {
      final activity = ActivityLogModel(
        id: '',
        userId: userId,
        type: ActivityType.transactionDeleted,
        status: ActivityStatus.success,
        description: 'Transaction supprimée: $description',
        changedField: 'transaction',
        oldValue: transactionId,
        timestamp: DateTime.now(),
      );
      await _repository.logActivity(activity);
      AppLogger.info('Activité loggée: Transaction supprimée - $transactionId');
    } catch (e) {
      AppLogger.error(
        'Erreur log suppression transaction',
        e,
        StackTrace.current,
      );
    }
  }

  /// Enregistrer la création d'une règle
  Future<void> logRuleCreated(
    String userId,
    String ruleId,
    String ruleName,
  ) async {
    try {
      final activity = ActivityLogModel(
        id: '',
        userId: userId,
        type: ActivityType.ruleCreated,
        status: ActivityStatus.success,
        description: 'Règle créée: $ruleName',
        newValue: ruleId,
        timestamp: DateTime.now(),
      );
      await _repository.logActivity(activity);
      AppLogger.info('Activité loggée: Règle créée - $ruleId');
    } catch (e) {
      AppLogger.error('Erreur log création règle', e, StackTrace.current);
    }
  }

  /// Enregistrer la suppression d'une règle
  Future<void> logRuleDeleted(
    String userId,
    String ruleId,
    String ruleName,
  ) async {
    try {
      final activity = ActivityLogModel(
        id: '',
        userId: userId,
        type: ActivityType.ruleDeleted,
        status: ActivityStatus.success,
        description: 'Règle supprimée: $ruleName',
        oldValue: ruleId,
        timestamp: DateTime.now(),
      );
      await _repository.logActivity(activity);
      AppLogger.info('Activité loggée: Règle supprimée - $ruleId');
    } catch (e) {
      AppLogger.error('Erreur log suppression règle', e, StackTrace.current);
    }
  }

  /// Enregistrer la modification des paramètres
  Future<void> logSettingsChanged(
    String userId,
    String settingName,
    dynamic oldValue,
    dynamic newValue,
  ) async {
    try {
      final activity = ActivityLogModel(
        id: '',
        userId: userId,
        type: ActivityType.settingsChanged,
        status: ActivityStatus.success,
        description: 'Paramètres modifiés: $settingName',
        changedField: settingName,
        oldValue: oldValue.toString(),
        newValue: newValue.toString(),
        timestamp: DateTime.now(),
      );
      await _repository.logActivity(activity);
      AppLogger.info('Activité loggée: Paramètres modifiés - $settingName');
    } catch (e) {
      AppLogger.error('Erreur log paramètres', e, StackTrace.current);
    }
  }

  /// Enregistrer l'export de données
  Future<void> logDataExport(
    String userId,
    String format,
    int recordCount,
  ) async {
    try {
      final activity = ActivityLogModel(
        id: '',
        userId: userId,
        type: ActivityType.dataExported,
        status: ActivityStatus.success,
        description:
            'Données exportées en $format ($recordCount enregistrements)',
        detailsJson: '{"format": "$format", "recordCount": $recordCount}',
        timestamp: DateTime.now(),
      );
      await _repository.logActivity(activity);
      AppLogger.info('Activité loggée: Export données - $format');
    } catch (e) {
      AppLogger.error('Erreur log export', e, StackTrace.current);
    }
  }

  /// Enregistrer une erreur/alerte
  Future<void> logError(
    String userId,
    ActivityType type,
    String description,
    String error,
  ) async {
    try {
      final activity = ActivityLogModel(
        id: '',
        userId: userId,
        type: type,
        status: ActivityStatus.failed,
        description: description,
        error: error,
        timestamp: DateTime.now(),
      );
      await _repository.logActivity(activity);
      AppLogger.error(
        'Activité loggée: Erreur - $description',
        error,
        StackTrace.current,
      );
    } catch (e) {
      AppLogger.error('Erreur log erreur', e, StackTrace.current);
    }
  }
}
