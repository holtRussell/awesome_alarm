import 'package:flutter/material.dart';

enum PlanStatus { active, paused, completed, cancelled }

class PlanDay {
  const PlanDay({required this.date, required this.wakeTime});

  final DateTime date;
  final TimeOfDay wakeTime;

  DateTime get alarmDateTime =>
      DateTime(date.year, date.month, date.day, wakeTime.hour, wakeTime.minute);

  Map<String, dynamic> toJson() => {
    'date': date.toIso8601String(),
    'hour': wakeTime.hour,
    'minute': wakeTime.minute,
  };

  factory PlanDay.fromJson(Map<String, dynamic> json) {
    return PlanDay(
      date: DateTime.parse(json['date'] as String),
      wakeTime: TimeOfDay(
        hour: json['hour'] as int,
        minute: json['minute'] as int,
      ),
    );
  }
}

class WakePlan {
  const WakePlan({
    required this.currentWakeTime,
    required this.targetWakeTime,
    required this.deadline,
    required this.startDate,
    required this.status,
    required this.currentDayIndex,
    required this.schedule,
  });

  final TimeOfDay currentWakeTime;
  final TimeOfDay targetWakeTime;
  final DateTime deadline;
  final DateTime startDate;
  final PlanStatus status;
  final int currentDayIndex;
  final List<PlanDay> schedule;

  bool get isActive => status == PlanStatus.active;

  PlanDay? get currentDay {
    if (currentDayIndex < 0 || currentDayIndex >= schedule.length) {
      return null;
    }
    return schedule[currentDayIndex];
  }

  List<PlanDay> get upcomingDays {
    if (currentDayIndex >= schedule.length) return const [];
    return schedule.sublist(currentDayIndex);
  }

  WakePlan copyWith({
    TimeOfDay? currentWakeTime,
    TimeOfDay? targetWakeTime,
    DateTime? deadline,
    DateTime? startDate,
    PlanStatus? status,
    int? currentDayIndex,
    List<PlanDay>? schedule,
  }) {
    return WakePlan(
      currentWakeTime: currentWakeTime ?? this.currentWakeTime,
      targetWakeTime: targetWakeTime ?? this.targetWakeTime,
      deadline: deadline ?? this.deadline,
      startDate: startDate ?? this.startDate,
      status: status ?? this.status,
      currentDayIndex: currentDayIndex ?? this.currentDayIndex,
      schedule: schedule ?? this.schedule,
    );
  }

  Map<String, dynamic> toJson() => {
    'currentHour': currentWakeTime.hour,
    'currentMinute': currentWakeTime.minute,
    'targetHour': targetWakeTime.hour,
    'targetMinute': targetWakeTime.minute,
    'deadline': deadline.toIso8601String(),
    'startDate': startDate.toIso8601String(),
    'status': status.name,
    'currentDayIndex': currentDayIndex,
    'schedule': schedule.map((day) => day.toJson()).toList(),
  };

  factory WakePlan.fromJson(Map<String, dynamic> json) {
    return WakePlan(
      currentWakeTime: TimeOfDay(
        hour: json['currentHour'] as int,
        minute: json['currentMinute'] as int,
      ),
      targetWakeTime: TimeOfDay(
        hour: json['targetHour'] as int,
        minute: json['targetMinute'] as int,
      ),
      deadline: DateTime.parse(json['deadline'] as String),
      startDate: DateTime.parse(json['startDate'] as String),
      status: PlanStatus.values.byName(json['status'] as String),
      currentDayIndex: json['currentDayIndex'] as int,
      schedule: (json['schedule'] as List<dynamic>)
          .map((day) => PlanDay.fromJson(day as Map<String, dynamic>))
          .toList(),
    );
  }
}
