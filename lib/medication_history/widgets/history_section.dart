import 'package:flutter/material.dart';

import '../../core/models/dose_status.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/app_card.dart';
import '../../core/widgets/status_chip.dart';
import '../history_entry.dart';

/// One card of the history, for example "Taken on time".
/// It shows the newest entries first, five at a time.
class HistorySection extends StatefulWidget {
  const HistorySection({
    super.key,
    required this.title,
    required this.entries,
    required this.emptyText,
  });

  static const pageSize = 5;

  final String title;
  final List<HistoryEntry> entries;
  final String emptyText;

  @override
  State<HistorySection> createState() => _HistorySectionState();
}

class _HistorySectionState extends State<HistorySection> {
  int _page = 0;

  @override
  void didUpdateWidget(covariant HistorySection oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.entries.length != oldWidget.entries.length) {
      final pageCount = (widget.entries.length / HistorySection.pageSize)
          .ceil();
      _page = _page.clamp(0, pageCount > 0 ? pageCount - 1 : 0);
    }
  }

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
    final pageCount = (entries.length / HistorySection.pageSize).ceil();
    final currentPage = _page.clamp(0, pageCount > 0 ? pageCount - 1 : 0);
    final first = currentPage * HistorySection.pageSize;
    final last = (first + HistorySection.pageSize).clamp(0, entries.length);
    final shown = entries.skip(first).take(HistorySection.pageSize);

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
          if (entries.isNotEmpty) ...[
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                OutlinedButton(
                  onPressed: currentPage > 0
                      ? () => setState(() => _page = currentPage - 1)
                      : null,
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(88, 40),
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    textStyle: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  child: const Text('‹ Previous'),
                ),
                Text(
                  '${first + 1}–$last of ${entries.length}\n'
                  'Page ${currentPage + 1} of $pageCount',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 11, color: c.muted),
                ),
                ElevatedButton(
                  onPressed: currentPage < pageCount - 1
                      ? () => setState(() => _page = currentPage + 1)
                      : null,
                  style: ElevatedButton.styleFrom(
                    minimumSize: const Size(88, 40),
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    textStyle: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  child: const Text('Next ›'),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
