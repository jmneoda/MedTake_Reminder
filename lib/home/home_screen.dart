import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/utils/date_text.dart';
import '../manage_alarm/alarm_provider.dart';
import '../manage_medicine/medicine_provider.dart';
import 'home_models.dart';
import 'widgets/doses_card.dart';
import 'widgets/expiring_card.dart';
import 'widgets/home_header.dart';
import 'widgets/overview_card.dart';

/// The Home tab (Dashboard): an overview of the user's day.
/// Everything here is real data from the Alarm and Inventory modules.
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final alarms = context.watch<AlarmProvider>();
    final inventory = context.watch<MedicineProvider>();

    // Today's doses, from the Alarm module.
    final doses = [
      for (final d in alarms.todayDoses)
        DoseItem(
          time: TimeOfDay.fromDateTime(d.scheduledAt),
          medicineName: d.medicineName,
          mg: d.mg,
          status: d.status,
        ),
    ];
    final nextDose = alarms.nextDose;
    final taken = alarms.todayDoses.where((d) => d.status.name == 'taken').length;

    // Medicines that are expired or close to expiring, from the Inventory.
    final expiring = [
      for (final m in inventory.expiringSoon)
        ExpiringMedicine(name: m.name, mg: m.mg, daysLeft: m.daysLeft),
    ];

    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
        children: [
          const HomeHeader(),
          const SizedBox(height: 14),
          OverviewCard(
            nextDose: nextDose == null
                ? '--'
                : DateText.time(TimeOfDay.fromDateTime(nextDose.scheduledAt)),
            taken: '$taken of ${doses.length}',
            expiring: '${expiring.length}',
          ),
          const SizedBox(height: 14),
          DosesCard(doses: doses),
          const SizedBox(height: 14),
          ExpiringCard(medicines: expiring),
        ],
      ),
    );
  }
}