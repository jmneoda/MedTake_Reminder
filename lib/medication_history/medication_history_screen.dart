import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../manage_alarm/alarm_provider.dart';
import '../manage_medicine/medicine_provider.dart';
import 'history_builder.dart';
import 'widgets/history_section.dart';

/// The History tab: what was taken, missed, added, and what needs replacing.
class MedicationHistoryScreen extends StatelessWidget {
  const MedicationHistoryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final alarms = context.watch<AlarmProvider>();
    final inventory = context.watch<MedicineProvider>();

    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
        children: [
          const Text(
            'Medication History',
            style: TextStyle(fontSize: 26, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 16),
          ..._sections(alarms, inventory),
        ],
      ),
    );
  }

  List<Widget> _sections(AlarmProvider alarms, MedicineProvider inventory) {
    final history = MedicationHistory.build(
      doses: alarms.doses,
      medicines: inventory.medicines,
    );

    return [
      HistorySection(
        title: 'Taken on time',
        entries: history.taken,
        emptyText: 'No doses taken yet.',
      ),
      const SizedBox(height: 14),
      HistorySection(
        title: 'Not taken',
        entries: history.notTaken,
        emptyText: 'No missed doses. Well done!',
      ),
      const SizedBox(height: 14),
      HistorySection(
        title: 'Added medicines',
        entries: history.added,
        emptyText: 'No medicines added yet.',
      ),
      const SizedBox(height: 14),
      HistorySection(
        title: 'Out of stock / Expired',
        entries: history.needsReplacing,
        emptyText: 'Nothing to replace right now.',
      ),
    ];
  }
}