import 'package:flutter_test/flutter_test.dart';
import 'package:gestion_classe_pro/features/lesson_plans/data/lesson_plan_pdf_importer.dart';

void main() {
  test('extracts lesson details from a Faso preparation sheet', () {
    final draft = LessonPlanPdfDraft.fromText(
      '''
Grammaire CM1 : Fiche n°01
Discipline : Français
Matière : grammaire
Thème : L’école-la famille
Titre : la phrase
Objectifs d'apprentissage
- identifier une phrase dans un texte
- trouver une phrase personnelle à l’écrit
Matériels/supports :
- ardoises individuelles
Documents : guide du maître
Durée : 30 mn
Méthode / technique : Travaux de groupes, tutorat
DÉROULEMENT
Motivation : répondre aux questions
''',
      firstPage: 2,
      lastPage: 4,
    );

    expect(draft.firstPage, 2);
    expect(draft.lastPage, 4);
    expect(draft.subject, 'Français');
    expect(draft.discipline, 'grammaire');
    expect(draft.theme, 'L’école-la famille');
    expect(draft.title, 'la phrase');
    expect(draft.durationMinutes, 30);
    expect(draft.objectives, [
      'identifier une phrase dans un texte',
      'trouver une phrase personnelle à l’écrit',
    ]);
    expect(draft.materials, '- ardoises individuelles');
    expect(draft.techniques, 'Travaux de groupes, tutorat');
    expect(draft.procedure, isNull);
    expect(draft.phases.single.name, 'Motivation');
    expect(draft.phases.single.unmappedText, 'répondre aux questions');
    expect(draft.unmappedText, 'répondre aux questions');
  });
}
