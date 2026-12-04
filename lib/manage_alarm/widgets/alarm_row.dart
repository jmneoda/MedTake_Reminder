import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../alarm_model.dart';

/// One saved alarm with its Edit and Delete buttons.
class AlarmRow extends StatelessWidget {
  const AlarmRow({
    super.key,
    required this.alarm,
    required this.onEdit,
    required this.onDelete,
  });

  final AlarmSchedule alarm;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final shape = RoundedRectangleBorder(borderRadius: BorderRadius.circular(10));
    const buttonText = TextStyle(fontSize: 14, fontWeight: FontWeight.w600);

    return Container(
      padding: const EdgeInsets.only(top: 10),
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: c.line)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '${alarm.medicineName} ${alarm.mg} mg',
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 2),
          Text(
            '${alarm.timesLabel} · ${alarm.summary}',
            style: TextStyle(fontSize: 12, color: c.muted),
          ),
          Padding(
            padding: const EdgeInsets.only(top: 6, bottom: 10),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                Semantics(
                  label: 'Edit alarm for ${alarm.medicineName}',
                  child: OutlinedButton(
                    onPressed: onEdit,
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(64, 44),
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      shape: shape,
                      textStyle: buttonText,
                    ),
                    child: const Text('Edit'),
                  ),
                ),
                const SizedBox(width: 8),
                Semantics(
                  label: 'Delete alarm for ${alarm.medicineName}',
                  child: TextButton(
                    onPressed: onDelete,
                    style: TextButton.styleFrom(
                      backgroundColor: c.errorBg,
                      foregroundColor: c.error,
                      minimumSize: const Size(64, 44),
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      shape: shape,
                      textStyle: buttonText,
                    ),
                    child: const Text('Delete'),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}