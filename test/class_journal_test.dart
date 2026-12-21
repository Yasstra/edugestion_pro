import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gestion_classe_pro/features/lesson_plans/presentation/class_journal_page.dart';

void main() {
  testWidgets('ClassJournalPage renders date header and app bar', (
    WidgetTester tester,
  ) async {
    final fixedDate = DateTime(2026, 11, 10);
    await tester.pumpWidget(
      MaterialApp(
        home: ClassJournalPage(initialDate: fixedDate),
      ),
    );

    // Initial pump shows AppBar and DateHeader
    expect(find.text('Cahier journal'), findsOneWidget);
    expect(find.byIcon(Icons.print_outlined), findsOneWidget);
    expect(find.byIcon(Icons.chevron_left), findsOneWidget);
    expect(find.byIcon(Icons.chevron_right), findsOneWidget);
    expect(find.textContaining('10 novembre 2026'), findsOneWidget);
  });
}
