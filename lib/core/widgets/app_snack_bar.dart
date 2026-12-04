import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

enum AppSnackBarType { info, success, error }

void showAppSnackBar({
  required ScaffoldMessengerState messenger,
  required AppPalette colors,
  required String message,
  AppSnackBarType type = AppSnackBarType.info,
}) {
  final (icon, iconColor) = switch (type) {
    AppSnackBarType.info => (Icons.info_outline, colors.primary),
    AppSnackBarType.success => (Icons.check_circle_outline, colors.ok),
    AppSnackBarType.error => (Icons.error_outline, colors.error),
  };

  messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        margin: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        backgroundColor: colors.card,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(color: colors.line),
        ),
        content: Row(
          children: [
            Icon(icon, color: iconColor),
            const SizedBox(width: 12),
            Expanded(
              child: Text(message, style: TextStyle(color: colors.text)),
            ),
          ],
        ),
      ),
    );
}
