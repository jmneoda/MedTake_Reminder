import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../core/theme/app_theme.dart';
import '../core/utils/date_text.dart';
import '../core/widgets/app_snack_bar.dart';
import 'alarm_model.dart';
import 'alarm_provider.dart';
import 'dose_record.dart';

/// The full-screen page that shows when it is time to take a medicine.
/// It stays until the user taps Stop, or until 3 minutes pass
/// (then the dose is recorded as Not Taken and this page closes by itself).
class AlarmRingingScreen extends StatefulWidget {
  const AlarmRingingScreen({super.key});

  @override
  State<AlarmRingingScreen> createState() => _AlarmRingingScreenState();
}

class _AlarmRingingScreenState extends State<AlarmRingingScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulse;
  final AudioPlayer _audioPlayer = AudioPlayer();
  Timer? _soundTimer;
  Timer? _clockTimer;
  AlarmRingtone _activeRingtone = AlarmRingtone.harpPulse;
  AlarmRingtone? _pendingRingtone;
  AlarmRingtone? _playingRingtone;
  String? _playingDoseId;
  bool _ringtoneStartScheduled = false;
  bool _closing = false;
  bool _isStopping = false;
  bool _isStartingRingtone = false;
  String? _ringtoneError;

  @override
  void initState() {
    super.initState();
    _pulse = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..repeat(reverse: true);

    _ring();
    _soundTimer = Timer.periodic(const Duration(seconds: 2), (_) => _ring());
    _clockTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() {}); // updates the countdown
    });
  }

  Future<void> _startRingtone([AlarmRingtone? ringtone]) async {
    if (_isStartingRingtone) {
      if (ringtone != null) _pendingRingtone = ringtone;
      return;
    }
    setState(() {
      _isStartingRingtone = true;
      if (ringtone != null) _activeRingtone = ringtone;
    });

    try {
      await _audioPlayer.stop();
      await _audioPlayer.setReleaseMode(ReleaseMode.loop);
      await _audioPlayer.setVolume(1.0);
      await _audioPlayer.play(AssetSource(_activeRingtone.asset));
      if (mounted && _ringtoneError != null) {
        setState(() => _ringtoneError = null);
      }
    } on AudioPlayerException catch (error) {
      _showRingtoneError(error);
    } on PlatformException catch (error) {
      _showRingtoneError(error);
    } finally {
      if (mounted) {
        setState(() => _isStartingRingtone = false);
        final pendingRingtone = _pendingRingtone;
        _pendingRingtone = null;
        if (pendingRingtone != null && pendingRingtone != _activeRingtone) {
          unawaited(_startRingtone(pendingRingtone));
        }
      }
    }
  }

  void _ensureDoseRingtone(AlarmProvider alarmProvider, DoseRecord dose) {
    final ringtone = alarmProvider.ringtoneForDose(dose);
    if (_playingDoseId == dose.id && _playingRingtone == ringtone) return;
    if (_ringtoneStartScheduled) return;

    _ringtoneStartScheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _ringtoneStartScheduled = false;
      if (!mounted) return;

      final provider = context.read<AlarmProvider>();
      final currentDose = provider.ringingDose;
      if (currentDose == null) return;
      final currentRingtone = provider.ringtoneForDose(currentDose);
      _playingDoseId = currentDose.id;
      _playingRingtone = currentRingtone;
      unawaited(_startRingtone(currentRingtone));
    });
  }

  void _showRingtoneError(Object error) {
    debugPrint('ALARM RINGTONE ERROR: $error');
    if (!mounted) return;
    setState(
      () => _ringtoneError = kIsWeb
          ? 'Your browser may have blocked the sound. Tap Enable ringtone '
                'and check that this tab is not muted.'
          : 'Could not play the alarm sound. Check your volume and try again.',
    );
  }

  /// Vibration fallback for devices that support haptics.
  void _ring() {
    HapticFeedback.vibrate();
  }

  @override
  void dispose() {
    _pulse.dispose();
    _soundTimer?.cancel();
    _clockTimer?.cancel();
    unawaited(_audioPlayer.dispose());
    super.dispose();
  }

  Future<void> _stop(DoseRecord dose) async {
    if (_isStopping) return;
    setState(() => _isStopping = true);

    final messenger = ScaffoldMessenger.of(context);
    final colors = context.colors;
    final alarmProvider = context.read<AlarmProvider>();

    final result = await alarmProvider.stopDose(dose);
    if (!mounted) return;
    setState(() => _isStopping = false);

    final message = switch (result) {
      StopResult.taken => 'Dose recorded as Taken',
      StopResult.alreadyHandled => 'This dose was already handled',
      StopResult.failed => 'Could not record the dose. Please try again.',
    };
    showAppSnackBar(
      messenger: messenger,
      colors: colors,
      message: message,
      type: result != StopResult.failed
          ? AppSnackBarType.success
          : AppSnackBarType.error,
    );
  }

  String _remainingText(DoseRecord dose) {
    var remaining =
        AlarmProvider.ringWindow - DateTime.now().difference(dose.scheduledAt);
    if (remaining.isNegative) remaining = Duration.zero;
    final m = remaining.inMinutes;
    final s = (remaining.inSeconds % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  @override
  Widget build(BuildContext context) {
    final alarmProvider = context.watch<AlarmProvider>();
    final dose = alarmProvider.ringingDose;
    final c = context.colors;

    // Nothing is ringing any more (Stop was tapped, or 3 minutes passed).
    if (dose == null) {
      if (!_closing) {
        _closing = true;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) Navigator.of(context).pop();
        });
      }
      return const Scaffold(body: SizedBox.shrink());
    }
    _ensureDoseRingtone(alarmProvider, dose);

    final stopForeground =
        ThemeData.estimateBrightnessForColor(c.error) == Brightness.dark
        ? Colors.white
        : Colors.black;

    return PopScope(
      canPop: false, // only Stop (or the 3 minutes) closes this page
      child: Scaffold(
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              children: [
                const Spacer(),
                ScaleTransition(
                  scale: Tween<double>(begin: 1.0, end: 1.08).animate(
                    CurvedAnimation(parent: _pulse, curve: Curves.easeInOut),
                  ),
                  child: Container(
                    width: 120,
                    height: 120,
                    decoration: BoxDecoration(
                      color: c.primary,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.notifications_active_outlined,
                      size: 64,
                      color: c.onPrimary,
                    ),
                  ),
                ),
                const SizedBox(height: 24),
                Text(
                  'Time to take your medicine',
                  style: TextStyle(fontSize: 16, color: c.muted),
                ),
                const SizedBox(height: 4),
                Text(
                  DateText.time(TimeOfDay.fromDateTime(dose.scheduledAt)),
                  style: const TextStyle(
                    fontSize: 56,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  dose.medicineName,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Text('${dose.mg} mg', style: TextStyle(color: c.muted)),
                if (_ringtoneError != null) ...[
                  const SizedBox(height: 12),
                  Text(
                    _ringtoneError!,
                    textAlign: TextAlign.center,
                    style: TextStyle(color: c.error),
                  ),
                ],
                if (kIsWeb || _ringtoneError != null) ...[
                  TextButton.icon(
                    onPressed: _isStartingRingtone ? null : _startRingtone,
                    icon: const Icon(Icons.volume_up_outlined),
                    label: Text(
                      _isStartingRingtone
                          ? 'Starting ringtone...'
                          : _ringtoneError == null
                          ? 'Test / enable ringtone'
                          : 'Try ringtone again',
                    ),
                  ),
                ],
                const SizedBox(height: 24),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: c.card,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: c.line),
                  ),
                  child: Text.rich(
                    TextSpan(
                      style: TextStyle(fontSize: 13, color: c.muted),
                      children: [
                        const TextSpan(
                          text:
                              'If you do not tap Stop within 3 minutes, '
                              'this dose is recorded as ',
                        ),
                        TextSpan(
                          text: 'Not Taken',
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            color: c.error,
                          ),
                        ),
                        TextSpan(text: '. (${_remainingText(dose)} left)'),
                      ],
                    ),
                    textAlign: TextAlign.center,
                  ),
                ),
                const Spacer(),
                SizedBox(
                  width: double.infinity,
                  height: 56,
                  child: ElevatedButton(
                    onPressed: _isStopping ? null : () => _stop(dose),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: c.error,
                      foregroundColor: stopForeground,
                      textStyle: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    child: _isStopping
                        ? const SizedBox(
                            width: 22,
                            height: 22,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Text('Stop'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
