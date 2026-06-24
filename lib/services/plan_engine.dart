import 'package:awesome_alarm/models/wake_plan.dart';
import 'package:awesome_alarm/utils/time_utils.dart';
import 'package:flutter/material.dart';

class PlanGenerationResult {
  const PlanGenerationResult({
    required this.errors,
    required this.warnings,
    this.plan,
  });

  final List<String> errors;
  final List<String> warnings;
  final WakePlan? plan;

  bool get isValid => errors.isEmpty && plan != null;
}

class PlanEngine {
  static PlanGenerationResult generate({
    required TimeOfDay currentWakeTime,
    required TimeOfDay targetWakeTime,
    required DateTime deadline,
    DateTime? startDate,
    int currentDayIndex = 0,
    PlanStatus status = PlanStatus.active,
  }) {
    final errors = <String>[];
    final warnings = <String>[];

    final currentMinutes = minutesOfDay(currentWakeTime);
    final targetMinutes = minutesOfDay(targetWakeTime);
    final totalShift = currentMinutes - targetMinutes;

    if (totalShift <= 0) {
      errors.add(
        'Target wake time must be earlier than your current wake time.',
      );
    }

    final tomorrow = dateOnly(DateTime.now()).add(const Duration(days: 1));
    final deadlineDate = dateOnly(deadline);

    if (!deadlineDate.isAfter(dateOnly(DateTime.now()))) {
      errors.add('Deadline must be at least tomorrow.');
    }

    if (errors.isNotEmpty) {
      return PlanGenerationResult(errors: errors, warnings: warnings);
    }

    final numDays = inclusiveDayCount(tomorrow, deadlineDate);
    if (numDays <= 0) {
      errors.add('Deadline must allow at least one scheduled day.');
      return PlanGenerationResult(errors: errors, warnings: warnings);
    }

    final dailyStep = totalShift / numDays;
    final schedule = _buildSchedule(
      startDate: tomorrow,
      numDays: numDays,
      currentMinutes: currentMinutes,
      targetMinutes: targetMinutes,
      dailyStep: dailyStep,
    );

    if (dailyStep > 30) {
      warnings.add(
        'You will shift about ${dailyStep.toStringAsFixed(1)} minutes earlier '
        'each day. Consider a later deadline for a gentler transition.',
      );
    }

    final clampedDayIndex = _clampDayIndex(currentDayIndex, schedule.length);
    final resolvedStatus = schedule.isEmpty && currentDayIndex > 0
        ? PlanStatus.completed
        : status;

    final plan = WakePlan(
      currentWakeTime: currentWakeTime,
      targetWakeTime: targetWakeTime,
      deadline: deadlineDate,
      startDate: startDate ?? dateOnly(DateTime.now()),
      status: resolvedStatus,
      currentDayIndex: clampedDayIndex,
      schedule: schedule,
    );

    return PlanGenerationResult(
      errors: errors,
      warnings: warnings,
      plan: plan,
    );
  }

  static List<PlanDay> _buildSchedule({
    required DateTime startDate,
    required int numDays,
    required int currentMinutes,
    required int targetMinutes,
    required double dailyStep,
  }) {
    final schedule = <PlanDay>[];

    for (var dayIndex = 0; dayIndex < numDays; dayIndex++) {
      final day = startDate.add(Duration(days: dayIndex));
      final shiftMinutes = (dayIndex + 1) * dailyStep;
      final rawWakeMinutes = currentMinutes - shiftMinutes;
      final cappedWakeMinutes = rawWakeMinutes < targetMinutes
          ? targetMinutes.toDouble()
          : rawWakeMinutes;
      final wakeMinutes = _roundToMinuteIfNeeded(cappedWakeMinutes);

      schedule.add(
        PlanDay(
          date: day,
          wakeTime: timeOfDayFromMinutes(wakeMinutes),
        ),
      );
    }

    return schedule;
  }

  static int _clampDayIndex(int index, int scheduleLength) {
    if (scheduleLength <= 0) {
      return 0;
    }
    if (index < 0) {
      return 0;
    }
    if (index >= scheduleLength) {
      return scheduleLength - 1;
    }
    return index;
  }

  static int _roundToMinuteIfNeeded(double minutes) {
    if (minutes.isNaN || minutes.isInfinite) {
      throw ArgumentError.value(minutes, 'minutes', 'Must be a finite number.');
    }
    return minutes.round();
  }
}
