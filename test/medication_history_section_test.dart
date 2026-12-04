import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medtake_reminder/core/theme/app_theme.dart';
import 'package:medtake_reminder/medication_history/history_entry.dart';
import 'package:medtake_reminder/medication_history/widgets/history_section.dart';

void main() {
  testWidgets('history section paginates five entries with previous and next', (
    tester,
  ) async {
    final entries = [
      for (var i = 1; i <= 7; i++)
        HistoryEntry(
          title: 'Medicine $i',
          subtitle: 'Added today',
          chip: HistoryChip.added,
        ),
    ];

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.build(AppAccent.teal, Brightness.light),
        home: Scaffold(
          body: HistorySection(
            title: 'Added medicines',
            entries: entries,
            emptyText: 'No medicines added yet.',
          ),
        ),
      ),
    );

    expect(find.text('Medicine 1'), findsOneWidget);
    expect(find.text('Medicine 5'), findsOneWidget);
    expect(find.text('Medicine 6'), findsNothing);
    expect(find.text('1–5 of 7\nPage 1 of 2'), findsOneWidget);
    expect(
      tester.widget<OutlinedButton>(find.byType(OutlinedButton)).onPressed,
      isNull,
    );
    expect(
      tester.widget<ElevatedButton>(find.byType(ElevatedButton)).onPressed,
      isNotNull,
    );

    await tester.tap(find.text('Next ›'));
    await tester.pumpAndSettle();

    expect(find.text('Medicine 5'), findsNothing);
    expect(find.text('Medicine 6'), findsOneWidget);
    expect(find.text('Medicine 7'), findsOneWidget);
    expect(find.text('6–7 of 7\nPage 2 of 2'), findsOneWidget);
    expect(
      tester.widget<ElevatedButton>(find.byType(ElevatedButton)).onPressed,
      isNull,
    );

    await tester.tap(find.text('‹ Previous'));
    await tester.pumpAndSettle();

    expect(find.text('Medicine 1'), findsOneWidget);
    expect(find.text('Medicine 6'), findsNothing);
  });
}
