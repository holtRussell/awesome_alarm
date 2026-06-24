import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:intl/intl.dart';
import 'package:timezone/data/latest.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

const windDownNotificationId = 2;
const windDownHoursBeforeAlarm = 9;

class WindDownNotifications {
  WindDownNotifications(this._plugin);

  final FlutterLocalNotificationsPlugin _plugin;

  static Future<WindDownNotifications> create() async {
    tz.initializeTimeZones();
    final plugin = FlutterLocalNotificationsPlugin();

    const androidSettings = AndroidInitializationSettings('@mipmap/ic_launcher');
    const iosSettings = DarwinInitializationSettings(
      requestAlertPermission: false,
      requestBadgePermission: false,
      requestSoundPermission: false,
    );

    await plugin.initialize(
      settings: const InitializationSettings(
        android: androidSettings,
        iOS: iosSettings,
      ),
    );

    final iosPlugin = plugin
        .resolvePlatformSpecificImplementation<
          IOSFlutterLocalNotificationsPlugin
        >();
    await iosPlugin?.requestPermissions(alert: true, badge: true, sound: true);

    return WindDownNotifications(plugin);
  }

  Future<void> scheduleForAlarm(DateTime alarmDateTime) async {
    await cancel();

    final windDownTime = alarmDateTime.subtract(
      const Duration(hours: windDownHoursBeforeAlarm),
    );
    if (!windDownTime.isAfter(DateTime.now())) return;

    final alarmLabel = DateFormat.jm().format(alarmDateTime);
    final androidDetails = AndroidNotificationDetails(
      'wind_down_channel',
      'Wind-down reminders',
      channelDescription:
          'Reminds you to start winding down before your scheduled wake-up.',
      importance: Importance.defaultImportance,
      priority: Priority.defaultPriority,
    );
    const iosDetails = DarwinNotificationDetails();

    await _plugin.zonedSchedule(
      id: windDownNotificationId,
      title: 'Wind-down time',
      body:
          'Your alarm is set for $alarmLabel. Start winding down for better rest.',
      scheduledDate: tz.TZDateTime.from(windDownTime, tz.local),
      notificationDetails: NotificationDetails(
        android: androidDetails,
        iOS: iosDetails,
      ),
      androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
    );
  }

  Future<void> cancel() async {
    await _plugin.cancel(id: windDownNotificationId);
  }
}
