import 'package:awesome_alarm/utils/alarm_schedule.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('nextOccurrence schedules tomorrow when time has passed', () {
    final now = DateTime.now();
    final pastTime = TimeOfDay(hour: now.hour, minute: now.minute);
    final scheduled = nextOccurrence(pastTime);

    expect(scheduled.isAfter(now), isTrue);
    expect(
      scheduled.difference(now).inHours,
      lessThanOrEqualTo(24),
    );
  });

  test('nextOccurrence schedules today when time is still ahead', () {
    final now = DateTime.now();
    final futureMinute = (now.minute + 1) % 60;
    final futureHour = futureMinute <= now.minute ? now.hour + 1 : now.hour;
    if (futureHour >= 24) return;

    final futureTime = TimeOfDay(hour: futureHour, minute: futureMinute);
    final scheduled = nextOccurrence(futureTime);

    expect(scheduled.year, now.year);
    expect(scheduled.month, now.month);
    expect(scheduled.day, now.day);
  });
}
