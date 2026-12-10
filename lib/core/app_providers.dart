import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/activity_log_service.dart';
import '../data/alerts_repository.dart';
import '../data/users_repository.dart';
import '../models/activity_log.dart';
import '../models/app_alert.dart';
import '../models/app_user.dart';
import 'staff_session.dart';

final usersRepositoryProvider = Provider(
  (ref) => UsersRepository(ref.watch(firestoreProvider)),
);

final alertsRepositoryProvider = Provider(
  (ref) => AlertsRepository(ref.watch(firestoreProvider)),
);

final activityLogServiceProvider = Provider(
  (ref) => ActivityLogService(ref.watch(firestoreProvider)),
);

/// Raw alerts stream for the signed-in staff member, newest first.
final userAlertsProvider = StreamProvider.autoDispose<List<AppAlert>>((ref) {
  final staff = ref.watch(staffProvider).value;
  if (staff == null) return Stream.value(const []);
  return ref.watch(alertsRepositoryProvider).watchAlerts(staff.uid);
});

/// Alerts filtered by the signed-in user's [NotificationPreferences].
final visibleAlertsProvider = Provider.autoDispose<AsyncValue<List<AppAlert>>>((
  ref,
) {
  final staff = ref.watch(staffProvider).value;
  final prefs = staff?.notificationPreferences ?? const NotificationPreferences();
  return ref.watch(userAlertsProvider).whenData(
    (alerts) => alerts.where((alert) => prefs.allows(alert.type)).toList(),
  );
});

/// Live unread alert count synchronized with [visibleAlertsProvider].
final unreadAlertsCountProvider = Provider.autoDispose<int>((ref) {
  final alerts = ref.watch(visibleAlertsProvider).value;
  if (alerts == null) return 0;
  return alerts.where((alert) => !alert.isRead).length;
});

/// Latest 5 activity logs for the signed-in staff member.
final recentActivityProvider = StreamProvider.autoDispose<List<ActivityLog>>((
  ref,
) {
  final staff = ref.watch(staffProvider).value;
  if (staff == null) return Stream.value(const []);
  return ref
      .watch(activityLogServiceProvider)
      .watchRecent(userId: staff.uid, limit: 5);
});
