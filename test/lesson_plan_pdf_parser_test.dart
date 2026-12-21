import 'package:flutter_test/flutter_test.dart';
import 'package:gestion_classe_pro/features/lesson_plans/data/lesson_plan_pdf_parser.dart';

void main() {
  test('extracts fields from the curriculum fiche layout', () {
    final draft = LessonPlanPdfDraft.fromText('''
Champ disciplinaire : langues et communication
Discipline : français
Matière : conjugaison
Thème : l’école - la famille
Titre : les verbes être et avoir au présent de l’indicatif
Objectifs d’apprentissage :
À l’issue de la séance, l’apprenant.e doit être capable de :
- conjuguer à l’oral et à l’écrit les verbes être et avoir au présent ;
- compléter des phrases avec ces verbes.
Matériel/support :
- collectif : tableau noir, craie
Document : livre de français CE2 page 9
Durée : 30 min
Techniques utilisées : travaux de groupes, tutorat
DÉROULEMENT
ÉTAPES / DURÉE ... OBSERVATIONS
PHASE DE PRÉSENTATION
Activités de l’enseignant : échange avec les élèves.
''');

    expect(draft.disciplinaryField, 'langues et communication');
    expect(draft.subject, 'français');
    expect(draft.discipline, 'conjugaison');
    expect(draft.theme, 'l’école - la famille');
    expect(draft.title, 'les verbes être et avoir au présent de l’indicatif');
    expect(draft.durationMinutes, 30);
    expect(draft.objectives, [
      'conjuguer à l’oral et à l’écrit les verbes être et avoir au présent ;',
      'compléter des phrases avec ces verbes.',
    ]);
    expect(draft.materials, '- collectif : tableau noir, craie');
    expect(draft.techniques, 'travaux de groupes, tutorat');
    expect(draft.procedure, isNull);
    expect(draft.phases, hasLength(1));
    expect(draft.phases.single.name, 'PRÉSENTATION');
    expect(draft.unmappedText, contains('ÉTAPES / DURÉE ... OBSERVATIONS'));
    expect(draft.phases.single.teacherActivity, 'échange avec les élèves.');
  });

  test('recognizes the discipline/activity label variant', () {
    final draft = LessonPlanPdfDraft.fromText('''
Discipline / Activité : mathématiques
Matière : calcul mental
''');

    expect(draft.subject, 'mathématiques');
    expect(draft.discipline, 'calcul mental');
  });

  test('extracts fields from the no-colon table fiche layout', () {
    final draft = LessonPlanPdfDraft.fromText('''
FICHE PEDAGOGIQUE N° 2
Classe : CM1 Effectif : 24
Date 30/09/2026
champ disciplinaire sciences humaines et sociale
discipline Français
matière grammaire
thème Le nom et ses déterminants.
titre Le nom
Objectifs d'apprentissages
dire ce que c’est que le nom
souligner le nom dans un texte
Matériels/supports
tableau, ardoises, craie
Techniques/méthodes
travaux de groupe
durée 30mn
DEROULEMENT DE LA SEANCE
PHASE DE PRESENTATION
''');

    expect(draft.classLevel, 'CM1');
    expect(draft.sourceDate, '30/09/2026');
    expect(draft.disciplinaryField, 'sciences humaines et sociale');
    expect(draft.subject, 'Français');
    expect(draft.discipline, 'grammaire');
    expect(draft.theme, 'Le nom et ses déterminants.');
    expect(draft.title, 'Le nom');
    expect(draft.objectives, [
      'dire ce c’est que le nom',
      'souligner le nom dans un texte',
    ]);
    expect(draft.materials, 'tableau, ardoises, craie');
    expect(draft.techniques, 'travaux de groupe');
    expect(draft.durationMinutes, 30);
    expect(draft.phases, isNotEmpty);
  });

  test('warns when PDF text contains replacement characters', () {
    final draft = LessonPlanPdfDraft.fromText('''
Mati\ufffdre : lecture
Titre : La phrase
''');

    expect(draft.discipline, 'lecture');
    expect(draft.warnings, contains(contains('caractères illisibles')));
  });

  test('splits a multi-fiche PDF at each curriculum metadata page', () {
    final drafts = LessonPlanPdfDraft.fromPages([
      'Couverture',
      'Champ disciplinaire : langues et communication\nTitre : Première fiche',
      'Déroulement de la première fiche\nPage 3 sur 4',
      'Champ disciplinaire : mathématiques\nTitre : Deuxième fiche',
    ]);

    expect(drafts, hasLength(2));
    expect(drafts.first.firstPage, 2);
    expect(drafts.first.lastPage, 3);
    expect(drafts.first.title, 'Première fiche');
    expect(drafts.first.unmappedText, 'de la première fiche');
    expect(drafts.last.firstPage, 4);
    expect(drafts.last.lastPage, 4);
    expect(drafts.last.title, 'Deuxième fiche');
  });

  test('detects multi-fiche table documents by fiche heading', () {
    final drafts = LessonPlanPdfDraft.fromPages([
      'Page de garde',
      'FICHE PEDAGOGIQUE N° 1\nTitre : Première',
      'Déroulement de la première',
      'FICHE PEDAGOGIQUE N° 2\nTitre : Deuxième',
    ]);

    expect(drafts, hasLength(2));
    expect(drafts.first.firstPage, 2);
    expect(drafts.first.lastPage, 3);
    expect(drafts.last.firstPage, 4);
    expect(drafts.last.title, 'Deuxième');
  });

  test('keeps a single candidate when no metadata page is detected', () {
    final drafts = LessonPlanPdfDraft.fromPages(['Fiche libre']);

    expect(drafts, hasLength(1));
    expect(drafts.single.firstPage, 1);
    expect(drafts.single.lastPage, 1);
    expect(drafts.single.text, 'Fiche libre');
  });

  test(
    'keeps unclassified phase text separate from teacher and learner roles',
    () {
      final draft = LessonPlanPdfDraft.fromText('''
DÉROULEMENT
Motivation
Répondre aux questions sur le thème.
Activités de l’enseignant : pose des questions.
Activités des apprenants : répondent oralement.
Observations : participation.
''');

      expect(draft.phases, hasLength(1));
      expect(draft.phases.single.name, 'Motivation');
      expect(draft.phases.single.teacherActivity, 'pose des questions.');
      expect(draft.phases.single.learnerActivity, 'répondent oralement.');
      expect(draft.phases.single.observations, 'participation.');
      expect(
        draft.phases.single.unmappedText,
        'Répondre aux questions sur le thème.',
      );
      expect(draft.unmappedText, 'Répondre aux questions sur le thème.');
    },
  );
}
