import 'package:flutter/material.dart';

import '../core/models/dose_status.dart';
import '../core/utils/date_text.dart';

/// One dose of one medicine for today.
class DoseItem {
  const DoseItem({
    required this.time,
    required this.medicineName,
    required this.mg,
    required this.status,
  });

  final TimeOfDay time;
  final String medicineName;
  final int mg;
  final DoseStatus status;

  String get timeLabel => DateText.time(time);
}

/// A medicine that is close to its expiration date.
class ExpiringMedicine {
  const ExpiringMedicine({
    required this.name,
    required this.mg,
    required this.daysLeft,
  });

  final String name;
  final int mg;
  final int daysLeft;

    String get daysLabel {
    if (daysLeft < 0) return 'Expired';
    if (daysLeft == 0) return 'Expires today';
    if (daysLeft == 1) return '1 day left';
    return '$daysLeft days left';
  }
}