import 'dart:async';

import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

class AppSuccessBanner extends StatefulWidget {
  const AppSuccessBanner({super.key, required this.message});

  final String message;

  @override
  State<AppSuccessBanner> createState() => _AppSuccessBannerState();
}

class _AppSuccessBannerState extends State<AppSuccessBanner> {
  Timer? _dismissTimer;
  bool _isVisible = true;

  @override
  void initState() {
    super.initState();
    _startDismissTimer();
  }

  @override
  void didUpdateWidget(covariant AppSuccessBanner oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.message != oldWidget.message) {
      _isVisible = true;
      _startDismissTimer();
    }
  }

  void _startDismissTimer() {
    _dismissTimer?.cancel();
    _dismissTimer = Timer(const Duration(seconds: 3), () {
      if (mounted) setState(() => _isVisible = false);
    });
  }

  @override
  void dispose() {
    _dismissTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!_isVisible) return const SizedBox.shrink();

    final c = context.colors;

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: c.okBg,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: c.ok),
      ),
      child: Row(
        children: [
          Icon(Icons.check_circle_outline, color: c.ok, size: 20),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              widget.message,
              style: TextStyle(color: c.ok, fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }
}
