import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

import '../../models/fermentation_batch.dart';

class FermentationNotifications {
  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  static const _timezoneChannel = MethodChannel('cacao_app/timezone');
  bool _initialized = false;
  static final Map<String, Set<String>> _legacyBatchesByUser = {};

  void rememberLegacyOwnership(String userId, List<FermentationBatch> batches) {
    _legacyBatchesByUser[userId] = {
      for (final batch in batches)
        if (batch.userId == userId) batch.id,
    };
  }

  static int notificationId(String batchId) {
    var hash = 2166136261;
    for (final byte in batchId.codeUnits) {
      hash = ((hash ^ byte) * 16777619) & 0x7fffffff;
    }
    return hash;
  }

  Future<void> _initialize({bool requestPermission = true}) async {
    if (_initialized ||
        kIsWeb ||
        defaultTargetPlatform != TargetPlatform.android) {
      return;
    }
    tz_data.initializeTimeZones();
    final zone = await _timezoneChannel.invokeMethod<String>(
      'getLocalTimezone',
    );
    if (zone != null) tz.setLocalLocation(tz.getLocation(zone));
    await _plugin.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
      ),
    );
    if (requestPermission) {
      await _plugin
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >()
          ?.requestNotificationsPermission();
    }
    _initialized = true;
  }

  Future<void> schedule(
    String batchId,
    String label,
    DateTime endsAt, {
    required String userId,
  }) async {
    await _initialize();
    if (!_initialized || !endsAt.isAfter(DateTime.now())) return;
    await _plugin.zonedSchedule(
      id: notificationId(batchId),
      title: '$label is ready',
      body: 'Move the beans to sun drying.',
      scheduledDate: tz.TZDateTime.from(endsAt, tz.local),
      notificationDetails: const NotificationDetails(
        android: AndroidNotificationDetails(
          'fermentation_ready',
          'Fermentation ready',
          channelDescription:
              'Alerts when beans are ready to move from fermentation',
        ),
      ),
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      payload: '$userId|$batchId',
    );
  }

  Future<void> scheduleDrying(
    String runId,
    String rackNumber,
    DateTime dueAt, {
    required String userId,
  }) async {
    await _initialize();
    if (!_initialized || !dueAt.isAfter(DateTime.now())) return;
    await _plugin.zonedSchedule(
      id: notificationId('drying_$runId'),
      title: 'Sun Drying Rack $rackNumber is ready',
      body: 'Move the beans to Fermented Beans Rack.',
      scheduledDate: tz.TZDateTime.from(dueAt, tz.local),
      notificationDetails: const NotificationDetails(
        android: AndroidNotificationDetails(
          'drying_ready',
          'Sun drying ready',
          channelDescription:
              'Alerts when beans are ready to move from sun drying',
        ),
      ),
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      payload: '$userId|drying_$runId',
    );
  }

  Future<void> cancel(String batchId) async {
    await _initialize(requestPermission: false);
    if (_initialized) await _plugin.cancel(id: notificationId(batchId));
  }

  Future<void> cancelForUser(String userId) async {
    await _initialize(requestPermission: false);
    if (!_initialized) return;
    final pending = await _plugin.pendingNotificationRequests();
    final legacyBatchIds = _legacyBatchesByUser.remove(userId) ?? {};
    for (final notification in pending) {
      if (notification.payload?.startsWith('$userId|') == true ||
          legacyBatchIds.contains(notification.payload)) {
        await _plugin.cancel(id: notification.id);
      }
    }
  }
}
