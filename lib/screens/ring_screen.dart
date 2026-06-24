import 'package:alarm/alarm.dart';
import 'package:awesome_alarm/models/wake_plan.dart';
import 'package:flutter/material.dart';

class RingScreen extends StatelessWidget {
  const RingScreen({
    super.key,
    required this.alarmSettings,
    this.plan,
  });

  final AlarmSettings alarmSettings;
  final WakePlan? plan;

  Future<void> _stopAlarm(BuildContext context) async {
    await Alarm.stop(alarmSettings.id);
    if (context.mounted) {
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final time = TimeOfDay.fromDateTime(alarmSettings.dateTime);
    final formattedTime = time.format(context);
    final dayLabel = plan == null
        ? null
        : 'Day ${plan!.currentDayIndex + 1} of ${plan!.schedule.length}';

    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.primaryContainer,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.alarm,
                size: 96,
                color: Theme.of(context).colorScheme.primary,
              ),
              const SizedBox(height: 24),
              Text(
                formattedTime,
                style: Theme.of(context).textTheme.displayLarge?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              if (dayLabel != null) ...[
                const SizedBox(height: 8),
                Text(dayLabel, style: Theme.of(context).textTheme.titleMedium),
              ],
              if (plan != null) ...[
                const SizedBox(height: 4),
                Text(
                  'Target ${plan!.targetWakeTime.format(context)}',
                  style: Theme.of(context).textTheme.bodyLarge,
                ),
              ],
              const SizedBox(height: 8),
              Text(
                'Wake up!',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const Spacer(),
              FilledButton.icon(
                onPressed: () => _stopAlarm(context),
                icon: const Icon(Icons.alarm_off),
                label: const Text('Stop alarm'),
                style: FilledButton.styleFrom(
                  minimumSize: const Size(double.infinity, 56),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
