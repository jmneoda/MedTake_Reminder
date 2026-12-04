import 'package:flutter/material.dart';

import '../../core/models/dose_status.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/app_card.dart';
import '../../core/widgets/status_chip.dart';
import '../history_entry.dart';

/// One card of the history, for example "Taken on time".
/// It shows the newest entries first, and a button to show all of them.
class HistorySection extends StatefulWidget {
  const HistorySection({
    super.key,
    required this.title,
    required this.entries,
    required this.emptyText,
  });

  /// How many entries show before "Show all".
  static const initialCount = 5;

  final String title;
  final List<HistoryEntry> entries;
  final String emptyText;

  @override
  State<HistorySection> createState() => _HistorySectionState();
}

class _HistorySectionState extends State<HistorySection> {
  bool _showAll = false;

  Widget _chipFor(HistoryChip chip) {
    switch (chip) {
      case HistoryChip.taken:
        return const StatusChip.dose(DoseStatus.taken);
      case HistoryChip.notTaken:
        return const StatusChip.dose(DoseStatus.notTaken);
      case HistoryChip.added:
        return const StatusChip.info('Added');
      case HistoryChip.outOfStock:
        return const StatusChip.warning('Out of stock');
      case HistoryChip.expired:
        return const StatusChip.alert('Expired');
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final entries = widget.entries;
    final canExpand = entries.length > HistorySection.initialCount;
    final shown = (_showAll || !canExpand)
        ? entries
        : entries.take(HistorySection.initialCount).toList();

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            widget.title,
            style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
          ),
          const SizedBox(height: 6),
          if (entries.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 10),
              child: Text(widget.emptyText, style: TextStyle(color: c.muted)),
            )
          else
            for (final entry in shown)
              Container(
                padding: const EdgeInsets.symmetric(vertical: 10),
                decoration: BoxDecoration(
                  border: Border(top: BorderSide(color: c.line)),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            entry.title,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                          Text(
                            entry.subtitle,
                            style: TextStyle(fontSize: 12, color: c.muted),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    _chipFor(entry.chip),
                  ],
                ),
              ),
          if (canExpand)
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                onPressed: () => setState(() => _showAll = !_showAll),
                child: Text(
                  _showAll ? 'Show less' : 'Show all (${entries.length})',
                ),
              ),
            ),
        ],
      ),
    );
  }
}