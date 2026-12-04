import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils/date_text.dart';
import '../../core/widgets/app_card.dart';
import '../schedule_builder.dart';
import 'time_chip.dart';

/// The "Automatic schedule" card: every alarm that will be created,
/// 5 days per page, with Previous and Next buttons.
class SchedulePreview extends StatelessWidget {
  const SchedulePreview({
    super.key,
    required this.startDate,
    required this.times,
    required this.days,
    this.maxDoses,
    required this.page,
    required this.onPageChanged,
  });

  static const pageSize = 5;

  final DateTime startDate;
  final List<TimeOfDay> times;
  final int? days; // null when the days field is empty or wrong
  final int? maxDoses;
  final int page;
  final ValueChanged<int> onPageChanged;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    const titleStyle = TextStyle(fontWeight: FontWeight.w700, fontSize: 16);

    if (days == null) {
      return AppCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Automatic schedule', style: titleStyle),
            const SizedBox(height: 6),
            Text(
              'Enter a number of days allowed by the available medicine.',
              style: TextStyle(fontSize: 13, color: c.muted),
            ),
          ],
        ),
      );
    }

    final sorted = [...times]
      ..sort((a, b) => (a.hour * 60 + a.minute).compareTo(b.hour * 60 + b.minute));
    final now = DateTime.now();
    final dayCount = days!;
    final allDoseTimes = ScheduleBuilder.doseTimes(
      startDate: startDate,
      times: sorted,
      days: dayCount,
    );
    final skipped = allDoseTimes.where((dose) => dose.isBefore(now)).length;
    final scheduled = allDoseTimes
        .where((dose) => !dose.isBefore(now))
        .take(maxDoses ?? allDoseTimes.length)
        .toSet();

    DateTime when(int dayIndex, TimeOfDay t) => DateTime(
          startDate.year,
          startDate.month,
          startDate.day + dayIndex,
          t.hour,
          t.minute,
        );

    final created = scheduled.length;

    final endDate = DateTime(startDate.year, startDate.month, startDate.day + dayCount - 1);
    final pages = (dayCount / pageSize).ceil();
    final current = page.clamp(0, pages - 1);
    final first = current * pageSize;
    final last = (first + pageSize).clamp(0, dayCount);

    final perDay =
        sorted.length == 1 ? '1 time a day' : '${sorted.length} times a day';
    final dayWord = dayCount == 1 ? 'day' : 'days';

    final buttonShape = RoundedRectangleBorder(borderRadius: BorderRadius.circular(10));

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Automatic schedule', style: titleStyle),
          const SizedBox(height: 4),
          Text.rich(
            TextSpan(
              style: TextStyle(fontSize: 13, color: c.muted),
              children: [
                TextSpan(text: '$perDay × $dayCount $dayWord = '),
                TextSpan(
                  text: '$created ${created == 1 ? 'alarm' : 'alarms'}',
                  style: TextStyle(fontWeight: FontWeight.w700, color: c.text),
                ),
                TextSpan(
                  text: ', set automatically from ${DateText.monthDay(startDate)} '
                      'to ${DateText.fullDate(endDate)}.',
                ),
              ],
            ),
          ),
          if (skipped > 0)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(
                '$skipped ${skipped == 1 ? 'dose' : 'doses'} earlier today '
                '${skipped == 1 ? 'is' : 'are'} skipped (crossed out).',
                style: TextStyle(fontSize: 12, color: c.warn),
              ),
            ),
          const SizedBox(height: 8),

          for (var i = first; i < last; i++)
            Builder(builder: (context) {
              final day = DateTime(startDate.year, startDate.month, startDate.day + i);
              return Container(
                padding: const EdgeInsets.symmetric(vertical: 8),
                decoration: BoxDecoration(
                  border: Border(top: BorderSide(color: c.line)),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SizedBox(
                      width: 84,
                      child: Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: Text.rich(
                          TextSpan(
                            style: const TextStyle(fontSize: 13),
                            children: [
                              TextSpan(
                                text: DateText.weekday(day),
                                style: const TextStyle(fontWeight: FontWeight.w700),
                              ),
                              TextSpan(text: ' ${DateText.monthDay(day)}'),
                            ],
                          ),
                        ),
                      ),
                    ),
                    Expanded(
                      child: Wrap(
                        alignment: WrapAlignment.end,
                        spacing: 6,
                        runSpacing: 6,
                        children: [
                          for (final t in sorted)
                            if (when(i, t).isBefore(now) ||
                                scheduled.contains(when(i, t)))
                            TimeChip(
                              label: DateText.time(t),
                              small: true,
                              skipped: when(i, t).isBefore(now),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              );
            }),

          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              OutlinedButton(
                onPressed: current > 0 ? () => onPageChanged(current - 1) : null,
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(104, 44),
                  shape: buttonShape,
                  textStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
                ),
                child: const Text('‹ Previous'),
              ),
              Text(
                'Days ${first + 1}–$last of $dayCount\nPage ${current + 1} of $pages',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 12, color: c.muted),
              ),
              ElevatedButton(
                onPressed:
                    current < pages - 1 ? () => onPageChanged(current + 1) : null,
                style: ElevatedButton.styleFrom(
                  minimumSize: const Size(104, 44),
                  shape: buttonShape,
                  textStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
                ),
                child: const Text('Next ›'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}