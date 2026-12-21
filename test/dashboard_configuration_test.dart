import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gestion_classe_pro/features/dashboard/presentation/dashboard_page.dart';
import 'package:gestion_classe_pro/features/students/presentation/students_page.dart';

void main() {
  testWidgets('unconfigured Supabase explains setup without a retry action', (
    tester,
  ) async {
    var retryCount = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: DashboardPage(onRetryWorkspace: () => retryCount++),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Connexion à Supabase requise'), findsOneWidget);
    expect(find.textContaining('Configurez-les au lancement'), findsOneWidget);
    expect(find.text('Réessayer'), findsNothing);
    expect(retryCount, 0);
  });

  testWidgets('unconfigured Supabase explains why students cannot be added', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(home: Scaffold(body: StudentsPage())),
    );
    await tester.pumpAndSettle();

    expect(find.text('Ajout des élèves indisponible'), findsOneWidget);
    expect(find.textContaining('Configurez SUPABASE_URL'), findsOneWidget);
  });
}
