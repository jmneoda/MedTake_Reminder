import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../../core/widgets/app_card.dart';
import '../../core/widgets/status_chip.dart';
import '../home_models.dart';

/// "Today's doses": each dose with its status.
class DosesCard extends StatefulWidget {
  const DosesCard({super.key, required this.doses});

  static const pageSize = 5;

  final List<DoseItem> doses;

  @override
  State<DosesCard> createState() => _DosesCardState();
}

class _DosesCardState extends State<DosesCard> {
  int _page = 0;

  @override
  void didUpdateWidget(covariant DosesCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.doses.length != oldWidget.doses.length) {
      final pageCount = (widget.doses.length / DosesCard.pageSize).ceil();
      _page = _page.clamp(0, pageCount > 0 ? pageCount - 1 : 0);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final doses = widget.doses;
    final pageCount = (doses.length / DosesCard.pageSize).ceil();
    final currentPage = _page.clamp(0, pageCount > 0 ? pageCount - 1 : 0);
    final first = currentPage * DosesCard.pageSize;
    final last = (first + DosesCard.pageSize).clamp(0, doses.length);
    final shown = doses.skip(first).take(DosesCard.pageSize);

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
                style: TextStyle(color: c.muted),
              ),
            )
          else
            for (final dose in shown) _DoseRow(dose: dose),
          if (doses.isNotEmpty) ...[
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
                  '${first + 1}–$last of ${doses.length}\n'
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
                style: const TextStyle(
                  fontSize: 17,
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
    );
  }
}
