import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medtake_reminder/manage_alarm/schedule_builder.dart';

void main() {
  test('limits a partial final day to the available medicine quantity', () {
    final doses = ScheduleBuilder.availableDoseTimes(
      startDate: DateTime(2026, 1, 1),
      times: const [
        TimeOfDay(hour: 6, minute: 0),
        TimeOfDay(hour: 12, minute: 0),
        TimeOfDay(hour: 18, minute: 0),
        TimeOfDay(hour: 22, minute: 0),
      ],
      days: 3,
      availableQuantity: 10,
      now: DateTime(2025, 12, 31),
    );

    expect(doses, hasLength(10));
    expect(doses.last, DateTime(2026, 1, 3, 12));
    expect(
      ScheduleBuilder.maximumDaysForStock(
        availableQuantity: 10,
        timesPerDay: 4,
      ),
      3,
    );
  });

  test('past dose times do not consume the available quantity', () {
    final doses = ScheduleBuilder.availableDoseTimes(
      startDate: DateTime(2026, 1, 1),
      times: const [
        TimeOfDay(hour: 6, minute: 0),
        TimeOfDay(hour: 12, minute: 0),
        TimeOfDay(hour: 18, minute: 0),
        TimeOfDay(hour: 22, minute: 0),
      ],
      days: 3,
      availableQuantity: 10,
      now: DateTime(2026, 1, 1, 13),
    );

    expect(doses, hasLength(10));
    expect(doses.first, DateTime(2026, 1, 1, 18));
    expect(doses.last, DateTime(2026, 1, 3, 22));
  });
}
