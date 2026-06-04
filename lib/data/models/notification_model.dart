import 'package:cloud_firestore/cloud_firestore.dart';

enum NotificationType {
  transactionAlert,
  budgetWarning,
  recurringReminder,
  ruleExecution,
  systemNotification,
  promotionAlert,
}

enum AlertSeverity { info, warning, critical }

enum NotificationChannel { push, inApp, email, sms }

class NotificationModel {
  final String id;
  final String userId;
  final NotificationType type;
  final AlertSeverity severity;
  final String title;
  final String message;
  final String? description;
  final Map<String, dynamic>? dataJson;
  final List<NotificationChannel> channels;
  final bool isRead;
  final DateTime createdAt;
  final DateTime? expiresAt;

  NotificationModel({
    required this.id,
    required this.userId,
    required this.type,
    required this.severity,
    required this.title,
    required this.message,
    this.description,
    this.dataJson,
    required this.channels,
    this.isRead = false,
    required this.createdAt,
    this.expiresAt,
  });

  bool get isExpired => expiresAt != null && DateTime.now().isAfter(expiresAt!);

  String getTypeLabel() {
    switch (type) {
      case NotificationType.transactionAlert:
        return 'Alerte de Transaction';
      case NotificationType.budgetWarning:
        return 'Avertissement Budget';
      case NotificationType.recurringReminder:
        return 'Rappel Récurrent';
      case NotificationType.ruleExecution:
        return 'Exécution de Règle';
      case NotificationType.systemNotification:
        return 'Notification Système';
      case NotificationType.promotionAlert:
        return 'Alerte Promotion';
    }
  }

  String getSeverityLabel() {
    switch (severity) {
      case AlertSeverity.info:
        return 'Information';
      case AlertSeverity.warning:
        return 'Avertissement';
      case AlertSeverity.critical:
        return 'Critique';
    }
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'userId': userId,
      'type': type.name,
      'severity': severity.name,
      'title': title,
      'message': message,
      'description': description,
      'dataJson': dataJson,
      'channels': channels.map((c) => c.name).toList(),
      'isRead': isRead,
      'createdAt': Timestamp.fromDate(createdAt),
      'expiresAt': expiresAt != null ? Timestamp.fromDate(expiresAt!) : null,
    };
  }

  static NotificationModel fromJson(Map<String, dynamic> json, String docId) {
    return NotificationModel(
      id: docId,
      userId: json['userId'] ?? '',
      type: NotificationType.values.firstWhere(
        (e) => e.name == json['type'],
        orElse: () => NotificationType.systemNotification,
      ),
      severity: AlertSeverity.values.firstWhere(
        (e) => e.name == json['severity'],
        orElse: () => AlertSeverity.info,
      ),
      title: json['title'] ?? '',
      message: json['message'] ?? '',
      description: json['description'],
      dataJson: json['dataJson'] as Map<String, dynamic>?,
      channels:
          (json['channels'] as List<dynamic>?)
              ?.map(
                (c) => NotificationChannel.values.firstWhere(
                  (e) => e.name == c,
                  orElse: () => NotificationChannel.inApp,
                ),
              )
              .toList() ??
          [NotificationChannel.inApp],
      isRead: json['isRead'] ?? false,
      createdAt: (json['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      expiresAt: (json['expiresAt'] as Timestamp?)?.toDate(),
    );
  }

  NotificationModel copyWith({
    String? id,
    String? userId,
    NotificationType? type,
    AlertSeverity? severity,
    String? title,
    String? message,
    String? description,
    Map<String, dynamic>? dataJson,
    List<NotificationChannel>? channels,
    bool? isRead,
    DateTime? createdAt,
    DateTime? expiresAt,
  }) {
    return NotificationModel(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      type: type ?? this.type,
      severity: severity ?? this.severity,
      title: title ?? this.title,
      message: message ?? this.message,
      description: description ?? this.description,
      dataJson: dataJson ?? this.dataJson,
      channels: channels ?? this.channels,
      isRead: isRead ?? this.isRead,
      createdAt: createdAt ?? this.createdAt,
      expiresAt: expiresAt ?? this.expiresAt,
    );
  }
}
