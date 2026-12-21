import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gestion_classe_pro/features/attendance/data/attendance_repository.dart';
import 'package:gestion_classe_pro/features/attendance/presentation/attendance_page.dart';

void main() {
  testWidgets('AttendancePage renders without students when unconfigured', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: AttendancePage(initialSession: AttendanceSession.morning),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Appel du matin'), findsOneWidget);
    expect(
      find.text('Aucun élève dans cette classe.\nAjoutez d’abord des élèves.'),
      findsOneWidget,
    );
  });
}
