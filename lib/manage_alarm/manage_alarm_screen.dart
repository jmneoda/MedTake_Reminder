import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/theme/app_theme.dart';
import '../core/widgets/app_card.dart';
import '../core/widgets/app_snack_bar.dart';
import '../core/widgets/app_success_banner.dart';
import '../core/widgets/auth_card.dart';
import 'alarm_form_screen.dart';
import 'alarm_model.dart';
import 'alarm_provider.dart';
import 'widgets/alarm_row.dart';
import 'widgets/today_doses_card.dart';

/// The Alarm tab: today's doses and the saved alarms.
class ManageAlarmScreen extends StatefulWidget {
  const ManageAlarmScreen({super.key});

  @override
  State<ManageAlarmScreen> createState() => _ManageAlarmScreenState();
}

class _ManageAlarmScreenState extends State<ManageAlarmScreen> {
  String? _successMessage;

  Future<void> _openForm(BuildContext context, {AlarmSchedule? alarm}) async {
    setState(() => _successMessage = null);
    final message = await Navigator.of(context).push<String>(
      MaterialPageRoute(builder: (_) => AlarmFormScreen(alarm: alarm)),
    );
    if (!mounted || message == null) return;
    setState(() => _successMessage = message);
  }

  Future<void> _confirmDelete(BuildContext context, AlarmSchedule alarm) async {
    final provider = context.read<AlarmProvider>();
    final messenger = ScaffoldMessenger.of(context);
    final colors = context.colors;
    final errorColor = context.colors.error;

    final confirmed = await showDialog<bool>(
      context: context,
      useRootNavigator: false,
      builder: (dialogContext) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12),
        child: AlertDialog(
          title: const Text('Delete alarm?'),
          content: Text(
            'Delete the alarm for ${alarm.medicineName}? '
            'Its coming doses will be removed.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              style: TextButton.styleFrom(foregroundColor: errorColor),
              child: const Text('Delete'),
            ),
          ],
        ),
      ),
    );

    if (confirmed != true) return;

    final deleted = await provider.deleteAlarm(alarm);
    if (!context.mounted) return;
    showAppSnackBar(
      messenger: messenger,
      colors: colors,
      message: deleted
          ? 'Alarm deleted'
          : provider.errorMessage ?? 'Could not delete the alarm.',
      type: deleted ? AppSnackBarType.success : AppSnackBarType.error,
    );
  }

  @override
  Widget build(BuildContext context) {
    final alarms = context.watch<AlarmProvider>();
    final c = context.colors;

    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
        children: [
          const Text(
            'Alarm',
            style: TextStyle(fontSize: 26, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 16),
          if (_successMessage != null && alarms.errorMessage == null)
            AppSuccessBanner(message: _successMessage!),
          ElevatedButton.icon(
            onPressed: () => _openForm(context),
            icon: const Icon(Icons.add),
            label: const Text('New Alarm'),
          ),
          if (alarms.errorMessage != null)
            AuthErrorMessage(message: alarms.errorMessage!),
          const SizedBox(height: 14),
          TodayDosesCard(doses: alarms.todayDoses),
          const SizedBox(height: 14),
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Saved alarms',
                  style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
                ),
                const SizedBox(height: 6),
                if (alarms.alarms.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    child: Text(
                      'No saved alarms yet. Tap New Alarm to set one.',
                      style: TextStyle(color: c.muted),
                    ),
                  )
                else
                  for (final alarm in alarms.alarms)
                    AlarmRow(
                      alarm: alarm,
                      onEdit: () => _openForm(context, alarm: alarm),
                      onDelete: () => _confirmDelete(context, alarm),
                    ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
