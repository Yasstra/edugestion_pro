import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gestion_classe_pro/features/lesson_plans/data/lesson_plan_pdf_parser.dart';
import 'package:gestion_classe_pro/features/lesson_plans/presentation/lesson_plan_pdf_import_review_dialog.dart';

void main() {
  testWidgets(
    'returns corrected selections without changing the source draft',
    (tester) async {
      const draft = LessonPlanPdfDraft(
        firstPage: 2,
        lastPage: 3,
        text: 'Texte source',
        title: 'Titre extrait',
        objectives: ['Lire'],
        phases: [
          LessonPlanPdfPhase(
            name: 'Motivation',
            teacherActivity: 'Présente le sujet',
          ),
        ],
      );
      LessonPlanPdfImportPatch? result;

      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => Scaffold(
              body: TextButton(
                onPressed: () async {
                  result = await showDialog<LessonPlanPdfImportPatch>(
                    context: context,
                    builder: (_) => const LessonPlanPdfImportReviewDialog(
                      draft: draft,
                      currentValues: {'title': 'Titre déjà saisi'},
                      currentObjectives: [],
                      currentPhases: {'motivation': false},
                    ),
                  );
                },
                child: const Text('Ouvrir'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Ouvrir'));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byWidgetPredicate(
          (widget) =>
              widget is TextField &&
              widget.decoration?.labelText == 'Titre de la leçon',
        ),
        'Le titre corrigé',
      );
      await tester.tap(find.text('Appliquer : Titre de la leçon'));
      await tester.enterText(
        find.byWidgetPredicate(
          (widget) =>
              widget is TextField &&
              widget.decoration?.labelText == 'Activités de l’enseignant',
        ),
        'Fait écouter un son',
      );
      await tester.tap(find.text('Appliquer la sélection'));
      await tester.pumpAndSettle();

      expect(result, isNotNull);
      expect(result!.fields, {'title': 'Le titre corrigé'});
      expect(result!.objectives, ['Lire']);
      expect(result!.phases, contains('motivation'));
      expect(
        result!.phases['motivation']!.teacherActivity,
        'Fait écouter un son',
      );
      expect(draft.title, 'Titre extrait');
      expect(draft.phases.single.teacherActivity, 'Présente le sujet');
    },
  );

  testWidgets('cancel returns no patch to apply', (tester) async {
    const draft = LessonPlanPdfDraft(
      firstPage: 1,
      lastPage: 1,
      text: 'Texte source',
      title: 'Titre extrait',
    );
    LessonPlanPdfImportPatch? result;

    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () async {
                result = await showDialog<LessonPlanPdfImportPatch>(
                  context: context,
                  builder: (_) => const LessonPlanPdfImportReviewDialog(
                    draft: draft,
                    currentValues: {'title': 'Titre déjà saisi'},
                    currentObjectives: [],
                    currentPhases: {},
                  ),
                );
              },
              child: const Text('Ouvrir'),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Ouvrir'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byWidgetPredicate(
        (widget) =>
            widget is TextField &&
            widget.decoration?.labelText == 'Titre de la leçon',
      ),
      'Modification non appliquée',
    );
    await tester.tap(find.text('Annuler'));
    await tester.pumpAndSettle();

    expect(result, isNull);
    expect(draft.title, 'Titre extrait');
  });

  testWidgets('allows editing and preserving unclassified extracted text', (
    tester,
  ) async {
    final draft = LessonPlanPdfDraft.fromText('''
DÉROULEMENT
Motivation
Texte sans rôle identifié
''');
    LessonPlanPdfImportPatch? result;

    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () async {
                result = await showDialog<LessonPlanPdfImportPatch>(
                  context: context,
                  builder: (_) => LessonPlanPdfImportReviewDialog(
                    draft: draft,
                    currentValues: const {},
                    currentObjectives: const [],
                    currentPhases: const {},
                  ),
                );
              },
              child: const Text('Ouvrir'),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Ouvrir'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byWidgetPredicate(
        (widget) =>
            widget is TextField &&
            widget.decoration?.labelText == 'Texte du déroulement non classé',
      ),
      'Texte vérifié par l’enseignant',
    );
    await tester.tap(find.text('Appliquer la sélection'));
    await tester.pumpAndSettle();

    expect(result?.unmappedText, 'Texte vérifié par l’enseignant');
  });
}
