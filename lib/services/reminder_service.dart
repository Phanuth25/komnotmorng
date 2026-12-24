import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:komnotmorng2/models/schedules/schedules_model.dart';
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

/// Phone notifications for tasks (Android and iOS only).
class ReminderService {
  static final _plugin = FlutterLocalNotificationsPlugin();
  static bool _ready = false;
  static bool _timeZonesReady = false;
  static bool _askedExact = false;
  static Future<void> _queue = Future.value();

  static bool get _isPhone =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);

  static AndroidFlutterLocalNotificationsPlugin? get _android => _plugin
      .resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin
      >();

  /// Replaces all waiting notifications with ones that match [tasks].
  /// Calls run one at a time, so an old list cannot overwrite a newer one.
  static Future<void> sync(List<Schedule> tasks) {
    if (!_isPhone) return Future.value();
    final copy = List.of(tasks);
    return _queue = _queue.then((_) => _sync(copy));
  }

  static Future<void> _sync(List<Schedule> tasks) async {
    try {
      await _init();
      await _plugin.cancelAllPendingNotifications();

      final wanted =
          tasks
              .where(
                (t) =>
                    t.notification &&
                    t.status != 'completed' &&
                    t.status != 'cancelled' &&
                    t.localStartAt.isAfter(DateTime.now()),
              )
              .toList()
            ..sort((a, b) => a.localStartAt.compareTo(b.localStartAt));
      if (wanted.isEmpty) return;

      await _askPermission();
      final exact = await _android?.canScheduleExactNotifications() ?? false;
      final mode = exact
          ? AndroidScheduleMode.exactAllowWhileIdle
          : AndroidScheduleMode.inexactAllowWhileIdle;

      // iOS keeps only 64 waiting notifications: 30 tasks x 2 is safe
      for (final t in wanted.take(30)) {
        final start = t.localStartAt;
        await _schedule(
          t.id * 2,
          t.title,
          'Starts in 5 minutes',
          start.subtract(const Duration(minutes: 5)),
          mode,
        );
        await _schedule(t.id * 2 + 1, t.title, 'Starts now', start, mode);
      }
    } catch (e) {
      debugPrint('Reminder error: $e'); // never break the task list
    }
  }

  static Future<void> _init() async {
    if (_ready) return;
    if (!_timeZonesReady) {
      tzdata.initializeTimeZones();
      _timeZonesReady = true;
    }
    await _plugin.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
        iOS: DarwinInitializationSettings(
          requestAlertPermission: false, // we ask later, when needed
          requestBadgePermission: false,
          requestSoundPermission: false,
        ),
      ),
    );
    _ready = true;
  }

  /// Call when the user turns "Remind me" on.
  /// Returns false only if notifications were refused.
  static Future<bool> askPermission() async {
    if (!_isPhone) return true;
    try {
      await _init();
      return await _askPermission();
    } catch (e) {
      debugPrint('Permission error: $e');
      return true; // unknown, so don't show a wrong warning
    }
  }

  static Future<bool> _askPermission() async {
    final ios = await _plugin
        .resolvePlatformSpecificImplementation<
          IOSFlutterLocalNotificationsPlugin
        >()
        ?.requestPermissions(alert: true, sound: true);

    final android = await _android?.requestNotificationsPermission();
    if ((ios ?? android) == false) return false;

    // Opens a settings page, so only do it once per app run
    if (!_askedExact &&
        await _android?.canScheduleExactNotifications() == false) {
      _askedExact = true;
      await _android?.requestExactAlarmsPermission();
    }
    return true;
  }

  static Future<void> _schedule(
    int id,
    String title,
    String body,
    DateTime time,
    AndroidScheduleMode mode,
  ) async {
    if (!time.isAfter(DateTime.now())) return; // already passed
    await _plugin.zonedSchedule(
      id: id,
      title: title,
      body: body,
      // UTC keeps the same moment, so no time zone setup is needed
      scheduledDate: tz.TZDateTime.from(time, tz.UTC),
      notificationDetails: const NotificationDetails(
        android: AndroidNotificationDetails(
          'task_reminders',
          'Task reminders',
          importance: Importance.high,
          priority: Priority.high,
        ),
        iOS: DarwinNotificationDetails(),
      ),
      androidScheduleMode: mode,
    );
  }
}