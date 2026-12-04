import 'package:cloud_firestore/cloud_firestore.dart';

import '../core/models/dose_status.dart';

/// One dose of one medicine at one date and time.
/// Saved in Firestore at users/{uid}/doses.
class DoseRecord {
  const DoseRecord({
    required this.id,
    required this.alarmId,
    required this.medicineId,
    required this.medicineName,
    required this.mg,
    required this.scheduledAt,
    required this.status,
    this.takenAt,
  });

  final String id;
  final String alarmId;
  final String medicineId;
  final String medicineName;
  final int mg;
  final DateTime scheduledAt;
  final DoseStatus status;
  final DateTime? takenAt;

  bool get isPending => status == DoseStatus.pending;

  factory DoseRecord.fromMap(String id, Map<String, dynamic> data) {
    return DoseRecord(
      id: id,
      alarmId: (data['alarmId'] as String?) ?? '',
      medicineId: (data['medicineId'] as String?) ?? '',
      medicineName: (data['medicineName'] as String?) ?? '',
      mg: ((data['mg'] as num?) ?? 0).toInt(),
      scheduledAt: (data['scheduledAt'] as Timestamp).toDate(),
      status: DoseStatus.values.firstWhere(
        (s) => s.name == data['status'],
        orElse: () => DoseStatus.pending,
      ),
      takenAt: (data['takenAt'] as Timestamp?)?.toDate(),
    );
  }
}