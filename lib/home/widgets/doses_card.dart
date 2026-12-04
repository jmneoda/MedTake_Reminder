import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../../core/widgets/app_card.dart';
import '../../core/widgets/status_chip.dart';
import '../home_models.dart';

/// "Today's doses": each dose with its status.
class DosesCard extends StatelessWidget {
  const DosesCard({super.key, required this.doses});

  final List<DoseItem> doses;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            "Today's doses",
            style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
          ),
          const SizedBox(height: 6),
          if (doses.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: Text(
                'No doses scheduled today.',
                style: TextStyle(color: context.colors.muted),
              ),
            )
          else
            for (final dose in doses) _DoseRow(dose: dose),
        ],
      ),
    );
  }
}

class _DoseRow extends StatelessWidget {
  const _DoseRow({required this.dose});

  final DoseItem dose;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return Container(
      padding: const EdgeInsets.symmetric(vertical: 9),
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: c.line)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                dose.timeLabel,
                style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
              ),
              Text(
                '${dose.medicineName} · ${dose.mg} mg',
                style: TextStyle(fontSize: 12, color: c.muted),
              ),
            ],
          ),
          StatusChip.dose(dose.status),
        ],
      ),
    );
  }
}