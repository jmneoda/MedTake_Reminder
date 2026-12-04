import 'package:flutter/material.dart';

/// Small helpers for showing dates and times the same way everywhere.
class DateText {
  static const _months = [
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
  ];
  static const _weekdays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

  /// 6:00 AM
  static String time(TimeOfDay t) {
    final h = t.hourOfPeriod == 0 ? 12 : t.hourOfPeriod;
    final m = t.minute.toString().padLeft(2, '0');
    final period = t.period == DayPeriod.am ? 'AM' : 'PM';
    return '$h:$m $period';
  }

  /// 06:00, for storing and comparing dose times.
  static String storageTime(TimeOfDay t) {
    final h = t.hour.toString().padLeft(2, '0');
    final m = t.minute.toString().padLeft(2, '0');
    return '$h:$m';
  }

  /// Turns "06:00" into a TimeOfDay.
  static TimeOfDay parseTime(String text) {
    final parts = text.split(':');
    return TimeOfDay(hour: int.parse(parts[0]), minute: int.parse(parts[1]));
  }

  /// Thu
  static String weekday(DateTime d) => _weekdays[d.weekday - 1];

  /// Nov 5
  static String monthDay(DateTime d) => '${_months[d.month - 1]} ${d.day}';

  /// Nov 5, 2026
  static String fullDate(DateTime d) => '${monthDay(d)}, ${d.year}';

  /// The date at midnight (the time part removed).
  static DateTime dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

  static bool sameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;
}