import 'package:flutter/material.dart';

import '../core/models/dose_status.dart';
import '../core/utils/date_text.dart';
import '../manage_alarm/dose_record.dart';
import '../manage_medicine/medicine_model.dart';
import 'history_entry.dart';

/// The four lists shown on the Medication History screen.
class MedicationHistory {
  const MedicationHistory({
    required this.taken,
    required this.notTaken,
    required this.added,
    required this.needsReplacing,
  });

  final List<HistoryEntry> taken; // doses taken on time
  final List<HistoryEntry> notTaken; // doses missed after 3 minutes
  final List<HistoryEntry> added; // medicines added to the inventory
  final List<HistoryEntry> needsReplacing; // out of stock or expired

  /// Builds the history from the records the other modules already keep.
  /// Newest entries come first.
  factory MedicationHistory.build({
    required List<DoseRecord> doses,
    required List<Medicine> medicines,
  }) {
    final now = DateTime.now();

    // Nov 5 · 06:01   (the year is added when it is not this year)
    String when(DateTime d) {
      final date = d.year == now.year ? DateText.monthDay(d) : DateText.fullDate(d);
      return '$date · ${DateText.time(TimeOfDay.fromDateTime(d))}';
    }

    String dateOnly(DateTime d) =>
        d.year == now.year ? DateText.monthDay(d) : DateText.fullDate(d);

    String nameOf(String name, int mg) => '$name $mg mg';

    // ------------------------------------------------------ Taken on time
    final takenDoses = doses.where((d) => d.status == DoseStatus.taken).toList()
      ..sort((a, b) =>
          (b.takenAt ?? b.scheduledAt).compareTo(a.takenAt ?? a.scheduledAt));

    final taken = [
      for (final d in takenDoses)
        HistoryEntry(
          title: nameOf(d.medicineName, d.mg),
          subtitle: when(d.takenAt ?? d.scheduledAt),
          chip: HistoryChip.taken,
        ),
    ];

    // ----------------------------------------------------------- Not taken
    final missedDoses =
        doses.where((d) => d.status == DoseStatus.notTaken).toList()
          ..sort((a, b) => b.scheduledAt.compareTo(a.scheduledAt));

    final notTaken = [
      for (final d in missedDoses)
        HistoryEntry(
          title: nameOf(d.medicineName, d.mg),
          subtitle: when(d.scheduledAt),
          chip: HistoryChip.notTaken,
        ),
    ];

    // ------------------------------------------------------ Added medicines
    final byNewest = [...medicines]..sort((a, b) {
        final ad = a.createdAt;
        final bd = b.createdAt;
        if (ad == null && bd == null) return 0;
        if (ad == null) return -1; // still saving, so it is the newest
        if (bd == null) return 1;
        return bd.compareTo(ad);
      });

    final added = [
      for (final m in byNewest)
        HistoryEntry(
          title: nameOf(m.name, m.mg),
          subtitle: m.createdAt == null
              ? 'Added just now'
              : 'Added ${dateOnly(m.createdAt!)}',
          chip: HistoryChip.added,
        ),
    ];

    // ------------------------------------------- Out of stock / Expired
    final expired = medicines.where((m) => m.isExpired).toList()
      ..sort((a, b) => a.daysLeft.compareTo(b.daysLeft));
    final outOfStock = medicines.where((m) => m.isOutOfStock).toList()
      ..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));

    final needsReplacing = [
      for (final m in expired)
        HistoryEntry(
          title: nameOf(m.name, m.mg),
          subtitle: 'Expired ${m.expiryLabel}',
          chip: HistoryChip.expired,
        ),
      for (final m in outOfStock)
        HistoryEntry(
          title: nameOf(m.name, m.mg),
          subtitle: 'Quantity 0',
          chip: HistoryChip.outOfStock,
        ),
    ];

    return MedicationHistory(
      taken: taken,
      notTaken: notTaken,
      added: added,
      needsReplacing: needsReplacing,
    );
  }
}