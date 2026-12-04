/// Which tag a history row shows.
enum HistoryChip { taken, notTaken, added, outOfStock, expired }

/// One row in the Medication History.
class HistoryEntry {
  const HistoryEntry({
    required this.title,
    required this.subtitle,
    required this.chip,
  });

  final String title; // Paracetamol 500 mg
  final String subtitle; // Nov 5 · 06:01
  final HistoryChip chip;
}