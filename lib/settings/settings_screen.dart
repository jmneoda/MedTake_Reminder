import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/models/dose_status.dart';
import '../core/theme/app_theme.dart';
import '../core/widgets/app_card.dart';
import '../core/widgets/status_chip.dart';
import 'settings_provider.dart';

/// Light or dark mode, three color themes, and a preview.
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsProvider>();
    final c = context.colors;

    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
          children: [
            // ------------------------------------------------- Appearance
            AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Appearance',
                    style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      _ModeTile(
                        icon: Icons.light_mode_outlined,
                        label: 'Light',
                        selected: !settings.isDark,
                        onTap: () => settings.setDarkMode(false),
                      ),
                      const SizedBox(width: 10),
                      _ModeTile(
                        icon: Icons.dark_mode_outlined,
                        label: 'Dark',
                        selected: settings.isDark,
                        onTap: () => settings.setDarkMode(true),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),

            // ------------------------------------------------ Color theme
            AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Color theme',
                    style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      for (final accent in AppAccent.values)
                        _Swatch(
                          accent: accent,
                          selected: settings.accent == accent,
                          onTap: () => settings.setAccent(accent),
                        ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),

            // ---------------------------------------------------- Preview
            AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Preview',
                    style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      SizedBox(
                        width: 120,
                        child: ElevatedButton(
                          onPressed: () {},
                          child: const Text('Save'),
                        ),
                      ),
                      const SizedBox(width: 12),
                      const StatusChip.dose(DoseStatus.taken),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            Text(
              'Your choice is applied right away and remembered the next time '
              'you open the app.',
              style: TextStyle(fontSize: 13, color: c.muted),
            ),
          ],
        ),
      ),
    );
  }
}

class _ModeTile extends StatelessWidget {
  const _ModeTile({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return Expanded(
      child: Semantics(
        button: true,
        selected: selected,
        label: '$label mode',
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: onTap,
          child: Container(
            height: 84,
            decoration: BoxDecoration(
              color: selected ? c.tint : Colors.transparent,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: selected ? c.primary : c.line,
                width: selected ? 2 : 1,
              ),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(icon, color: c.primary, size: 26),
                const SizedBox(height: 6),
                Text(
                  selected ? '$label ✓' : label,
                  style: const TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 14,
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

class _Swatch extends StatelessWidget {
  const _Swatch({
    required this.accent,
    required this.selected,
    required this.onTap,
  });

  final AppAccent accent;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final brightness = Theme.of(context).brightness;

    return Expanded(
      child: Column(
        children: [
          Semantics(
            button: true,
            selected: selected,
            label: accent.label,
            child: InkWell(
              customBorder: const CircleBorder(),
              onTap: onTap,
              child: Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: accent.primary(brightness),
                  border: Border.all(
                    color: selected ? c.text : Colors.transparent,
                    width: 3,
                  ),
                ),
                child: selected ? Icon(Icons.check, color: c.onPrimary) : null,
              ),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            accent.label,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 12,
              fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}