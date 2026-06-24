import 'package:alarm/alarm.dart';
import 'package:permission_handler/permission_handler.dart';

class AlarmPermissions {
  static Future<void> request() async {
    final notificationStatus = await Permission.notification.status;
    if (notificationStatus.isDenied) {
      await Permission.notification.request();
    }

    if (Alarm.android) {
      final exactAlarmStatus = await Permission.scheduleExactAlarm.status;
      if (exactAlarmStatus.isDenied) {
        await Permission.scheduleExactAlarm.request();
      }
    }
  }
}
