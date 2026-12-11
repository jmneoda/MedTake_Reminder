import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../core/models/dose_status.dart';
import '../core/utils/date_text.dart';
import '../core/utils/safe_notifier.dart';
import '../core/utils/save_helper.dart';
import '../manage_medicine/medicine_model.dart';
import 'alarm_model.dart';
import 'alarm_notification_service.dart';
import 'dose_record.dart';
import 'schedule_builder.dart';

/// What happened when the user tapped Stop.
enum StopResult { taken, alreadyHandled, failed }

/// Alarms and doses. Data lives in Firestore at users/{uid}/alarms and
/// users/{uid}/doses. Saves wait for Firestore to confirm before succeeding,
/// but give up after 10 seconds with a clear message.
///
/// It also rings: every second it looks for a dose whose time has come.
/// Future doses are also scheduled with the operating system so they notify
/// while the app is not running.
/// - Within 3 minutes of the dose time: the dose is "ringing".
/// - After 3 minutes with no Stop: the dose becomes Not Taken.
class AlarmProvider extends ChangeNotifier
    with SafeNotifier, WidgetsBindingObserver {
  static const _notificationSyncErrorMessage =
      'Could not update background alarm reminders. Check notification, '
      'exact-alarm, and full-screen intent permissions in device settings.';

  AlarmProvider() {
    WidgetsBinding.instance.addObserver(this);
    _authSub = _auth.userChanges().listen(_onUserChanged);
    _timer = Timer.periodic(const Duration(seconds: 1), (_) => _tick());
  }

  /// How long the alarm rings before the dose counts as Not Taken.
  static const ringWindow = Duration(minutes: 3);

  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  final AlarmNotificationService _notificationService =
      AlarmNotificationService();
  late final StreamSubscription<User?> _authSub;
  late final Timer _timer;
  Future<void> _notificationSync = Future<void>.value();
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _alarmSub;
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _doseSub;

  String? _uid;
  List<AlarmSchedule> _alarms = const [];
  List<DoseRecord> _doses = const [];
  DoseRecord? _ringing;
  final Set<String> _handled = {}; // doses already stopped or missed
  bool _isLoading = true;
  String? _errorMessage;

  List<AlarmSchedule> get alarms => List.unmodifiable(_alarms);
  List<DoseRecord> get doses => List.unmodifiable(_doses);
  DoseRecord? get ringingDose => _ringing;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  AlarmRingtone ringtoneForDose(DoseRecord dose) {
    for (final alarm in _alarms) {
      if (alarm.id == dose.alarmId) return alarm.ringtone;
    }
    return AlarmRingtone.harpPulse;
  }

  /// Every dose of today (taken, missed, and coming), earliest first.
  List<DoseRecord> get todayDoses {
    final now = DateTime.now();
    return _doses.where((d) => DateText.sameDay(d.scheduledAt, now)).toList();
  }

  /// The first dose that is still pending, or null.
  DoseRecord? get nextDose {
    for (final dose in _doses) {
      if (dose.isPending) return dose;
    }
    return null;
  }

  /// Returns unreserved stock, restoring an alarm's pending doses while editing.
  int availableQuantityFor(Medicine medicine, {String? restoringAlarmId}) {
    final restoring = _doses
        .where(
          (dose) =>
              dose.medicineId == medicine.id &&
              dose.isPending &&
              restoringAlarmId != null &&
              dose.alarmId == restoringAlarmId,
        )
        .length;
    return medicine.quantity + restoring;
  }

  /// Updates only the alarm ringtone, leaving the schedule and doses intact.
  Future<bool> updateAlarmRingtone({
    required AlarmSchedule existing,
    required AlarmRingtone ringtone,
  }) async {
    final alarms = _alarmsRef;
    final uid = _uid;
    if (uid == null || alarms == null) {
      _errorMessage = 'Your session has ended. Please sign in again.';
      notifyListeners();
      return false;
    }

    _errorMessage = null;
    notifyListeners();
    try {
      await alarms
          .doc(existing.id)
          .update({'ringtone': ringtone.name})
          .timeout(firestoreSaveTimeout);
    } catch (error) {
      _onWriteError(error);
      return false;
    }

    if (_uid == uid) {
      final updatedAlarm = existing.copyWith(ringtone: ringtone);
      _alarms = [
        for (final alarm in _alarms)
          if (alarm.id == existing.id) updatedAlarm else alarm,
      ];
      notifyListeners();
      _queueNotificationSync(_doses);
      _tick();
    }
    return true;
  }

  CollectionReference<Map<String, dynamic>>? get _alarmsRef => _uid == null
      ? null
      : _db.collection('users').doc(_uid).collection('alarms');

  CollectionReference<Map<String, dynamic>>? get _dosesRef => _uid == null
      ? null
      : _db.collection('users').doc(_uid).collection('doses');

  // ---------------------------------------------------------------- Loading
  void _onUserChanged(User? user) {
    if (user?.uid == _uid) return; // same user, nothing to reload

    _alarmSub?.cancel();
    _doseSub?.cancel();
    _uid = user?.uid;
    _alarms = const [];
    _doses = const [];
    _ringing = null;
    _handled.clear();
    _errorMessage = null;
    _queueNotificationSync(_doses);

    if (user == null) {
      _isLoading = false;
      notifyListeners();
      return;
    }

    _isLoading = true;
    notifyListeners();

    _alarmSub = _alarmsRef!.snapshots().listen(
      _onAlarms,
      onError: (Object error) {
        debugPrint('ALARM LOAD ERROR: $error');
        _errorMessage = 'Could not load your alarms.';
        notifyListeners();
      },
    );
    _doseSub = _dosesRef!.snapshots().listen(
      _onDoses,
      onError: (Object error) {
        debugPrint('DOSE LOAD ERROR: $error');
        _isLoading = false;
        _errorMessage = 'Could not load your doses.';
        notifyListeners();
      },
    );
  }

  void _onAlarms(QuerySnapshot<Map<String, dynamic>> snapshot) {
    final list = <AlarmSchedule>[];
    for (final doc in snapshot.docs) {
      try {
        list.add(AlarmSchedule.fromMap(doc.id, doc.data()));
      } catch (e) {
        debugPrint('ALARM SKIPPED (${doc.id}): $e');
      }
    }
    list.sort((a, b) {
      final byName = a.medicineName.toLowerCase().compareTo(
        b.medicineName.toLowerCase(),
      );
      return byName != 0 ? byName : a.startDate.compareTo(b.startDate);
    });

    _alarms = list;
    notifyListeners();
    _queueNotificationSync(_doses);
  }

  void _onDoses(QuerySnapshot<Map<String, dynamic>> snapshot) {
    final list = <DoseRecord>[];
    for (final doc in snapshot.docs) {
      try {
        list.add(DoseRecord.fromMap(doc.id, doc.data()));
      } catch (e) {
        debugPrint('DOSE SKIPPED (${doc.id}): $e');
      }
    }
    list.sort((a, b) => a.scheduledAt.compareTo(b.scheduledAt));

    _doses = list;
    _isLoading = false;
    notifyListeners();
    _queueNotificationSync(_doses);
    _tick(); // check right away, do not wait for the next second
  }

  Future<void> _queueNotificationSync(Iterable<DoseRecord> doses) {
    if (!_notificationService.supportsPlatform) {
      return Future<void>.value();
    }

    final snapshot = doses.toList();
    final ringtonesByAlarmId = {
      for (final alarm in _alarms) alarm.id: alarm.ringtone,
    };
    final sync = _notificationSync.then((_) async {
      try {
        await _notificationService.synchronize(
          snapshot,
          ringtonesByAlarmId: ringtonesByAlarmId,
        );
        if (_errorMessage == _notificationSyncErrorMessage) {
          _errorMessage = null;
          notifyListeners();
        }
      } catch (error) {
        debugPrint('ALARM NOTIFICATION SYNC ERROR: $error');
        _errorMessage = _notificationSyncErrorMessage;
        notifyListeners();
      }
    });
    _notificationSync = sync;
    return sync;
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed || _uid == null || _isLoading) {
      return;
    }

    _queueNotificationSync(_doses);
    _tick();
  }

  // ---------------------------------------------------------- Ringing engine
  void _tick() {
    final now = DateTime.now();
    DoseRecord? ring;

    for (final dose in _doses) {
      if (!dose.isPending || _handled.contains(dose.id)) continue;

      final elapsed = now.difference(dose.scheduledAt);
      if (elapsed.isNegative) continue; // not time yet

      if (elapsed >= ringWindow) {
        _markNotTaken(dose); // nobody tapped Stop in 3 minutes
      } else {
        ring ??= dose; // ring the earliest one
      }
    }

    if (ring?.id != _ringing?.id) {
      _ringing = ring;
      notifyListeners();
    }
  }

  void _markNotTaken(DoseRecord dose) {
    final uid = _uid;
    if (uid == null) return;

    _handled.add(dose.id);
    _queueNotificationSync(_doses.where((item) => item.id != dose.id));
    unawaited(_recordNotTaken(uid, dose));
  }

  Future<void> _recordNotTaken(String uid, DoseRecord dose) async {
    final doseRef = _db
        .collection('users')
        .doc(uid)
        .collection('doses')
        .doc(dose.id);

    try {
      await _db.runTransaction((transaction) async {
        final doseSnapshot = await transaction.get(doseRef);
        if (!doseSnapshot.exists ||
            doseSnapshot.data()?['status'] != DoseStatus.pending.name) {
          return;
        }

        transaction.update(doseRef, {'status': DoseStatus.notTaken.name});
      }, timeout: firestoreSaveTimeout);
    } catch (error) {
      _handled.remove(dose.id);
      _onWriteError(error);
    }
  }

  // ------------------------------------------------------------------- Stop
  /// The user tapped Stop. Records the dose as Taken.
  Future<StopResult> stopDose(DoseRecord dose) async {
    final uid = _uid;
    final dosesRef = _dosesRef;
    if (uid == null || dosesRef == null) {
      _errorMessage = 'Your session has ended. Please sign in again.';
      notifyListeners();
      return StopResult.failed;
    }

    _handled.add(dose.id);
    _errorMessage = null;
    notifyListeners();

    try {
      final doseRef = dosesRef.doc(dose.id);
      final medicineRef = _db
          .collection('users')
          .doc(uid)
          .collection('medicines')
          .doc(dose.medicineId);
      final wasPending = await _db.runTransaction((transaction) async {
        final doseSnapshot = await transaction.get(doseRef);
        if (!doseSnapshot.exists ||
            doseSnapshot.data()?['status'] != DoseStatus.pending.name) {
          return false;
        }

        final medicineSnapshot = await transaction.get(medicineRef);
        final quantity =
            (medicineSnapshot.data()?['quantity'] as num?)?.toInt() ?? 0;
        if (!medicineSnapshot.exists || quantity <= 0) {
          throw StateError('The medicine has no remaining physical stock.');
        }

        transaction.update(doseRef, {
          'status': DoseStatus.taken.name,
          'takenAt': Timestamp.now(),
        });
        transaction.update(medicineRef, {'quantity': quantity - 1});
        return true;
      }, timeout: firestoreSaveTimeout);
      _queueNotificationSync(_doses.where((item) => item.id != dose.id));
      _tick(); // stop ringing at once (and ring the next dose, if any)
      return wasPending ? StopResult.taken : StopResult.alreadyHandled;
    } catch (error) {
      _handled.remove(dose.id);
      _onWriteError(error);
      _tick();
      return StopResult.failed;
    }
  }

  // ------------------------------------------------------------ Save alarm
  /// Creates a new alarm (or replaces [existing]) and all its doses.
  /// Doses whose time has already passed are skipped.
  Future<bool> saveAlarm({
    required Medicine medicine,
    required DateTime startDate,
    required List<TimeOfDay> times,
    required int days,
    required AlarmRingtone ringtone,
    AlarmSchedule? existing,
  }) async {
    final alarms = _alarmsRef;
    final dosesRef = _dosesRef;
    final uid = _uid;
    if (uid == null || alarms == null || dosesRef == null) {
      _errorMessage = 'Your session has ended. Please sign in again.';
      notifyListeners();
      return false;
    }
    _errorMessage = null;
    notifyListeners();

    final sorted = [...times]
      ..sort(
        (a, b) => (a.hour * 60 + a.minute).compareTo(b.hour * 60 + b.minute),
      );
    if (sorted.isEmpty) {
      _errorMessage = 'Choose at least one dose time.';
      notifyListeners();
      return false;
    }
    final oldPendingDoses = existing == null
        ? <DoseRecord>[]
        : _doses
              .where((dose) => dose.alarmId == existing.id && dose.isPending)
              .toList();
    final availableQuantity = availableQuantityFor(
      medicine,
      restoringAlarmId: existing?.id,
    );
    if (availableQuantity == 0) {
      _errorMessage = 'There is no available quantity for this alarm.';
      notifyListeners();
      return false;
    }

    final maxDays = ScheduleBuilder.maximumDaysForStock(
      availableQuantity: availableQuantity,
      timesPerDay: sorted.length,
    ).clamp(1, AlarmSchedule.maxDays);
    if (days > maxDays) {
      _errorMessage =
          'With the available quantity, this alarm can run for at most '
          '$maxDays days.';
      notifyListeners();
      return false;
    }

    final alarmRef = existing == null ? alarms.doc() : alarms.doc(existing.id);
    final schedule = AlarmSchedule(
      id: alarmRef.id,
      medicineId: medicine.id,
      medicineName: medicine.name,
      mg: medicine.mg,
      startDate: DateText.dateOnly(startDate),
      timesPerDay: sorted.length,
      doseTimes: sorted.map(DateText.storageTime).toList(),
      days: days,
      ringtone: ringtone,
    );

    final batch = _db.batch();

    batch.set(alarmRef, {
      ...schedule.toMap(),
      if (existing == null) 'createdAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));

    // Editing: remove the old pending doses first.
    for (final dose in oldPendingDoses) {
      batch.delete(dosesRef.doc(dose.id));
    }

    final dateTimes = ScheduleBuilder.availableDoseTimes(
      startDate: startDate,
      times: sorted,
      days: days,
      availableQuantity: availableQuantity,
    );
    final newDoses = <DoseRecord>[];
    for (final dateTime in dateTimes) {
      final doseRef = dosesRef.doc();
      batch.set(doseRef, {
        'alarmId': alarmRef.id,
        'medicineId': medicine.id,
        'medicineName': medicine.name,
        'mg': medicine.mg,
        'scheduledAt': Timestamp.fromDate(dateTime),
        'status': DoseStatus.pending.name,
        'createdAt': FieldValue.serverTimestamp(),
      });
      newDoses.add(
        DoseRecord(
          id: doseRef.id,
          alarmId: alarmRef.id,
          medicineId: medicine.id,
          medicineName: medicine.name,
          mg: medicine.mg,
          scheduledAt: dateTime,
          status: DoseStatus.pending,
        ),
      );
    }

    var notificationsPrepared = false;
    if (newDoses.isNotEmpty && _notificationService.supportsPlatform) {
      try {
        if (!await _notificationService.requestAlarmPermissions()) {
          _errorMessage = _notificationService.permissionDeniedMessage;
          notifyListeners();
          return false;
        }
        await _notificationService.scheduleDoses(
          newDoses,
          ringtonesByAlarmId: {
            for (final alarm in _alarms)
              if (alarm.id != schedule.id) alarm.id: alarm.ringtone,
            schedule.id: schedule.ringtone,
          },
        );
        notificationsPrepared = true;
      } catch (error) {
        debugPrint('ALARM NOTIFICATION SCHEDULE ERROR: $error');
        try {
          await _notificationService.cancelDoses(newDoses);
        } catch (cleanupError) {
          debugPrint('ALARM NOTIFICATION CLEANUP ERROR: $cleanupError');
        }
        _errorMessage =
            'Could not schedule this alarm on your phone. Check notification '
            'and exact-alarm permissions, then try again.';
        notifyListeners();
        return false;
      }
    }

    try {
      await batch.commit().timeout(firestoreSaveTimeout);
    } catch (error) {
      if (notificationsPrepared) {
        try {
          await _notificationService.cancelDoses(newDoses);
        } catch (cleanupError) {
          debugPrint('ALARM NOTIFICATION CLEANUP ERROR: $cleanupError');
        }
      }
      _onWriteError(error);
      return false;
    }

    if (_uid == uid) {
      final newDoseIds = newDoses.map((dose) => dose.id).toSet();
      _alarms = [..._alarms.where((alarm) => alarm.id != schedule.id), schedule]
        ..sort((a, b) {
          final byName = a.medicineName.toLowerCase().compareTo(
            b.medicineName.toLowerCase(),
          );
          return byName != 0 ? byName : a.startDate.compareTo(b.startDate);
        });
      _doses = [
        ..._doses.where(
          (dose) =>
              !newDoseIds.contains(dose.id) &&
              (existing == null ||
                  dose.alarmId != existing.id ||
                  !dose.isPending),
        ),
        ...newDoses,
      ]..sort((a, b) => a.scheduledAt.compareTo(b.scheduledAt));
      notifyListeners();
      _queueNotificationSync(_doses);
      _tick();
    }
    return true;
  }

  // ----------------------------------------------------------- Delete alarm
  /// Deletes the alarm and its pending doses. Doses that were already
  /// taken or missed stay, because the history needs them.
  Future<bool> deleteAlarm(AlarmSchedule alarm) async {
    final alarms = _alarmsRef;
    final dosesRef = _dosesRef;
    if (alarms == null || dosesRef == null) {
      _errorMessage = 'Your session has ended. Please sign in again.';
      notifyListeners();
      return false;
    }
    _errorMessage = null;
    notifyListeners();

    final batch = _db.batch();
    batch.delete(alarms.doc(alarm.id));
    final pendingDoses = _doses
        .where((dose) => dose.alarmId == alarm.id && dose.isPending)
        .toList();
    for (final dose in pendingDoses) {
      batch.delete(dosesRef.doc(dose.id));
    }
    try {
      await batch.commit().timeout(firestoreSaveTimeout);
      _queueNotificationSync(
        _doses.where((dose) => dose.alarmId != alarm.id || !dose.isPending),
      );
      return true;
    } catch (error) {
      _onWriteError(error);
      return false;
    }
  }

  void _onWriteError(Object error) {
    debugPrint('ALARM SAVE ERROR: $error');
    _errorMessage = describeSaveError(error);
    notifyListeners();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _timer.cancel();
    _authSub.cancel();
    _alarmSub?.cancel();
    _doseSub?.cancel();
    super.dispose();
  }
}
