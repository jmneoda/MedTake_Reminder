import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../../core/widgets/app_card.dart';
import '../../core/widgets/status_chip.dart';
import '../home_models.dart';

/// "Expiring soon": medicines close to their expiration date.
class ExpiringCard extends StatelessWidget {
  const ExpiringCard({super.key, required this.medicines});

  final List<ExpiringMedicine> medicines;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Expiring soon',
            style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
          ),
          const SizedBox(height: 8),
          if (medicines.isEmpty)
            Text(
              'No medicines close to expiring.',
              style: TextStyle(color: context.colors.muted),
            )
          else
            for (final med in medicines)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Flexible(
                      child: Text(
                        '${med.name} ${med.mg} mg',
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    StatusChip.warning(med.daysLabel),
                  ],
                ),
              ),
        ],
      ),
    );
  }
}