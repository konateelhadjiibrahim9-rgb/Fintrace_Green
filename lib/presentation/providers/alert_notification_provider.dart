import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fin_trace/data/models/notification_model.dart';
import 'package:fin_trace/data/repositories/firebase_notification_repository.dart';
import 'package:fin_trace/data/services/notification_messaging_service.dart';

final firebaseNotificationRepositoryProvider =
    Provider<FirebaseNotificationRepository>((ref) {
      final firestore = FirebaseFirestore.instance;
      return FirebaseNotificationRepository(firestore: firestore);
    });

final notificationMessagingServiceProvider =
    Provider<NotificationMessagingService>((ref) {
      final repository = ref.watch(firebaseNotificationRepositoryProvider);
      return NotificationMessagingService(repository: repository);
    });

final unreadNotificationCountProvider = FutureProvider.family<int, void>((
  ref,
  _,
) async {
  final auth = FirebaseAuth.instance;
  final repository = ref.watch(firebaseNotificationRepositoryProvider);

  final user = auth.currentUser;
  if (user == null) return 0;

  return await repository.getUnreadCount(user.uid);
});

final recentNotificationsProvider =
    StreamProvider.family<List<NotificationModel>, void>((ref, _) {
      final auth = FirebaseAuth.instance;
      final repository = ref.watch(firebaseNotificationRepositoryProvider);

      final user = auth.currentUser;
      if (user == null) return Stream.value([]);

      return repository.watchNotifications(user.uid, limit: 50);
    });

final allNotificationsProvider =
    FutureProvider.family<List<NotificationModel>, void>((ref, _) async {
      final auth = FirebaseAuth.instance;
      final repository = ref.watch(firebaseNotificationRepositoryProvider);

      final user = auth.currentUser;
      if (user == null) return [];

      return await repository.getNotifications(user.uid, limit: 100);
    });

final notificationStatisticsProvider =
    FutureProvider.family<Map<String, dynamic>, void>((ref, _) async {
      final auth = FirebaseAuth.instance;
      final repository = ref.watch(firebaseNotificationRepositoryProvider);

      final user = auth.currentUser;
      if (user == null) return {};

      return await repository.getNotificationStats(user.uid);
    });

final notificationsByTypeProvider =
    FutureProvider.family<List<NotificationModel>, NotificationType>((
      ref,
      type,
    ) async {
      final auth = FirebaseAuth.instance;
      final repository = ref.watch(firebaseNotificationRepositoryProvider);

      final user = auth.currentUser;
      if (user == null) return [];

      return await repository.getNotificationsByType(user.uid, type, limit: 50);
    });

final notificationsBySeverityProvider =
    FutureProvider.family<List<NotificationModel>, AlertSeverity>((
      ref,
      severity,
    ) async {
      final auth = FirebaseAuth.instance;
      final repository = ref.watch(firebaseNotificationRepositoryProvider);

      final user = auth.currentUser;
      if (user == null) return [];

      return await repository.getNotificationsBySeverity(
        user.uid,
        severity,
        limit: 50,
      );
    });

class NotificationPreferencesNotifier
    extends StateNotifier<Map<String, dynamic>> {
  final String userId;

  NotificationPreferencesNotifier({
    required FirebaseNotificationRepository repository,
    required this.userId,
  }) : super({
         'enablePushNotifications': true,
         'enableEmailNotifications': true,
         'enableBudgetAlerts': true,
         'enableTransactionAlerts': true,
         'enableRecurringReminders': true,
         'enableRuleExecutionNotifications': true,
         'quietHoursEnabled': false,
         'quietHoursStart': '22:00',
         'quietHoursEnd': '08:00',
       });

  void setPushEnabled(bool value) {
    state = {...state, 'enablePushNotifications': value};
  }

  void setEmailEnabled(bool value) {
    state = {...state, 'enableEmailNotifications': value};
  }

  void setBudgetAlertsEnabled(bool value) {
    state = {...state, 'enableBudgetAlerts': value};
  }

  void setTransactionAlertsEnabled(bool value) {
    state = {...state, 'enableTransactionAlerts': value};
  }

  void setRecurringRemindersEnabled(bool value) {
    state = {...state, 'enableRecurringReminders': value};
  }

  void setRuleExecutionNotificationsEnabled(bool value) {
    state = {...state, 'enableRuleExecutionNotifications': value};
  }

  void setQuietHoursEnabled(bool value) {
    state = {...state, 'quietHoursEnabled': value};
  }

  void setQuietHours(String startTime, String endTime) {
    state = {...state, 'quietHoursStart': startTime, 'quietHoursEnd': endTime};
  }
}

final notificationPreferencesProvider =
    StateNotifierProvider.family<
      NotificationPreferencesNotifier,
      Map<String, dynamic>,
      void
    >((ref, _) {
      final auth = FirebaseAuth.instance;
      final repository = ref.watch(firebaseNotificationRepositoryProvider);
      final user = auth.currentUser;

      if (user == null) {
        return NotificationPreferencesNotifier(
          repository: repository,
          userId: '',
        );
      }

      return NotificationPreferencesNotifier(
        repository: repository,
        userId: user.uid,
      );
    });
