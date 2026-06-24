import 'package:awesome_alarm/services/alarm_scheduler.dart';
import 'package:awesome_alarm/services/plan_repository.dart';
import 'package:awesome_alarm/services/wind_down_notifications.dart';

class AppServices {
  AppServices({
    required this.repository,
    required this.windDownNotifications,
    required this.alarmScheduler,
  });

  final PlanRepository repository;
  final WindDownNotifications windDownNotifications;
  final AlarmScheduler alarmScheduler;

  static AppServices? _instance;

  static AppServices get instance {
    final services = _instance;
    if (services == null) {
      throw StateError('AppServices has not been initialized.');
    }
    return services;
  }

  static Future<AppServices> initialize() async {
    final repository = await PlanRepository.create();
    final windDownNotifications = await WindDownNotifications.create();
    final alarmScheduler = AlarmScheduler(repository, windDownNotifications);
    final services = AppServices(
      repository: repository,
      windDownNotifications: windDownNotifications,
      alarmScheduler: alarmScheduler,
    );
    _instance = services;
    return services;
  }
}
