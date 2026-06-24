import 'package:awesome_alarm/models/wake_plan.dart';
import 'package:awesome_alarm/services/app_services.dart';
import 'package:awesome_alarm/services/plan_engine.dart';
import 'package:awesome_alarm/utils/time_utils.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

class PlanSetupScreen extends StatefulWidget {
  const PlanSetupScreen({super.key});

  @override
  State<PlanSetupScreen> createState() => _PlanSetupScreenState();
}

class _PlanSetupScreenState extends State<PlanSetupScreen> {
  TimeOfDay _currentWake = const TimeOfDay(hour: 8, minute: 0);
  TimeOfDay _targetWake = const TimeOfDay(hour: 6, minute: 0);
  DateTime _deadline = dateOnly(
    DateTime.now(),
  ).add(const Duration(days: 14));
  List<String> _errors = const [];
  List<String> _warnings = const [];
  List<PlanDay> _preview = const [];
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _refreshPreview();
  }

  void _refreshPreview() {
    final result = PlanEngine.generate(
      currentWakeTime: _currentWake,
      targetWakeTime: _targetWake,
      deadline: _deadline,
    );
    setState(() {
      _errors = result.errors;
      _warnings = result.warnings;
      _preview = result.plan?.schedule ?? const [];
    });
  }

  Future<void> _pickTime({
    required TimeOfDay initial,
    required ValueChanged<TimeOfDay> onSelected,
    required String helpText,
  }) async {
    final picked = await showTimePicker(
      context: context,
      initialTime: initial,
      helpText: helpText,
    );
    if (picked != null) {
      onSelected(picked);
      _refreshPreview();
    }
  }

  Future<void> _pickDeadline() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _deadline,
      firstDate: dateOnly(DateTime.now()).add(const Duration(days: 1)),
      lastDate: dateOnly(DateTime.now()).add(const Duration(days: 365)),
      helpText: 'Transition deadline',
    );
    if (picked != null) {
      setState(() => _deadline = dateOnly(picked));
      _refreshPreview();
    }
  }

  Future<void> _startPlan() async {
    final result = PlanEngine.generate(
      currentWakeTime: _currentWake,
      targetWakeTime: _targetWake,
      deadline: _deadline,
    );
    if (!result.isValid || result.plan == null) {
      setState(() => _errors = result.errors);
      return;
    }

    setState(() => _isSaving = true);
    try {
      await AppServices.instance.alarmScheduler.saveActivePlan(result.plan!);
      if (mounted) {
        Navigator.of(context).pop(true);
      }
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final dateFormat = DateFormat.yMMMd();

    return Scaffold(
      appBar: AppBar(title: const Text('Create wake plan')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(24),
          children: [
            _TimeTile(
              label: 'Current wake time',
              time: _currentWake,
              onTap: () => _pickTime(
                initial: _currentWake,
                onSelected: (time) => setState(() => _currentWake = time),
                helpText: 'When do you wake up now?',
              ),
            ),
            const SizedBox(height: 12),
            _TimeTile(
              label: 'Target wake time',
              time: _targetWake,
              onTap: () => _pickTime(
                initial: _targetWake,
                onSelected: (time) => setState(() => _targetWake = time),
                helpText: 'When do you want to wake up?',
              ),
            ),
            const SizedBox(height: 12),
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Deadline'),
              subtitle: Text(dateFormat.format(_deadline)),
              trailing: const Icon(Icons.calendar_today),
              onTap: _pickDeadline,
            ),
            if (_errors.isNotEmpty) ...[
              const SizedBox(height: 16),
              ..._errors.map(
                (error) => Text(
                  error,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              ),
            ],
            if (_warnings.isNotEmpty) ...[
              const SizedBox(height: 16),
              ..._warnings.map(
                (warning) => Text(
                  warning,
                  style: TextStyle(
                    color: Theme.of(context).colorScheme.tertiary,
                  ),
                ),
              ),
            ],
            const SizedBox(height: 24),
            Text(
              'Schedule preview',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            if (_preview.isEmpty)
              const Text('Fix the errors above to see your plan.')
            else
              ..._preview.take(7).map((day) {
                return ListTile(
                  contentPadding: EdgeInsets.zero,
                  dense: true,
                  leading: Text(dateFormat.format(day.date)),
                  trailing: Text(day.wakeTime.format(context)),
                );
              }),
            if (_preview.length > 7)
              Text('... and ${_preview.length - 7} more days'),
            const SizedBox(height: 24),
            FilledButton(
              onPressed: _errors.isNotEmpty || _isSaving ? null : _startPlan,
              child: _isSaving
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Text('Start plan'),
            ),
          ],
        ),
      ),
    );
  }
}

class _TimeTile extends StatelessWidget {
  const _TimeTile({
    required this.label,
    required this.time,
    required this.onTap,
  });

  final String label;
  final TimeOfDay time;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      title: Text(label),
      subtitle: Text(
        time.format(context),
        style: Theme.of(context).textTheme.headlineSmall,
      ),
      trailing: const Icon(Icons.access_time),
      onTap: onTap,
    );
  }
}
