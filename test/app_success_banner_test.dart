import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medtake_reminder/core/theme/app_theme.dart';
import 'package:medtake_reminder/core/widgets/app_success_banner.dart';

void main() {
  testWidgets('success banner disappears after three seconds', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.build(AppAccent.teal, Brightness.light),
        home: const Scaffold(
          body: AppSuccessBanner(message: 'Saved successfully'),
        ),
      ),
    );

    expect(find.text('Saved successfully'), findsOneWidget);

    await tester.pump(const Duration(seconds: 2));
    expect(find.text('Saved successfully'), findsOneWidget);

    await tester.pump(const Duration(seconds: 1));
    expect(find.text('Saved successfully'), findsNothing);
  });
}
