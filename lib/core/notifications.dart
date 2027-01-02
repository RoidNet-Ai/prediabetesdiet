import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

/// One reminder a day, at the hour the person picked.
///
/// The notification is scheduled as a daily repeat at a fixed instant, which is
/// the only shape that keeps firing when the app is not opened. The instant is
/// worked out from the phone's local clock and then stored in UTC, so a phone
/// in another timezone still fires at the hour that was chosen when it was set;
/// the app re-schedules on every launch and whenever the time changes, which is
/// also what corrects a daylight-saving shift.
class ReminderService {
  ReminderService._();

  static final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  static const int _id = 1001;
  static const String _channelId = 'daily_reminder';
  static const String _channelName = 'Daily reminder';
  static const String _channelNameAr = 'تذكير يومي';

  static bool _ready = false;
  static bool permissionDenied = false;

  static Future<void> init() async {
    if (_ready || kIsWeb) return;
    tzdata.initializeTimeZones();
    const android = AndroidInitializationSettings('@mipmap/ic_launcher');
    const ios = DarwinInitializationSettings(
      requestAlertPermission: false,
      requestBadgePermission: false,
      requestSoundPermission: false,
    );
    try {
      await _plugin.initialize(
        settings: const InitializationSettings(android: android, iOS: ios),
      );
      _ready = true;
    } catch (e) {
      debugPrint('Reminder: init failed $e');
    }
  }

  /// Asks the platform once, when the person turns the reminder on. Returns
  /// whether notifications are allowed afterwards.
  static Future<bool> requestPermission() async {
    await init();
    if (!_ready) return false;
    try {
      if (Platform.isAndroid) {
        final android = _plugin.resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>();
        final granted = await android?.requestNotificationsPermission();
        permissionDenied = granted == false;
        return granted ?? true;
      }
      final ios = _plugin.resolvePlatformSpecificImplementation<
          IOSFlutterLocalNotificationsPlugin>();
      final granted = await ios?.requestPermissions(alert: true, sound: true);
      permissionDenied = granted == false;
      return granted ?? true;
    } catch (e) {
      debugPrint('Reminder: permission failed $e');
      return false;
    }
  }

  static NotificationDetails _details(bool arabic) => NotificationDetails(
        android: AndroidNotificationDetails(
          _channelId,
          arabic ? _channelNameAr : _channelName,
          channelDescription: arabic
              ? 'تذكير واحد في اليوم لترتيب طبقك وتسجيل يومك.'
              : 'One reminder a day to build your plate and log your day.',
          importance: Importance.defaultImportance,
          priority: Priority.defaultPriority,
        ),
        iOS: const DarwinNotificationDetails(),
      );

  /// The next instant this reminder should fire, from the local clock.
  @visibleForTesting
  static DateTime nextOccurrence(DateTime now, int hour, int minute) {
    var next = DateTime(now.year, now.month, now.day, hour, minute);
    if (!next.isAfter(now)) next = next.add(const Duration(days: 1));
    return next;
  }

  static Future<bool> schedule({
    required bool enabled,
    required int hour,
    required int minute,
    required String title,
    required String body,
    required bool arabic,
  }) async {
    await init();
    if (!_ready) return false;
    try {
      await _plugin.cancel(id: _id);
      if (!enabled) return true;
      final next = nextOccurrence(DateTime.now(), hour, minute);
      await _plugin.zonedSchedule(
        id: _id,
        title: title,
        body: body,
        scheduledDate: tz.TZDateTime.from(next.toUtc(), tz.UTC),
        notificationDetails: _details(arabic),
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        matchDateTimeComponents: DateTimeComponents.time,
      );
      return true;
    } catch (e) {
      debugPrint('Reminder: schedule failed $e');
      return false;
    }
  }

  static Future<void> cancel() async {
    if (!_ready) return;
    try {
      await _plugin.cancel(id: _id);
    } catch (_) {}
  }
}
