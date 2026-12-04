import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../core/theme/app_theme.dart';
import '../core/utils/date_text.dart';
import '../core/widgets/app_card.dart';
import '../core/widgets/auth_card.dart';
import '../core/widgets/auth_text_field.dart';
import '../manage_medicine/medicine_model.dart';
import '../manage_medicine/medicine_provider.dart';
import 'alarm_model.dart';
import 'alarm_provider.dart';
import 'schedule_builder.dart';
import 'widgets/schedule_preview.dart';
import 'widgets/time_chip.dart';

/// Set Alarm (when [alarm] is null) or Edit Alarm (when it is given).
class AlarmFormScreen extends StatefulWidget {
  const AlarmFormScreen({super.key, this.alarm});

  final AlarmSchedule? alarm;

  @override
  State<AlarmFormScreen> createState() => _AlarmFormScreenState();
}

class _AlarmFormScreenState extends State<AlarmFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _startController = TextEditingController();
  final _daysController = TextEditingController(text: '7');
  final _lockedMedicineController = TextEditingController();
  final AudioPlayer _previewPlayer = AudioPlayer();

  String? _medicineId;
  AlarmRingtone _ringtone = AlarmRingtone.harpPulse;
  late DateTime _startDate;
  int _timesPerDay = 3;
  late List<TimeOfDay> _times;
  int _page = 0;
  String? _error;
  String? _ringtonePreviewError;
  String? _saveSuccess;
  bool _isPreviewingRingtone = false;
  bool _isSaving = false;
  late String _initialScheduleSignature;

  bool get _isEdit => widget.alarm != null;

  /// The number of days, or null if the field is empty or not 1 to 60.
  int? get _days {
    final value = int.tryParse(_daysController.text.trim());
    if (value == null || value < 1 || value > AlarmSchedule.maxDays) {
      return null;
    }
    return value;
  }

  String get _scheduleSignature => [
    DateText.dateOnly(_startDate).toIso8601String(),
    _timesPerDay,
    _times.map(DateText.storageTime).join(','),
    _daysController.text.trim(),
  ].join('|');

  bool _isRingtoneOnlyUpdate(AlarmSchedule alarm) =>
      _ringtone != alarm.ringtone &&
      _scheduleSignature == _initialScheduleSignature;

  static List<TimeOfDay> _defaultTimes(int n) {
    const hours = {
      1: [8],
      2: [8, 20],
      3: [6, 14, 22],
      4: [6, 12, 18, 22],
    };
    return [for (final h in hours[n]!) TimeOfDay(hour: h, minute: 0)];
  }

  @override
  void initState() {
    super.initState();
    final today = DateText.dateOnly(DateTime.now());
    final alarm = widget.alarm;

    if (alarm != null) {
      _medicineId = alarm.medicineId;
      _startDate = alarm.startDate.isBefore(today) ? today : alarm.startDate;
      _timesPerDay = alarm.timesPerDay.clamp(1, AlarmSchedule.maxTimesPerDay);
      _times = alarm.times;
      _daysController.text = '${alarm.days}';
      _ringtone = alarm.ringtone;
      _lockedMedicineController.text = '${alarm.medicineName} ${alarm.mg} mg';
    } else {
      _startDate = today;
      _times = _defaultTimes(_timesPerDay);
    }
    _startController.text = DateText.fullDate(_startDate);
    _initialScheduleSignature = _scheduleSignature;
    unawaited(_setPreviewLoopMode());
  }

  @override
  void dispose() {
    _startController.dispose();
    _daysController.dispose();
    _lockedMedicineController.dispose();
    unawaited(_previewPlayer.dispose());
    super.dispose();
  }

  Future<void> _setPreviewLoopMode() async {
    try {
      await _previewPlayer.setReleaseMode(ReleaseMode.loop);
    } on AudioPlayerException catch (error) {
      _showRingtonePreviewError(error);
    } on PlatformException catch (error) {
      _showRingtonePreviewError(error);
    }
  }

  Future<void> _previewRingtone(AlarmRingtone ringtone) async {
    setState(() {
      _isPreviewingRingtone = true;
      _ringtonePreviewError = null;
    });
    try {
      await _previewPlayer.play(AssetSource(ringtone.asset));
    } on AudioPlayerException catch (error) {
      _showRingtonePreviewError(error);
    } on PlatformException catch (error) {
      _showRingtonePreviewError(error);
    }
  }

  Future<void> _stopRingtonePreview() async {
    try {
      await _previewPlayer.stop();
      if (mounted) setState(() => _isPreviewingRingtone = false);
    } on AudioPlayerException catch (error) {
      _showRingtonePreviewError(error);
    } on PlatformException catch (error) {
      _showRingtonePreviewError(error);
    }
  }

  void _showRingtonePreviewError(Object error) {
    debugPrint('ALARM RINGTONE PREVIEW ERROR: $error');
    if (!mounted) return;
    setState(() {
      _isPreviewingRingtone = false;
      _ringtonePreviewError = 'Could not play the preview. Check your device and tab volume, then try again.';
    });
  }

  Future<void> _saveRingtoneOnly(AlarmSchedule alarm) async {
    final provider = context.read<AlarmProvider>();
    setState(() {
      _isSaving = true;
      _saveSuccess = null;
    });
    await _stopRingtonePreview();
    if (!mounted) return;

    final saved = await provider.updateAlarmRingtone(
      existing: alarm,
      ringtone: _ringtone,
    );
    if (!mounted) return;

    if (!saved) {
      setState(() {
        _isSaving = false;
        _error =
            provider.errorMessage ??
            'Could not update the ringtone. Please retry.';
      });
      return;
    }

    setState(() {
      _isSaving = false;
      _saveSuccess = 'Alarm ringtone updated successfully';
    });
  }

  Medicine? _findMedicine(List<Medicine> list, String? id) {
    if (id == null) return null;
    for (final m in list) {
      if (m.id == id) return m;
    }
    return null;
  }

  int _maxAllowedDays(int availableQuantity) {
    final maximum = ScheduleBuilder.maximumDaysForStock(
      availableQuantity: availableQuantity,
      timesPerDay: _times.length,
    );
    if (maximum == 0) return 0;
    return maximum.clamp(1, AlarmSchedule.maxDays).toInt();
  }

  void _capDaysToAvailableQuantity(Medicine medicine) {
    final available = context.read<AlarmProvider>().availableQuantityFor(
      medicine,
      restoringAlarmId: widget.alarm?.id,
    );
    final maximum = _maxAllowedDays(available);
    final current = int.tryParse(_daysController.text.trim());
    if (maximum > 0 && current != null && current > maximum) {
      _daysController.text = '$maximum';
    }
  }

  Future<void> _pickStart() async {
    FocusScope.of(context).unfocus();

    final today = DateText.dateOnly(DateTime.now());
    final picked = await showDatePicker(
      context: context,
      useRootNavigator: false,
      initialDate: _startDate.isBefore(today) ? today : _startDate,
      firstDate: today,
      lastDate: DateTime(today.year + 1, today.month, today.day),
      helpText: 'Start date',
      builder: (context, child) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: child!,
      ),
    );
    if (picked == null) return;

    setState(() {
      _startDate = picked;
      _startController.text = DateText.fullDate(picked);
      _page = 0;
    });
  }

  Future<void> _pickTime(int index) async {
    FocusScope.of(context).unfocus();

    final picked = await showTimePicker(
      context: context,
      initialTime: _times[index],
      helpText: 'Time of dose ${index + 1}',
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: false),
        child: child!,
      ),
    );
    if (picked == null) return;

    setState(() {
      _times[index] = picked;
      _page = 0;
      _error = null;
    });
  }

  Future<void> _save() async {
    if (_isSaving) return;
    FocusScope.of(context).unfocus();
    setState(() => _error = null);

    final existing = widget.alarm;
    if (existing != null && _isRingtoneOnlyUpdate(existing)) {
      await _saveRingtoneOnly(existing);
      return;
    }

    if (!_formKey.currentState!.validate()) return;

    final inventory = context.read<MedicineProvider>().medicines;
    final medicine = _findMedicine(inventory, _medicineId);
    final days = _days;

    if (medicine == null) {
      setState(() => _error = 'Choose a medicine first.');
      return;
    }
    if (medicine.isExpired || medicine.isOutOfStock) {
      setState(
        () => _error =
            'This medicine cannot be scheduled. Please update your inventory.',
      );
      return;
    }
    if (days == null) return; // the days field already shows its message

    final provider = context.read<AlarmProvider>();
    final availableQuantity = provider.availableQuantityFor(
      medicine,
      restoringAlarmId: widget.alarm?.id,
    );
    if (availableQuantity == 0) {
      setState(() => _error = 'There is no available quantity for this alarm.');
      return;
    }
    final maxDays = _maxAllowedDays(availableQuantity);
    if (days > maxDays) {
      setState(
        () => _error =
            'With the available quantity, this alarm can run for at most '
            '$maxDays days.',
      );
      return;
    }

    final uniqueTimes = _times.map(DateText.storageTime).toSet();
    if (uniqueTimes.length != _times.length) {
      setState(() => _error = 'Each dose needs a different time.');
      return;
    }

    final now = DateTime.now();
    final upcoming = ScheduleBuilder.availableDoseTimes(
      startDate: _startDate,
      times: _times,
      days: days,
      availableQuantity: availableQuantity,
      now: now,
    );
    if (upcoming.isEmpty) {
      setState(
        () => _error =
            'All the dose times have already passed. Choose later times or '
            'start tomorrow.',
      );
      return;
    }

    await _stopRingtonePreview();
    setState(() {
      _isSaving = true;
      _saveSuccess = null;
    });
    final saved = await provider.saveAlarm(
      medicine: medicine,
      startDate: _startDate,
      times: _times,
      days: days,
      ringtone: _ringtone,
      existing: widget.alarm,
    );
    if (!mounted) return;
    if (!saved) {
      setState(() {
        _isSaving = false;
        _error =
            provider.errorMessage ?? 'Could not save your alarm. Please retry.';
      });
      return;
    }

    final message = _isEdit
        ? 'Alarm updated successfully'
        : 'Alarm saved successfully';
    setState(() {
      _isSaving = false;
      _saveSuccess = message;
    });
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final inventory = context.watch<MedicineProvider>().medicines;
    final alarms = context.watch<AlarmProvider>();
    final selected = _findMedicine(inventory, _medicineId);
    final availableQuantity = selected == null
        ? 0
        : alarms.availableQuantityFor(
            selected,
            restoringAlarmId: widget.alarm?.id,
          );
    final maxAllowedDays = _maxAllowedDays(availableQuantity);
    final enteredDays = _days;
    final previewDays =
        selected != null &&
            (availableQuantity == 0 ||
                enteredDays == null ||
                enteredDays > maxAllowedDays)
        ? null
        : enteredDays;

    return Scaffold(
      appBar: AppBar(title: Text(_isEdit ? 'Edit Alarm' : 'Set Alarm')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
          child: Form(
            key: _formKey,
            child: Column(
              children: [
                AppCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // ----------------------------------------- Medicine
                      if (_isEdit)
                        AuthTextField(
                          label: 'Medicine',
                          controller: _lockedMedicineController,
                          readOnly: true,
                          suffixIcon: Icon(Icons.lock_outline, color: c.muted),
                        )
                      else if (inventory.isEmpty)
                        _NoMedicineNotice()
                      else if (selected == null)
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Medicine (from inventory)',
                              style: TextStyle(fontSize: 12, color: c.muted),
                            ),
                            const SizedBox(height: 4),
                            DropdownButtonFormField<String>(
                              initialValue: _medicineId,
                              isExpanded: true,
                              menuMaxHeight: 220,
                              borderRadius: BorderRadius.circular(12),
                              dropdownColor: c.card,
                              style: TextStyle(fontSize: 16, color: c.text),
                              icon: Icon(
                                Icons.keyboard_arrow_down,
                                color: c.muted,
                              ),
                              decoration: const InputDecoration(
                                hintText: 'Choose a medicine',
                              ),
                              items: [
                                for (final m in inventory)
                                  DropdownMenuItem(
                                    value: m.id,
                                    child: Text(
                                      '${m.name} ${m.mg} mg',
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                              ],
                              onChanged: (value) {
                                final medicine = _findMedicine(
                                  inventory,
                                  value,
                                );
                                setState(() {
                                  _medicineId = value;
                                  _error = null;
                                  if (medicine != null) {
                                    _capDaysToAvailableQuantity(medicine);
                                  }
                                });
                              },
                              validator: (v) =>
                                  v == null ? 'Choose a medicine first.' : null,
                            ),
                          ],
                        ),

                      // ------------------------------- Medicine details
                      if (selected != null) ...[
                        const SizedBox(height: 10),
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: c.background,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      '${selected.name} (${selected.brand})',
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                  if (!_isEdit)
                                    TextButton(
                                      onPressed: () => setState(() {
                                        _medicineId = null;
                                        _error = null;
                                      }),
                                      child: const Text('Change'),
                                    ),
                                ],
                              ),
                              Text(
                                '${selected.type} · ${selected.mg} mg · '
                                'Qty ${selected.quantity} · Exp ${selected.expiryLabel}',
                                style: TextStyle(fontSize: 12, color: c.muted),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                availableQuantity == 0
                                    ? 'No quantity available for this alarm.'
                                    : '$availableQuantity '
                                          '${availableQuantity == 1 ? 'dose' : 'doses'} '
                                          'available · up to $maxAllowedDays '
                                          '${maxAllowedDays == 1 ? 'day' : 'days'}',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: availableQuantity == 0
                                      ? c.error
                                      : c.muted,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                      const SizedBox(height: 12),

                      // ------------------------------------ Start date
                      AuthTextField(
                        label: 'Start date',
                        controller: _startController,
                        readOnly: true,
                        onTap: _pickStart,
                        suffixIcon: IconButton(
                          tooltip: 'Open calendar',
                          icon: Icon(
                            Icons.calendar_month_outlined,
                            color: c.primary,
                          ),
                          onPressed: _pickStart,
                        ),
                      ),
                      const SizedBox(height: 12),

                      // --------------------------------- Times per day
                      Text(
                        'Times per day',
                        style: TextStyle(fontSize: 12, color: c.muted),
                      ),
                      const SizedBox(height: 4),
                      DropdownButtonFormField<int>(
                        initialValue: _timesPerDay,
                        isExpanded: true,
                        dropdownColor: c.card,
                        style: TextStyle(fontSize: 16, color: c.text),
                        icon: Icon(Icons.keyboard_arrow_down, color: c.muted),
                        items: [
                          for (
                            var n = 1;
                            n <= AlarmSchedule.maxTimesPerDay;
                            n++
                          )
                            DropdownMenuItem(value: n, child: Text('$n')),
                        ],
                        onChanged: (value) {
                          if (value == null) return;
                          final medicine = _findMedicine(
                            context.read<MedicineProvider>().medicines,
                            _medicineId,
                          );
                          setState(() {
                            _timesPerDay = value;
                            _times = _defaultTimes(value);
                            _page = 0;
                            _error = null;
                            if (medicine != null) {
                              _capDaysToAvailableQuantity(medicine);
                            }
                          });
                        },
                      ),
                      const SizedBox(height: 20),

                      // ------------------------------ Time of each dose
                      Text(
                        'Time of each dose (tap to change)',
                        style: TextStyle(fontSize: 12, color: c.muted),
                      ),
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          for (var i = 0; i < _times.length; i++)
                            TimeChip(
                              label: DateText.time(_times[i]),
                              onTap: () => _pickTime(i),
                            ),
                        ],
                      ),
                      const SizedBox(height: 12),

                      // --------------------------------- Number of days
                      AuthTextField(
                        label: 'Take the medicine for (days)',
                        hint: '7',
                        controller: _daysController,
                        keyboardType: TextInputType.number,
                        textInputAction: TextInputAction.done,
                        inputFormatters: [
                          FilteringTextInputFormatter.digitsOnly,
                        ],
                        onChanged: (_) => setState(() {
                          _page = 0;
                          _error = null;
                        }),
                        validator: (v) {
                          if (v == null || v.trim().isEmpty) {
                            return 'Please enter the number of days';
                          }
                          final n = int.tryParse(v.trim());
                          if (n == null || n < 1) return 'At least 1 day';
                          if (n > AlarmSchedule.maxDays) {
                            return 'The most is ${AlarmSchedule.maxDays} days';
                          }
                          if (selected != null && availableQuantity == 0) {
                            return 'No quantity is available for this alarm';
                          }
                          if (selected != null && n > maxAllowedDays) {
                            return 'At most $maxAllowedDays '
                                '${maxAllowedDays == 1 ? 'day' : 'days'} '
                                'with the available quantity';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: DropdownButtonFormField<AlarmRingtone>(
                              initialValue: _ringtone,
                              isExpanded: true,
                              dropdownColor: c.card,
                              style: TextStyle(fontSize: 16, color: c.text),
                              icon: Icon(
                                Icons.keyboard_arrow_down,
                                color: c.muted,
                              ),
                              decoration: const InputDecoration(
                                labelText: 'Alarm ringtone',
                                prefixIcon: Icon(Icons.music_note_outlined),
                              ),
                              items: [
                                for (final ringtone in AlarmRingtone.values)
                                  DropdownMenuItem(
                                    value: ringtone,
                                    child: Text(ringtone.label),
                                  ),
                              ],
                              onChanged: (value) {
                                if (value == null) return;
                                setState(() => _ringtone = value);
                                unawaited(_previewRingtone(value));
                              },
                            ),
                          ),
                          IconButton(
                            tooltip: _isPreviewingRingtone
                                ? 'Stop ringtone preview'
                                : 'Preview selected ringtone',
                            onPressed: _isPreviewingRingtone
                                ? _stopRingtonePreview
                                : () => unawaited(_previewRingtone(_ringtone)),
                            icon: Icon(
                              _isPreviewingRingtone
                                  ? Icons.stop_circle_outlined
                                  : Icons.volume_up_outlined,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        _isPreviewingRingtone
                            ? 'Preview is repeating. Stop it, choose another '
                                  'ringtone, or save this alarm.'
                            : 'Selecting a ringtone starts its repeating '
                                  'preview. Use the speaker button to play it.',
                        style: TextStyle(fontSize: 12, color: c.muted),
                      ),
                      if (_ringtonePreviewError != null) ...[
                        const SizedBox(height: 6),
                        Align(
                          alignment: Alignment.centerLeft,
                          child: Text(
                            _ringtonePreviewError!,
                            style: TextStyle(color: c.error, fontSize: 12),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 14),

                // ------------------------------------ Automatic schedule
                SchedulePreview(
                  startDate: _startDate,
                  times: _times,
                  days: previewDays,
                  maxDoses: selected == null ? null : availableQuantity,
                  page: _page,
                  onPageChanged: (p) => setState(() => _page = p),
                ),

                if (_error != null) AuthErrorMessage(message: _error!),
                const SizedBox(height: 16),

                ElevatedButton(
                  onPressed: _isSaving
                      ? null
                      : _saveSuccess == null
                      ? _save
                      : () => Navigator.of(context).pop(_saveSuccess),
                  child: Text(
                    _saveSuccess == null
                        ? (_isEdit ? 'Update' : 'Save Set')
                        : 'Done',
                  ),
                ),
                if (_isEdit) ...[
                  const SizedBox(height: 10),
                  OutlinedButton(
                    onPressed: _isSaving
                        ? null
                        : () => Navigator.of(context).pop(),
                    child: const Text('Cancel'),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'Changing the schedule replaces coming doses. Changing '
                    'only the ringtone keeps them unchanged.',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 12, color: c.muted),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Shown instead of the drop-down when the inventory is empty.
class _NoMedicineNotice extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: c.errorBg,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(
        'There are no medicines yet. Add a medicine in the Inventory tab first, '
        'then come back to set an alarm.',
        style: TextStyle(
          color: c.error,
          fontWeight: FontWeight.w600,
          fontSize: 13,
        ),
      ),
    );
  }
}
