import 'dart:io';

import 'package:awesome_alarm/models/wake_plan.dart';
import 'package:awesome_alarm/services/plan_repository.dart';
import 'package:awesome_alarm/services/wind_down_notifications.dart';
import 'package:alarm/alarm.dart';

const alarmId = 1;

class AlarmScheduler {
  AlarmScheduler(this._repository, this._windDownNotifications);

  final PlanRepository _repository;
  final WindDownNotifications _windDownNotifications;

  Future<void> ensureScheduled() async {
    final loadedPlan = _repository.loadPlan();
    if (loadedPlan == null || !loadedPlan.isActive) return;

    var plan = loadedPlan;

    while (plan.currentDay != null &&
        !plan.currentDay!.alarmDateTime.isAfter(DateTime.now())) {
      final nextIndex = plan.currentDayIndex + 1;
      if (nextIndex >= plan.schedule.length) {
        await _markCompleted(plan);
        return;
      }
      plan = plan.copyWith(currentDayIndex: nextIndex);
      await _repository.savePlan(plan);
    }

    final day = plan.currentDay;
    if (day == null) {
      await _markCompleted(plan);
      return;
    }

    final alarms = await Alarm.getAlarms();
    AlarmSettings? existing;
    for (final alarm in alarms) {
      if (alarm.id == alarmId) {
        existing = alarm;
        break;
      }
    }

    final targetDateTime = day.alarmDateTime;
    if (existing != null &&
        _sameMinute(existing.dateTime, targetDateTime)) {
      await _windDownNotifications.scheduleForAlarm(targetDateTime);
      return;
    }

    await schedulePlanDay(plan, day);
  }

  bool _sameMinute(DateTime a, DateTime b) {
    return a.year == b.year &&
        a.month == b.month &&
        a.day == b.day &&
        a.hour == b.hour &&
        a.minute == b.minute;
  }

  Future<void> schedulePlanDay(WakePlan plan, PlanDay day) async {
    if (!plan.isActive) return;

    final settings = _buildSettings(day.alarmDateTime);
    await Alarm.set(alarmSettings: settings);
    await _windDownNotifications.scheduleForAlarm(day.alarmDateTime);
  }

  Future<void> cancelScheduled() async {
    await Alarm.stop(alarmId);
    await _windDownNotifications.cancel();
  }

  Future<void> advancePlanAfterRing() async {
    final plan = _repository.loadPlan();
    if (plan == null || !plan.isActive) return;

    var nextIndex = plan.currentDayIndex + 1;
    WakePlan updated = plan.copyWith(currentDayIndex: nextIndex);

    if (nextIndex >= plan.schedule.length) {
      updated = updated.copyWith(status: PlanStatus.completed);
      await _repository.savePlan(updated);
      await cancelScheduled();
      return;
    }

    await _repository.savePlan(updated);
    final nextDay = updated.currentDay;
    if (nextDay != null) {
      await schedulePlanDay(updated, nextDay);
    }
  }

  Future<void> pausePlan() async {
    final plan = _repository.loadPlan();
    if (plan == null) return;
    await cancelScheduled();
    await _repository.savePlan(plan.copyWith(status: PlanStatus.paused));
  }

  Future<void> resumePlan() async {
    final plan = _repository.loadPlan();
    if (plan == null) return;
    final resumed = plan.copyWith(status: PlanStatus.active);
    await _repository.savePlan(resumed);
    await ensureScheduled();
  }

  Future<void> cancelPlan() async {
    await cancelScheduled();
    await _repository.clearPlan();
  }

  Future<void> saveActivePlan(WakePlan plan) async {
    await _repository.savePlan(plan);
    if (plan.isActive) {
      await ensureScheduled();
    }
  }

  Future<void> _markCompleted(WakePlan plan) async {
    await _repository.savePlan(plan.copyWith(status: PlanStatus.completed));
    await cancelScheduled();
  }

  AlarmSettings _buildSettings(DateTime dateTime) {
    return AlarmSettings(
      id: alarmId,
      dateTime: dateTime,
      loopAudio: true,
      vibrate: true,
      warningNotificationOnKill: Platform.isIOS,
      androidFullScreenIntent: true,
      volumeSettings: VolumeSettings.fade(
        volume: 0.8,
        fadeDuration: const Duration(seconds: 5),
        volumeEnforced: true,
      ),
      notificationSettings: const NotificationSettings(
        title: 'Awesome Alarm',
        body: 'Time to wake up!',
        stopButton: 'Stop',
      ),
    );
  }
}
