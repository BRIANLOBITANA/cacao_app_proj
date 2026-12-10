import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

class FermentationNotifications {
  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  static const _timezoneChannel = MethodChannel('cacao_app/timezone');
  bool _initialized = false;

  static int notificationId(String batchId) {
    var hash = 2166136261;
    for (final byte in batchId.codeUnits) {
      hash = ((hash ^ byte) * 16777619) & 0x7fffffff;
    }
    return hash;
  }

  Future<void> _initialize() async {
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
    await _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >()
        ?.requestNotificationsPermission();
    _initialized = true;
  }

  Future<void> schedule(String batchId, String label, DateTime endsAt) async {
    await _initialize();
    if (!_initialized || !endsAt.isAfter(DateTime.now())) return;
    await _plugin.zonedSchedule(
      id: notificationId(batchId),
      title: '$label is ready',
      body: 'Complete the fermentation batch.',
      scheduledDate: tz.TZDateTime.from(endsAt, tz.local),
      notificationDetails: const NotificationDetails(
        android: AndroidNotificationDetails(
          'fermentation_ready',
          'Fermentation ready',
          channelDescription: 'Alerts when a fermentation batch is ready',
        ),
      ),
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      payload: batchId,
    );
  }

  Future<void> cancel(String batchId) async {
    await _initialize();
    if (_initialized) await _plugin.cancel(id: notificationId(batchId));
  }
}
