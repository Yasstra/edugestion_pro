import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gestion_classe_pro/features/lesson_plans/data/curriculum_schedule.dart';
import 'package:gestion_classe_pro/features/lesson_plans/data/lesson_plan.dart';
import 'package:gestion_classe_pro/features/lesson_plans/presentation/daily_homework_page.dart';

void main() {
  test('shows only entered homework from plans dated for the selected day', () {
    final today = DateTime(2026, 11, 7);
    final plans = [
      LessonPlan(
        id: 'today',
        lessonDate: DateTime(2026, 11, 7, 9),
        subject: 'Français',
        theme: 'Conjugaison',
        title: 'Les verbes',
        lessonPhases: const [
          LessonPhase(name: 'Motivation', learnerActivity: 'Échanger.'),
          LessonPhase(
            name: 'Prolongement / transfert / devoir',
            teacherActivity: 'Noter dans le cahier.',
            learnerActivity: 'Faire les exercices de la page étudiée.',
          ),
        ],
      ),
      LessonPlan(
        id: 'other-day',
        lessonDate: DateTime(2026, 11, 6),
        subject: 'Mathématiques',
        theme: 'Calcul',
        lessonPhases: const [
          LessonPhase(
            name: 'Prolongement / transfert / devoir',
            learnerActivity: 'Contenu d’un autre jour.',
          ),
        ],
      ),
      LessonPlan(
        id: 'empty-homework',
        lessonDate: DateTime(2026, 11, 7),
        subject: 'Lecture',
        theme: 'Texte',
        lessonPhases: const [
          LessonPhase(name: 'Prolongement / transfert / devoir'),
        ],
      ),
    ];

    final items = dailyHomeworkForDate(plans, today);

    expect(items, hasLength(1));
    expect(items.single.plan.id, 'today');
    expect(
      items.single.phase.learnerActivity,
      'Faire les exercices de la page étudiée.',
    );
    expect(items.single.phase.teacherActivity, 'Noter dans le cahier.');
  });

  test('links homework only to its saved timetable and program records', () {
    final today = DateTime(2026, 11, 7);
    final plan = LessonPlan(
      id: 'plan',
      lessonDate: today,
      subject: 'Lecture',
      theme: 'Les sons',
      programLessonId: 'program-1',
      timetableSlotId: 'slot-1',
      lessonPhases: const [
        LessonPhase(
          name: 'Prolongement / transfert / devoir',
          learnerActivity: 'Relire la leçon.',
        ),
      ],
    );
    final slot = TimetableSlot(
      id: 'slot-1',
      dayOfWeek: today.weekday,
      startsAt: '08:00:00',
      endsAt: '08:45:00',
      disciplinaryField: 'Langues et communication',
      discipline: 'Français',
      subject: 'Lecture',
    );
    final programLesson = ProgramLesson(
      id: 'program-1',
      disciplinaryField: 'Langues et communication',
      discipline: 'Français',
      subject: 'Lecture',
      theme: 'Les sons',
      title: 'Étude du son',
      plannedMonth: today.month,
      sequence: 1,
      progress: ProgramLessonProgress.planned,
    );

    final assignments = dailyHomeworkForSchedule(
      plans: [plan],
      date: today,
      timetableSlots: [slot],
      programLessons: [programLesson],
    );

    expect(assignments, hasLength(1));
    expect(assignments.single.timetableSlot?.id, slot.id);
    expect(assignments.single.programLesson?.id, programLesson.id);
  });

  test(
    'does not infer schedule or curriculum links from matching subjects',
    () {
      final today = DateTime(2026, 11, 7);
      final plan = LessonPlan(
        id: 'plan',
        lessonDate: today,
        subject: 'Lecture',
        theme: 'Les sons',
        lessonPhases: const [
          LessonPhase(name: 'Devoir', learnerActivity: 'Relire la leçon.'),
        ],
      );
      final slot = TimetableSlot(
        id: 'different-slot',
        dayOfWeek: today.weekday,
        startsAt: '08:00:00',
        endsAt: '08:45:00',
        disciplinaryField: 'Langues et communication',
        discipline: 'Français',
        subject: 'Lecture',
      );
      final programLesson = ProgramLesson(
        id: 'different-program',
        disciplinaryField: 'Langues et communication',
        discipline: 'Français',
        subject: 'Lecture',
        theme: 'Les sons',
        title: 'Étude du son',
        plannedMonth: today.month,
        sequence: 1,
        progress: ProgramLessonProgress.planned,
      );

      final assignments = dailyHomeworkForSchedule(
        plans: [plan],
        date: today,
        timetableSlots: [slot],
        programLessons: [programLesson],
      );

      expect(assignments.single.timetableSlot, isNull);
      expect(assignments.single.programLesson, isNull);
    },
  );

  test('daily homework entry limit is two', () {
    expect(dailyHomeworkLimit, 2);
  });

  test('academic program months run from October through May', () {
    expect(academicProgramMonths, [10, 11, 12, 1, 2, 3, 4, 5]);
    for (final month in academicProgramMonths) {
      expect(isAcademicProgramMonth(month), isTrue);
    }
    for (final month in [6, 7, 8, 9]) {
      expect(isAcademicProgramMonth(month), isFalse);
    }
  });

  test('keeps annual-program link when a timetable slot is optional', () {
    final today = DateTime(2026, 11, 7);
    final plan = LessonPlan(
      id: 'without-slot',
      lessonDate: today,
      subject: 'Lecture',
      theme: 'Les sons',
      programLessonId: 'program-1',
      lessonPhases: const [
        LessonPhase(name: 'Devoir', learnerActivity: 'Relire la leçon.'),
      ],
    );
    final programLesson = ProgramLesson(
      id: 'program-1',
      disciplinaryField: 'Langues et communication',
      discipline: 'Français',
      subject: 'Lecture',
      theme: 'Les sons',
      title: 'Étude du son',
      plannedMonth: today.month,
      sequence: 1,
      progress: ProgramLessonProgress.planned,
    );

    final assignments = dailyHomeworkForSchedule(
      plans: [plan],
      date: today,
      timetableSlots: const [],
      programLessons: [programLesson],
    );

    expect(assignments.single.timetableSlot, isNull);
    expect(assignments.single.programLesson?.id, programLesson.id);
  });

  test('round-trips private homework attachment metadata', () {
    final plan = LessonPlan(
      id: 'attachment-plan',
      lessonDate: DateTime(2026, 11, 7),
      subject: 'Français',
      theme: 'Lecture',
      homeworkAttachmentPath: 'teacher/plan/devoir.pdf',
      homeworkAttachmentName: 'devoir.pdf',
      homeworkAttachmentMimeType: 'application/pdf',
    );

    final restored = LessonPlan.fromMap(plan.toMap());

    expect(restored.homeworkAttachmentPath, 'teacher/plan/devoir.pdf');
    expect(restored.homeworkAttachmentName, 'devoir.pdf');
    expect(restored.homeworkAttachmentMimeType, 'application/pdf');
  });

  test('orders scheduled homework by its timetable start time', () {
    final today = DateTime(2026, 11, 7);
    LessonPlan plan(String id, String slotId) => LessonPlan(
      id: id,
      lessonDate: today,
      subject: 'Lecture',
      theme: 'Les sons',
      timetableSlotId: slotId,
      lessonPhases: const [
        LessonPhase(name: 'Devoir', learnerActivity: 'Relire.'),
      ],
    );
    TimetableSlot slot(String id, String start) => TimetableSlot(
      id: id,
      dayOfWeek: today.weekday,
      startsAt: start,
      endsAt: '11:00:00',
      disciplinaryField: 'Langues et communication',
      discipline: 'Français',
      subject: 'Lecture',
    );

    final assignments = dailyHomeworkForSchedule(
      plans: [
        plan('later-plan', 'later-slot'),
        plan('earlier-plan', 'earlier-slot'),
      ],
      date: today,
      timetableSlots: [
        slot('later-slot', '10:00:00'),
        slot('earlier-slot', '08:00:00'),
      ],
      programLessons: const [],
    );

    expect(assignments.map((assignment) => assignment.item.plan.id), [
      'earlier-plan',
      'later-plan',
    ]);
  });

  test('keeps two entries for a slot instead of imposing a slot quota', () {
    final today = DateTime(2026, 11, 7);
    LessonPlan plan(String id) => LessonPlan(
      id: id,
      lessonDate: today,
      subject: 'Lecture',
      theme: 'Les sons',
      timetableSlotId: 'slot',
      lessonPhases: const [
        LessonPhase(name: 'Devoir', learnerActivity: 'Relire.'),
      ],
    );
    final slot = TimetableSlot(
      id: 'slot',
      dayOfWeek: today.weekday,
      startsAt: '08:00:00',
      endsAt: '08:45:00',
      disciplinaryField: 'Langues et communication',
      discipline: 'Français',
      subject: 'Lecture',
    );

    final assignments = dailyHomeworkForSchedule(
      plans: [plan('first'), plan('second')],
      date: today,
      timetableSlots: [slot],
      programLessons: const [],
    );

    expect(assignments, hasLength(2));
    expect(assignments.map((assignment) => assignment.timetableSlot?.id), [
      'slot',
      'slot',
    ]);
  });

  testWidgets('opens a page preview using saved homework fields only', (
    tester,
  ) async {
    final item = DailyHomeworkItem(
      plan: LessonPlan(
        id: 'saved-plan',
        lessonDate: DateTime(2026, 11, 7),
        subject: 'Français',
        theme: 'Conjugaison',
        title: 'Les verbes',
        lessonPhases: [],
      ),
      phase: const LessonPhase(
        name: 'Prolongement / transfert / devoir',
        learnerActivity: 'Faire les exercices déjà notés en classe.',
      ),
    );

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: DailyHomeworkPreviewCard(
            item: item,
            date: DateTime(2026, 11, 7),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Aperçu de la page'));
    await tester.pumpAndSettle();

    expect(find.text('Aperçu du devoir'), findsOneWidget);
    expect(find.text('DEVOIR DU JOUR'), findsOneWidget);
    expect(find.text('Les verbes'), findsOneWidget);
    expect(
      find.text('Faire les exercices déjà notés en classe.'),
      findsOneWidget,
    );
  });
}
