import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:gestion_classe_pro/app.dart';
import 'package:gestion_classe_pro/features/more/presentation/more_page.dart';

void main() {
  testWidgets('displays the class dashboard', (WidgetTester tester) async {
    await tester.pumpWidget(const GestionClasseProApp());
    await tester.pumpAndSettle();

    expect(find.text('Tableau de bord'), findsOneWidget);
    expect(find.text('Élèves'), findsOneWidget);
    expect(find.text('Fiches'), findsOneWidget);
    expect(find.text('Connexion à Supabase requise'), findsOneWidget);
    expect(find.text('Réessayer'), findsNothing);
    expect(find.byTooltip('Ajouter'), findsNothing);
  });

  testWidgets('all main navigation tabs open', (WidgetTester tester) async {
    await tester.pumpWidget(const GestionClasseProApp());
    await tester.pumpAndSettle();

    final destinations = <String, String>{
      'Élèves': 'Ajout des élèves indisponible',
      'Fiches': 'Créer ma première fiche',
      'Notes': 'Créer la première évaluation',
      'Plus': 'Préparer les cours',
    };

    for (final entry in destinations.entries) {
      await tester.tap(find.text(entry.key).last);
      await tester.pumpAndSettle();
      expect(
        find.textContaining(entry.value),
        findsAtLeastNWidgets(1),
        reason: entry.key,
      );
    }

    for (final tool in [
      'Appel du matin',
      'Appel du soir',
      'Bilan mensuel des présences',
      'Bibliothèque',
      'Programme et emploi du temps',
      'Cahier journal',
    ]) {
      expect(find.text(tool), findsOneWidget, reason: 'Plus > $tool');
    }

    final morePageList = find.descendant(
      of: find.byType(MorePage),
      matching: find.byType(Scrollable),
    );
    await tester.drag(morePageList, const Offset(0, -500));
    await tester.pumpAndSettle();
    expect(find.text('Bulletins'), findsOneWidget);
    expect(find.text('Statistiques'), findsOneWidget);

    await tester.tap(find.text('Fiches').last);
    await tester.pumpAndSettle();
    expect(find.text('Programme et horaires'), findsOneWidget);
    expect(find.text('Bibliothèque'), findsOneWidget);
    expect(find.text('Fiches web Faso'), findsOneWidget);
    expect(find.text('Documents administratifs'), findsOneWidget);
  });
}
