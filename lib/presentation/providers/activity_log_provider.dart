import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../data/models/activity_log_model.dart';
import '../../data/repositories/firebase_activity_log_repository.dart';
import '../../data/services/activity_logging_service.dart';
import 'firebase_provider.dart';

// Repository provider
final firebaseActivityLogRepositoryProvider = Provider((ref) {
  final firestore = ref.watch(firestoreProvider);
  return FirebaseActivityLogRepository(firestore);
});

// Service provider
final activityLoggingServiceProvider = Provider((ref) {
  final repository = ref.watch(firebaseActivityLogRepositoryProvider);
  return ActivityLoggingService(repository);
});

// Provider pour les journaux d'activité récents en temps réel
final recentActivityLogsProvider =
    StreamProvider.autoDispose<List<ActivityLogModel>>((ref) {
      final user = ref.watch(currentUserProvider);
      final repository = ref.watch(firebaseActivityLogRepositoryProvider);

      if (user == null) {
        return Stream.value([]);
      }
      return repository.watchActivityLogs(user.uid, limit: 100);
    });

// Provider pour tous les journaux d'activité avec pagination
final allActivityLogsProvider =
    FutureProvider.autoDispose<List<ActivityLogModel>>((ref) async {
      final user = ref.watch(currentUserProvider);
      final repository = ref.watch(firebaseActivityLogRepositoryProvider);

      if (user == null) return [];
      return repository.getActivityLogs(user.uid, limit: 200);
    });

// Provider pour les statistiques d'activité
final activityStatsProvider = FutureProvider.autoDispose<Map<String, int>>((
  ref,
) async {
  final user = ref.watch(currentUserProvider);
  final repository = ref.watch(firebaseActivityLogRepositoryProvider);

  if (user == null) return {};
  final stats = await repository.getActivityStatsByType(user.uid);
  // Convert ActivityType keys to String keys
  return stats.map((key, value) => MapEntry(key.toString(), value));
});

// Provider pour le nombre total d'activités
final activityCountProvider = FutureProvider.autoDispose<int>((ref) async {
  final user = ref.watch(currentUserProvider);
  final repository = ref.watch(firebaseActivityLogRepositoryProvider);

  if (user == null) return 0;
  return repository.getActivityCount(user.uid);
});
