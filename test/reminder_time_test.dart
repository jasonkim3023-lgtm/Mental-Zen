import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:mental_zen/features/reminders/reminder_time.dart';

void main() {
  test('format pads hours and minutes', () {
    expect(ReminderTime.format(const TimeOfDay(hour: 7, minute: 5)), '07:05');
  });

  test('parse valid and invalid values', () {
    expect(ReminderTime.parse('20:30'), const TimeOfDay(hour: 20, minute: 30));
    expect(ReminderTime.parse('7:05'), const TimeOfDay(hour: 7, minute: 5));
    expect(ReminderTime.parse('24:00'), isNull);
    expect(ReminderTime.parse('12:60'), isNull);
    expect(ReminderTime.parse('noon'), isNull);
    expect(ReminderTime.parse(null), isNull);
  });

  test('nextInstance is later today when the time has not passed', () {
    final now = DateTime(2026, 12, 9, 18, 0);
    expect(ReminderTime.nextInstance(const TimeOfDay(hour: 20, minute: 0), now),
        DateTime(2026, 12, 9, 20, 0));
  });

  test('nextInstance is tomorrow when the time has passed or is now', () {
    final now = DateTime(2026, 12, 9, 20, 0);
    expect(ReminderTime.nextInstance(const TimeOfDay(hour: 20, minute: 0), now),
        DateTime(2026, 12, 10, 20, 0));
    expect(ReminderTime.nextInstance(const TimeOfDay(hour: 8, minute: 0), now),
        DateTime(2026, 12, 10, 8, 0));
  });

  test('nextInstance rolls over month end', () {
    final now = DateTime(2026, 12, 31, 23, 0);
    expect(ReminderTime.nextInstance(const TimeOfDay(hour: 9, minute: 0), now),
        DateTime(2027, 1, 1, 9, 0));
  });
}
