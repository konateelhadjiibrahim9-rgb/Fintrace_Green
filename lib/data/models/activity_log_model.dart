import 'package:cloud_firestore/cloud_firestore.dart';

enum ActivityType {
  loginSuccess,
  loginFailed,
  logoutSuccess,
  transactionCreated,
  transactionUpdated,
  transactionDeleted,
  recurringCreated,
  recurringUpdated,
  recurringDeleted,
  ruleCreated,
  ruleUpdated,
  ruleDeleted,
  reportGenerated,
  dataExported,
  settingsChanged,
  profileUpdated,
  passwordChanged,
  backupCreated,
  backupRestored,
  currencyChanged,
  notificationSent,
  alertTriggered,
}

enum ActivityStatus { success, failed, pending }

/// Modèle pour journaliser les activités des utilisateurs
class ActivityLogModel {
  final String id;
  final String userId;
  final ActivityType type;
  final ActivityStatus status;
  final String description;
  final String? detailsJson; // JSON des détails additionnels
  final String? changedField; // Champ modifié
  final String? oldValue; // Ancienne valeur
  final String? newValue; // Nouvelle valeur
  final String? ipAddress;
  final String? deviceInfo;
  final String? error; // Message d'erreur si applicable
  final DateTime timestamp;

  ActivityLogModel({
    required this.id,
    required this.userId,
    required this.type,
    required this.status,
    required this.description,
    this.detailsJson,
    this.changedField,
    this.oldValue,
    this.newValue,
    this.ipAddress,
    this.deviceInfo,
    this.error,
    required this.timestamp,
  });

  /// Obtenir un label lisible du type d'activité
  String getTypeLabel() {
    switch (type) {
      case ActivityType.loginSuccess:
        return 'Connexion réussie';
      case ActivityType.loginFailed:
        return 'Échec de connexion';
      case ActivityType.logoutSuccess:
        return 'Déconnexion';
      case ActivityType.transactionCreated:
        return 'Transaction créée';
      case ActivityType.transactionUpdated:
        return 'Transaction modifiée';
      case ActivityType.transactionDeleted:
        return 'Transaction supprimée';
      case ActivityType.recurringCreated:
        return 'Transaction récurrente créée';
      case ActivityType.recurringUpdated:
        return 'Transaction récurrente modifiée';
      case ActivityType.recurringDeleted:
        return 'Transaction récurrente supprimée';
      case ActivityType.ruleCreated:
        return 'Règle créée';
      case ActivityType.ruleUpdated:
        return 'Règle modifiée';
      case ActivityType.ruleDeleted:
        return 'Règle supprimée';
      case ActivityType.reportGenerated:
        return 'Rapport généré';
      case ActivityType.dataExported:
        return 'Données exportées';
      case ActivityType.settingsChanged:
        return 'Paramètres modifiés';
      case ActivityType.profileUpdated:
        return 'Profil mis à jour';
      case ActivityType.passwordChanged:
        return 'Mot de passe modifié';
      case ActivityType.backupCreated:
        return 'Sauvegarde créée';
      case ActivityType.backupRestored:
        return 'Sauvegarde restaurée';
      case ActivityType.currencyChanged:
        return 'Devise modifiée';
      case ActivityType.notificationSent:
        return 'Notification envoyée';
      case ActivityType.alertTriggered:
        return 'Alerte déclenchée';
    }
  }

  /// Obtenir un label lisible du statut
  String getStatusLabel() {
    switch (status) {
      case ActivityStatus.success:
        return 'Succès';
      case ActivityStatus.failed:
        return 'Échec';
      case ActivityStatus.pending:
        return 'En attente';
    }
  }

  ActivityLogModel copyWith({
    String? id,
    String? userId,
    ActivityType? type,
    ActivityStatus? status,
    String? description,
    String? detailsJson,
    String? changedField,
    String? oldValue,
    String? newValue,
    String? ipAddress,
    String? deviceInfo,
    String? error,
    DateTime? timestamp,
  }) {
    return ActivityLogModel(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      type: type ?? this.type,
      status: status ?? this.status,
      description: description ?? this.description,
      detailsJson: detailsJson ?? this.detailsJson,
      changedField: changedField ?? this.changedField,
      oldValue: oldValue ?? this.oldValue,
      newValue: newValue ?? this.newValue,
      ipAddress: ipAddress ?? this.ipAddress,
      deviceInfo: deviceInfo ?? this.deviceInfo,
      error: error ?? this.error,
      timestamp: timestamp ?? this.timestamp,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'userId': userId,
      'type': type.name,
      'status': status.name,
      'description': description,
      'detailsJson': detailsJson,
      'changedField': changedField,
      'oldValue': oldValue,
      'newValue': newValue,
      'ipAddress': ipAddress,
      'deviceInfo': deviceInfo,
      'error': error,
      'timestamp': Timestamp.fromDate(timestamp),
    };
  }

  factory ActivityLogModel.fromJson(Map<String, dynamic> json) {
    return ActivityLogModel(
      id: json['id'] ?? '',
      userId: json['userId'] ?? '',
      type: ActivityType.values.byName(json['type'] ?? 'loginSuccess'),
      status: ActivityStatus.values.byName(json['status'] ?? 'success'),
      description: json['description'] ?? '',
      detailsJson: json['detailsJson'],
      changedField: json['changedField'],
      oldValue: json['oldValue'],
      newValue: json['newValue'],
      ipAddress: json['ipAddress'],
      deviceInfo: json['deviceInfo'],
      error: json['error'],
      timestamp: json['timestamp'] is Timestamp
          ? (json['timestamp'] as Timestamp).toDate()
          : DateTime.parse(
              json['timestamp'] ?? DateTime.now().toIso8601String(),
            ),
    );
  }
}
