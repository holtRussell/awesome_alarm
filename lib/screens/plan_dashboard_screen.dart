import 'dart:async';

import 'package:alarm/alarm.dart';
import 'package:alarm/utils/alarm_set.dart';
import 'package:awesome_alarm/models/wake_plan.dart';
import 'package:awesome_alarm/screens/plan_edit_screen.dart';
import 'package:awesome_alarm/screens/plan_setup_screen.dart';
import 'package:awesome_alarm/screens/ring_screen.dart';
import 'package:awesome_alarm/services/app_services.dart';
import 'package:awesome_alarm/services/permissions.dart';
import 'package:awesome_alarm/services/wind_down_notifications.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

class PlanDashboardScreen extends StatefulWidget {
  const PlanDashboardScreen({super.key});

  @override
  State<PlanDashboardScreen> createState() => _PlanDashboardScreenState();
}

class _PlanDashboardScreenState extends State<PlanDashboardScreen> {
  WakePlan? _plan;
  StreamSubscription<AlarmSet>? _ringSubscription;
  StreamSubscription<AlarmSet>? _updateSubscription;

  @override
  void initState() {
    super.initState();
    unawaited(_init());
  }

  Future<void> _init() async {
    await AlarmPermissions.request();
    await _loadPlan();
    _ringSubscription = Alarm.ringing.listen(_onAlarmRinging);
    _updateSubscription = Alarm.scheduled.listen((_) => _loadPlan());
  }

  Future<void> _loadPlan() async {
    final plan = AppServices.instance.repository.loadPlan();
    if (mounted) {
      setState(() => _plan = plan);
    }
  }

  Future<void> _onAlarmRinging(AlarmSet alarms) async {
    if (alarms.alarms.isEmpty || !mounted) return;

    final planBeforeAdvance = AppServices.instance.repository.loadPlan();
    await AppServices.instance.alarmScheduler.advancePlanAfterRing();

    if (!mounted) return;
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (context) => RingScreen(
          alarmSettings: alarms.alarms.first,
          plan: planBeforeAdvance,
        ),
      ),
    );
    await _loadPlan();
  }

  Future<void> _openSetup() async {
    final created = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(builder: (context) => const PlanSetupScreen()),
    );
    if (created == true) {
      await _loadPlan();
    }
  }

  Future<void> _openEdit(WakePlan plan) async {
    final updated = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (context) => PlanEditScreen(plan: plan),
      ),
    );
    if (updated == true) {
      await _loadPlan();
    }
  }

  Future<void> _pausePlan() async {
    await AppServices.instance.alarmScheduler.pausePlan();
    await _loadPlan();
  }

  Future<void> _resumePlan() async {
    await AppServices.instance.alarmScheduler.resumePlan();
    await _loadPlan();
  }

  Future<void> _cancelPlan() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Cancel plan?'),
        content: const Text(
          'This removes your wake-up plan and cancels all scheduled alarms.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Keep plan'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Cancel plan'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    await AppServices.instance.alarmScheduler.cancelPlan();
    if (mounted) {
      setState(() => _plan = null);
    }
  }

  @override
  void dispose() {
    _ringSubscription?.cancel();
    _updateSubscription?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final plan = _plan;
    final dateFormat = DateFormat.yMMMd();
    final timeFormat = DateFormat.jm();

    if (plan == null ||
        plan.status == PlanStatus.cancelled ||
        (plan.status == PlanStatus.completed &&
            plan.currentDayIndex >= plan.schedule.length)) {
      return Scaffold(
        appBar: AppBar(title: const Text('Awesome Alarm')),
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Spacer(),
                Icon(
                  Icons.wb_sunny_outlined,
                  size: 72,
                  color: Theme.of(context).colorScheme.primary,
                ),
                const SizedBox(height: 16),
                Text(
                  'Shift your wake-up time gradually',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
                const SizedBox(height: 8),
                Text(
                  'Set your current wake time, target wake time, and a '
                  'deadline. We will schedule a slightly earlier alarm each day.',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
                const Spacer(),
                FilledButton(
                  onPressed: _openSetup,
                  child: const Text('Create wake plan'),
                ),
              ],
            ),
          ),
        ),
      );
    }

    final currentDay = plan.currentDay;
    final progress = plan.schedule.isEmpty
        ? 0.0
        : plan.currentDayIndex / plan.schedule.length;
    final upcoming = plan.upcomingDays.take(5).toList();
    final windDownTime = currentDay?.alarmDateTime.subtract(
      const Duration(hours: windDownHoursBeforeAlarm),
    );

    return Scaffold(
      appBar: AppBar(
        title: const Text('Awesome Alarm'),
        centerTitle: true,
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(24),
          children: [
            if (plan.status == PlanStatus.paused)
              Card(
                color: Theme.of(context).colorScheme.secondaryContainer,
                child: const ListTile(
                  leading: Icon(Icons.pause_circle_outline),
                  title: Text('Plan paused'),
                  subtitle: Text('Resume to continue your transition.'),
                ),
              ),
            if (plan.status == PlanStatus.completed)
              Card(
                color: Theme.of(context).colorScheme.primaryContainer,
                child: const ListTile(
                  leading: Icon(Icons.check_circle_outline),
                  title: Text('Plan complete'),
                  subtitle: Text('You reached your target wake time.'),
                ),
              ),
            Text(
              'Day ${plan.currentDayIndex + 1} of ${plan.schedule.length}',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            LinearProgressIndicator(value: progress.clamp(0.0, 1.0)),
            const SizedBox(height: 24),
            if (currentDay != null) ...[
              Text(
                currentDay.wakeTime.format(context),
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.displayMedium?.copyWith(
                  fontWeight: FontWeight.w300,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Next alarm: ${dateFormat.format(currentDay.date)} at '
                '${timeFormat.format(currentDay.alarmDateTime)}',
                textAlign: TextAlign.center,
              ),
              if (windDownTime != null &&
                  windDownTime.isAfter(DateTime.now())) ...[
                const SizedBox(height: 8),
                Text(
                  'Wind-down reminder: ${dateFormat.format(windDownTime)} at '
                  '${timeFormat.format(windDownTime)}',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ] else
              const Text('No upcoming alarms in this plan.'),
            const SizedBox(height: 8),
            Text(
              'Target: ${plan.targetWakeTime.format(context)} by '
              '${dateFormat.format(plan.deadline)}',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            const SizedBox(height: 24),
            Text(
              'Upcoming',
              style: Theme.of(context).textTheme.titleSmall,
            ),
            const SizedBox(height: 8),
            ...upcoming.map(
              (day) => ListTile(
                contentPadding: EdgeInsets.zero,
                dense: true,
                leading: Text(dateFormat.format(day.date)),
                trailing: Text(day.wakeTime.format(context)),
              ),
            ),
            const SizedBox(height: 24),
            if (plan.status == PlanStatus.paused)
              FilledButton.icon(
                onPressed: _resumePlan,
                icon: const Icon(Icons.play_arrow),
                label: const Text('Resume plan'),
              )
            else if (plan.status == PlanStatus.active) ...[
              OutlinedButton.icon(
                onPressed: _pausePlan,
                icon: const Icon(Icons.pause),
                label: const Text('Pause plan'),
              ),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: () => _openEdit(plan),
                icon: const Icon(Icons.edit),
                label: const Text('Edit plan'),
              ),
              const SizedBox(height: 12),
              TextButton.icon(
                onPressed: _cancelPlan,
                icon: const Icon(Icons.delete_outline),
                label: const Text('Cancel plan'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
