import 'package:flutter/material.dart';

/// Pure helpers for the daily reminder time (no plugins, easy to test).
class ReminderTime {
  ReminderTime._();

  static const TimeOfDay defaultTime = TimeOfDay(hour: 20, minute: 0);

  /// "HH:mm" as stored in users/{uid}.reminderTime.
  static String format(TimeOfDay t) =>
      '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';

  /// Parses "HH:mm". Returns null for anything invalid.
  static TimeOfDay? parse(String? value) {
    if (value == null) return null;
    final match = RegExp(r'^(\d{1,2}):(\d{2})$').firstMatch(value.trim());
    if (match == null) return null;
    final h = int.parse(match.group(1)!);
    final m = int.parse(match.group(2)!);
    if (h > 23 || m > 59) return null;
    return TimeOfDay(hour: h, minute: m);
  }

  /// The next moment (today or tomorrow) that matches [time], in local time.
  static DateTime nextInstance(TimeOfDay time, DateTime now) {
    var next = DateTime(now.year, now.month, now.day, time.hour, time.minute);
    if (!next.isAfter(now)) next = next.add(const Duration(days: 1));
    return next;
  }
}
