import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gestion_classe_pro/features/lesson_plans/presentation/daily_homework_page.dart';

void main() {
  testWidgets('DailyHomeworkPage renders correctly with date control', (
    WidgetTester tester,
  ) async {
    final fixedDate = DateTime(2026, 11, 10);
    await tester.pumpWidget(
      MaterialApp(
        home: DailyHomeworkPage(date: fixedDate),
      ),
    );

    expect(find.text('Devoirs du jour'), findsOneWidget);
    expect(find.text('Changer'), findsOneWidget);
  });
}
