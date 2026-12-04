import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils/date_text.dart';
import '../../core/widgets/app_card.dart';
import '../../core/widgets/status_chip.dart';
import '../dose_record.dart';

/// "Today's doses": every dose of today with its status.
class TodayDosesCard extends StatelessWidget {
  const TodayDosesCard({super.key, required this.doses});

  final List<DoseRecord> doses;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            "Today's doses",
            style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
          ),
          const SizedBox(height: 6),
          if (doses.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: Text(
                'No doses scheduled today.',
                style: TextStyle(color: c.muted),
              ),
            )
          else
            for (final dose in doses)
              Container(
                padding: const EdgeInsets.symmetric(vertical: 10),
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
                          DateText.time(TimeOfDay.fromDateTime(dose.scheduledAt)),
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                          ),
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
              ),
        ],
      ),
    );
  }
}