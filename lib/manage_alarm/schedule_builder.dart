import 'package:flutter/material.dart';

/// Makes the list of dose date-times for a schedule.
/// Example: 3 times a day for 7 days gives 21 date-times.
class ScheduleBuilder {
  static int maximumDaysForStock({
    required int availableQuantity,
    required int timesPerDay,
  }) {
    if (availableQuantity <= 0 || timesPerDay <= 0) return 0;
    return (availableQuantity + timesPerDay - 1) ~/ timesPerDay;
  }

  static List<DateTime> doseTimes({
    required DateTime startDate,
    required List<TimeOfDay> times,
    required int days,
  }) {
    final sorted = [...times]
      ..sort((a, b) => (a.hour * 60 + a.minute).compareTo(b.hour * 60 + b.minute));

    final result = <DateTime>[];
    for (var day = 0; day < days; day++) {
      for (final t in sorted) {
        result.add(DateTime(
          startDate.year,
          startDate.month,
          startDate.day + day,
          t.hour,
          t.minute,
        ));
      }
    }
    return result;
  }

  static List<DateTime> availableDoseTimes({
    required DateTime startDate,
    required List<TimeOfDay> times,
    required int days,
    required int availableQuantity,
    DateTime? now,
  }) {
    if (availableQuantity <= 0) return const [];

    final currentTime = now ?? DateTime.now();
    return doseTimes(startDate: startDate, times: times, days: days)
        .where((doseTime) => !doseTime.isBefore(currentTime))
        .take(availableQuantity)
        .toList();
  }
}