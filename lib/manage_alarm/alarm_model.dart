import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../core/utils/date_text.dart';

enum AlarmRingtone {
  harpPulse(
    'Warm Harp Pulse',
    'audio/ringtone_harp_pulse.wav',
    'ringtone_harp_pulse',
  ),
  airySynthGroove(
    'Airy Synth Groove',
    'audio/ringtone_airy_synth.wav',
    'ringtone_airy_synth',
  ),
  acousticRise(
    'Acoustic Rise',
    'audio/ringtone_acoustic_rise.wav',
    'ringtone_acoustic_rise',
  ),
  drivingChimes(
    'Driving Chimes',
    'audio/ringtone_driving_chimes.wav',
    'ringtone_driving_chimes',
  ),
  flowingPiano(
    'Flowing Piano',
    'audio/ringtone_flowing_piano.wav',
    'ringtone_flowing_piano',
  ),
  upliftingPulse(
    'Uplifting Pulse',
    'audio/ringtone_uplifting_pulse.wav',
    'ringtone_uplifting_pulse',
  ),
  lofiMorning(
    'Lo-Fi Morning',
    'audio/ringtone_lofi_morning.wav',
    'ringtone_lofi_morning',
  ),
  breakbeatRise(
    'Breakbeat Rise',
    'audio/ringtone_breakbeat_rise.wav',
    'ringtone_breakbeat_rise',
  );

  const AlarmRingtone(this.label, this.asset, this.androidSoundResource);

  final String label;
  final String asset;
  final String androidSoundResource;

  static AlarmRingtone fromName(Object? name) => switch (name) {
    'gentleChime' => AlarmRingtone.harpPulse,
    'softDoubleBell' => AlarmRingtone.airySynthGroove,
    'calmPulse' => AlarmRingtone.acousticRise,
    'basicBell' => AlarmRingtone.drivingChimes,
    'brightDigitalRing' => AlarmRingtone.flowingPiano,
    'softClassicRing' => AlarmRingtone.upliftingPulse,
    _ => AlarmRingtone.values.firstWhere(
      (ringtone) => ringtone.name == name,
      orElse: () => AlarmRingtone.harpPulse,
    ),
  };
}

/// A saved alarm: one medicine, a start date, daily dose times, duration,
/// and ringtone. Saved in Firestore at users/{uid}/alarms.
class AlarmSchedule {
  const AlarmSchedule({
    required this.id,
    required this.medicineId,
    required this.medicineName,
    required this.mg,
    required this.startDate,
    required this.timesPerDay,
    required this.doseTimes,
    required this.days,
    required this.ringtone,
  });

  static const maxTimesPerDay = 4;
  static const maxDays = 60;

  final String id;
  final String medicineId;
  final String medicineName;
  final int mg;
  final DateTime startDate;
  final int timesPerDay;
  final List<String> doseTimes; // "06:00", "14:00", ...
  final int days;
  final AlarmRingtone ringtone;

  AlarmSchedule copyWith({AlarmRingtone? ringtone}) => AlarmSchedule(
    id: id,
    medicineId: medicineId,
    medicineName: medicineName,
    mg: mg,
    startDate: startDate,
    timesPerDay: timesPerDay,
    doseTimes: doseTimes,
    days: days,
    ringtone: ringtone ?? this.ringtone,
  );

  factory AlarmSchedule.fromMap(String id, Map<String, dynamic> data) {
    return AlarmSchedule(
      id: id,
      medicineId: (data['medicineId'] as String?) ?? '',
      medicineName: (data['medicineName'] as String?) ?? '',
      mg: ((data['mg'] as num?) ?? 0).toInt(),
      startDate: (data['startDate'] as Timestamp).toDate(),
      timesPerDay: ((data['timesPerDay'] as num?) ?? 1).toInt(),
      doseTimes: [
        for (final t in (data['doseTimes'] as List? ?? const [])) t.toString(),
      ],
      days: ((data['days'] as num?) ?? 1).toInt(),
      ringtone: AlarmRingtone.fromName(data['ringtone']),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'medicineId': medicineId,
      'medicineName': medicineName,
      'mg': mg,
      'startDate': Timestamp.fromDate(DateText.dateOnly(startDate)),
      'timesPerDay': timesPerDay,
      'doseTimes': doseTimes,
      'days': days,
      'ringtone': ringtone.name,
    };
  }

  List<TimeOfDay> get times => doseTimes.map(DateText.parseTime).toList();

  /// 6:00 AM · 2:00 PM · 10:00 PM
  String get timesLabel => doseTimes
      .map((time) => DateText.time(DateText.parseTime(time)))
      .join(' · ');

  /// 7 days from Nov 5
  String get summary =>
      '$days ${days == 1 ? 'day' : 'days'} from ${DateText.monthDay(startDate)}';
}
