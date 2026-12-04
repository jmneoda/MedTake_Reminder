import 'package:flutter/material.dart';

import '../models/dose_status.dart';
import '../theme/app_theme.dart';

enum _ChipStyle { dose, warning, info, alert }

/// Small rounded tag, for example "Taken", "15 days left", or "Added".
class StatusChip extends StatelessWidget {
  /// Chip for a dose status (Taken, Pending, Not Taken).
  const StatusChip.dose(DoseStatus this.status, {super.key})
      : label = null,
        _style = _ChipStyle.dose;

  /// Chip for something that needs attention soon (yellow text).
  const StatusChip.warning(String this.label, {super.key})
      : status = null,
        _style = _ChipStyle.warning;

  /// Chip for a neutral note, in the theme color (for example "Added").
  const StatusChip.info(String this.label, {super.key})
      : status = null,
        _style = _ChipStyle.info;

  /// Chip for a problem (red text, for example "Expired").
  const StatusChip.alert(String this.label, {super.key})
      : status = null,
        _style = _ChipStyle.alert;

  final DoseStatus? status;
  final String? label;
  final _ChipStyle _style;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    late final String text;
    late final Color color;
    late final Color background;

    switch (_style) {
      case _ChipStyle.dose:
        switch (status!) {
          case DoseStatus.taken:
            text = 'Taken';
            color = c.ok;
            background = c.okBg;
          case DoseStatus.notTaken:
            text = 'Not Taken';
            color = c.error;
            background = c.errorBg;
          case DoseStatus.pending:
            text = 'Pending';
            color = c.muted;
            background = c.line;
        }
      case _ChipStyle.warning:
        text = label!;
        color = c.warn;
        background = c.line;
      case _ChipStyle.info:
        text = label!;
        color = c.primary;
        background = c.tint;
      case _ChipStyle.alert:
        text = label!;
        color = c.error;
        background = c.errorBg;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: color,
        ),
      ),
    );
  }
}