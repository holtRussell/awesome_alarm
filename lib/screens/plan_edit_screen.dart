import 'package:awesome_alarm/models/wake_plan.dart';
import 'package:awesome_alarm/services/app_services.dart';
import 'package:awesome_alarm/services/plan_engine.dart';
import 'package:awesome_alarm/utils/time_utils.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

class PlanEditScreen extends StatefulWidget {
  const PlanEditScreen({super.key, required this.plan});

  final WakePlan plan;

  @override
  State<PlanEditScreen> createState() => _PlanEditScreenState();
}

class _PlanEditScreenState extends State<PlanEditScreen> {
  late TimeOfDay _currentWake;
  late TimeOfDay _targetWake;
  late DateTime _deadline;
  List<String> _errors = const [];
  List<String> _warnings = const [];
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _currentWake = widget.plan.currentWakeTime;
    _targetWake = widget.plan.targetWakeTime;
    _deadline = widget.plan.deadline;
    _refreshValidation();
  }

  void _refreshValidation() {
    final result = PlanEngine.generate(
      currentWakeTime: _currentWake,
      targetWakeTime: _targetWake,
      deadline: _deadline,
      startDate: widget.plan.startDate,
      currentDayIndex: widget.plan.currentDayIndex,
      status: widget.plan.status,
    );
    setState(() {
      _errors = result.errors;
      _warnings = result.warnings;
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
      _refreshValidation();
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
      _refreshValidation();
    }
  }

  Future<void> _saveChanges() async {
    final result = PlanEngine.generate(
      currentWakeTime: _currentWake,
      targetWakeTime: _targetWake,
      deadline: _deadline,
      startDate: widget.plan.startDate,
      currentDayIndex: widget.plan.currentDayIndex,
      status: widget.plan.status,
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
      appBar: AppBar(title: const Text('Edit wake plan')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(24),
          children: [
            Text(
              'Adjust your goals. Your progress (day '
              '${widget.plan.currentDayIndex + 1}) is preserved and upcoming '
              'days will be recalculated.',
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            const SizedBox(height: 24),
            _EditTimeTile(
              label: 'Current wake baseline',
              time: _currentWake,
              onTap: () => _pickTime(
                initial: _currentWake,
                onSelected: (time) => setState(() => _currentWake = time),
                helpText: 'Updated current wake time',
              ),
            ),
            const SizedBox(height: 12),
            _EditTimeTile(
              label: 'Target wake time',
              time: _targetWake,
              onTap: () => _pickTime(
                initial: _targetWake,
                onSelected: (time) => setState(() => _targetWake = time),
                helpText: 'Updated target wake time',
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
            FilledButton(
              onPressed: _errors.isNotEmpty || _isSaving ? null : _saveChanges,
              child: _isSaving
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Text('Save and update plan'),
            ),
          ],
        ),
      ),
    );
  }
}

class _EditTimeTile extends StatelessWidget {
  const _EditTimeTile({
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
        style: Theme.of(context).textTheme.titleLarge,
      ),
      trailing: const Icon(Icons.access_time),
      onTap: onTap,
    );
  }
}
