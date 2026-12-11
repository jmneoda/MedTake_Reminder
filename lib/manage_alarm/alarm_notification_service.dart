import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest_all.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

import 'alarm_model.dart';
import 'dose_record.dart';

class AlarmNotificationService {
  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  Future<void>? _initialization;

  bool get supportsPlatform =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);

  String get permissionDeniedMessage =>
      defaultTargetPlatform == TargetPlatform.android
      ? 'Allow notifications, exact alarms, and full-screen alarms for '
            'MedTake Reminder in device settings to receive screen-off alerts.'
      : 'Allow notifications for MedTake Reminder to receive reminders while '
            'the app is closed.';

  Future<bool> requestAlarmPermissions() async {
    if (!supportsPlatform) return true;
    await _ensureInitialized();

    if (defaultTargetPlatform == TargetPlatform.android) {
      final android = _plugin
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >();
      final notificationsGranted =
          await android?.requestNotificationsPermission();
      if (notificationsGranted == false) return false;

      final canScheduleExactly =
          await android?.canScheduleExactNotifications();
      if (canScheduleExactly == false) {
        await android?.requestExactAlarmsPermission();
      }

      final fullScreenIntentGranted =
          await android?.requestFullScreenIntentPermission();
      final notificationsEnabled = await android?.areNotificationsEnabled();
      final exactAlarmsEnabled =
          await android?.canScheduleExactNotifications();
      return notificationsEnabled != false &&
          exactAlarmsEnabled != false &&
          fullScreenIntentGranted != false;
    }

    final ios = _plugin
        .resolvePlatformSpecificImplementation<
          IOSFlutterLocalNotificationsPlugin
        >();
    return await ios?.requestPermissions(
          alert: true,
          badge: false,
          sound: true,
        ) ??
        true;
  }

  Future<void> scheduleDoses(
    Iterable<DoseRecord> doses, {
    required Map<String, AlarmRingtone> ringtonesByAlarmId,
  }) async {
    if (!supportsPlatform) return;
    await _ensureInitialized();
    final now = DateTime.now();
    for (final dose in doses) {
      if (dose.isPending && dose.scheduledAt.isAfter(now)) {
        await _scheduleDose(
          dose,
          ringtonesByAlarmId[dose.alarmId] ?? AlarmRingtone.harpPulse,
        );
      }
    }
  }

  Future<void> synchronize(
    List<DoseRecord> doses, {
    required Map<String, AlarmRingtone> ringtonesByAlarmId,
  }) async {
    if (!supportsPlatform) return;
    await _ensureInitialized();

    final now = DateTime.now();
    final upcoming = doses
        .where(
          (dose) => dose.isPending && dose.scheduledAt.isAfter(now),
        )
        .toList();
    final wantedIds = upcoming.map((dose) => _notificationId(dose.id)).toSet();
    final pending = await _plugin.pendingNotificationRequests();
    final pendingById = {for (final request in pending) request.id: request};
    final pendingIds = pendingById.keys.toSet();

    for (final id in pendingIds.difference(wantedIds)) {
      await _plugin.cancel(id: id);
    }
    if (upcoming.isNotEmpty) await _ensureAlarmPermissionsGranted();
    for (final dose in upcoming) {
      final id = _notificationId(dose.id);
      final ringtone =
          ringtonesByAlarmId[dose.alarmId] ?? AlarmRingtone.harpPulse;
      final payload = _notificationPayload(dose, ringtone);
      final existing = pendingById[id];
      if (existing?.payload == payload) continue;
      if (existing != null) await _plugin.cancel(id: id);
      await _scheduleDose(dose, ringtone);
    }
  }

  Future<void> cancelDoses(Iterable<DoseRecord> doses) async {
    if (!supportsPlatform) return;
    await _ensureInitialized();
    for (final dose in doses) {
      await _plugin.cancel(id: _notificationId(dose.id));
    }
  }

  Future<void> _ensureInitialized() {
    return _initialization ??= _initialize();
  }

  Future<void> _ensureAlarmPermissionsGranted() async {
    if (defaultTargetPlatform != TargetPlatform.android) return;
    final android = _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    final notificationsEnabled = await android?.areNotificationsEnabled();
    final exactAlarmsEnabled =
        await android?.canScheduleExactNotifications();
    if (notificationsEnabled == false || exactAlarmsEnabled == false) {
      throw StateError('Notification or exact-alarm permission is disabled.');
    }
  }

  Future<void> _initialize() async {
    tz_data.initializeTimeZones();
    final timezone = await FlutterTimezone.getLocalTimezone();
    tz.setLocalLocation(tz.getLocation(timezone.identifier));

    final initialized = await _plugin.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
        iOS: DarwinInitializationSettings(
          requestAlertPermission: false,
          requestBadgePermission: false,
          requestSoundPermission: false,
        ),
      ),
    );
    if (initialized == false) {
      throw StateError('Could not initialize local alarm notifications.');
    }
  }

  Future<void> _scheduleDose(DoseRecord dose, AlarmRingtone ringtone) {
    return _plugin.zonedSchedule(
      id: _notificationId(dose.id),
      title: 'Time to take your medicine',
      body: '${dose.medicineName} - ${dose.mg} mg',
      scheduledDate: tz.TZDateTime.from(dose.scheduledAt, tz.local),
      notificationDetails: NotificationDetails(
        android: AndroidNotificationDetails(
          'medtake_alarm_${ringtone.name}',
          'Medicine alarms - ${ringtone.label}',
          channelDescription: 'Alerts when it is time to take a medicine.',
          importance: Importance.max,
          priority: Priority.max,
          category: AndroidNotificationCategory.alarm,
          audioAttributesUsage: AudioAttributesUsage.alarm,
          sound: RawResourceAndroidNotificationSound(
            ringtone.androidSoundResource,
          ),
          enableVibration: true,
          fullScreenIntent: true,
          visibility: NotificationVisibility.public,
        ),
        iOS: DarwinNotificationDetails(sound: 'default'),
      ),
      androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
      payload: _notificationPayload(dose, ringtone),
    );
  }

  String _notificationPayload(DoseRecord dose, AlarmRingtone ringtone) =>
      '${dose.id}:${ringtone.name}';

  int _notificationId(String doseId) {
    var hash = 0x811c9dc5;
    for (final codeUnit in doseId.codeUnits) {
      hash = ((hash ^ codeUnit) * 0x01000193) & 0x7fffffff;
    }
    return hash;
  }
}
