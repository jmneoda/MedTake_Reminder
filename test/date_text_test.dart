import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medtake_reminder/core/utils/date_text.dart';

void main() {
  group('DateText.time', () {
    test('formats midnight, noon, and afternoon in 12-hour time', () {
      expect(DateText.time(const TimeOfDay(hour: 0, minute: 5)), '12:05 AM');
      expect(DateText.time(const TimeOfDay(hour: 12, minute: 0)), '12:00 PM');
      expect(DateText.time(const TimeOfDay(hour: 14, minute: 30)), '2:30 PM');
    });

    test('keeps stored times in 24-hour format', () {
      expect(
        DateText.storageTime(const TimeOfDay(hour: 14, minute: 30)),
        '14:30',
      );
    });
  });
}
