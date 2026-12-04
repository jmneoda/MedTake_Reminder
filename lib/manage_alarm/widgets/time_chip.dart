import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';

/// A time like "06:00" in a rounded chip.
/// With [onTap] it is a button (to change the time).
/// With [skipped] it is greyed out and crossed out.
class TimeChip extends StatelessWidget {
  const TimeChip({
    super.key,
    required this.label,
    this.onTap,
    this.skipped = false,
    this.small = false,
  });

  final String label;
  final VoidCallback? onTap;
  final bool skipped;
  final bool small;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final radius = BorderRadius.circular(small ? 8 : 10);

    final text = Text(
      label,
      style: TextStyle(
        fontSize: small ? 12 : 15,
        fontWeight: FontWeight.w600,
        color: skipped ? c.muted : c.primary,
        decoration: skipped ? TextDecoration.lineThrough : null,
      ),
    );

    if (onTap == null) {
      return Container(
        padding: EdgeInsets.symmetric(
          horizontal: small ? 8 : 14,
          vertical: small ? 4 : 10,
        ),
        decoration: BoxDecoration(
          color: skipped ? c.line : c.tint,
          borderRadius: radius,
        ),
        child: text,
      );
    }

    return Semantics(
      button: true,
      label: 'Change time $label',
      child: Material(
        color: c.tint,
        borderRadius: radius,
        child: InkWell(
          borderRadius: radius,
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 44, minWidth: 64),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14),
              child: Center(child: text),
            ),
          ),
        ),
      ),
    );
  }
}