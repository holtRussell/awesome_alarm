import 'package:alarm/alarm.dart';
import 'package:awesome_alarm/screens/plan_dashboard_screen.dart';
import 'package:awesome_alarm/services/app_services.dart';
import 'package:awesome_alarm/services/permissions.dart';
import 'package:flutter/material.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Alarm.init();
  final services = await AppServices.initialize();
  await AlarmPermissions.request();
  await services.alarmScheduler.ensureScheduled();
  runApp(const AwesomeAlarmApp());
}

class AwesomeAlarmApp extends StatelessWidget {
  const AwesomeAlarmApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Awesome Alarm',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: Colors.indigo,
          brightness: Brightness.light,
        ),
        useMaterial3: true,
      ),
      darkTheme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: Colors.indigo,
          brightness: Brightness.dark,
        ),
        useMaterial3: true,
      ),
      home: const PlanDashboardScreen(),
    );
  }
}
