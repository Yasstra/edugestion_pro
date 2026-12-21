import 'package:flutter_test/flutter_test.dart';
import 'package:gestion_classe_pro/features/lesson_plans/data/curriculum_schedule.dart';

void main() {
  test('program lesson preserves its curriculum and source reference', () {
    final lesson = ProgramLesson.fromMap({
      'id': 'lesson-1',
      'disciplinary_field': 'Langues et communication',
      'discipline': 'Français',
      'subject': 'Grammaire',
      'theme': 'La phrase',
      'title': 'La ponctuation',
      'planned_month': 10,
      'sequence': 2,
      'progress_status': 'planned',
      'progress_completed_on': null,
      'source_document': 'Répartitions mensuelles nouveau.pdf',
      'source_page': 8,
    });

    expect(lesson.discipline, 'Français');
    expect(lesson.subject, 'Grammaire');
    expect(lesson.plannedMonth, 10);
    expect(lesson.sourcePage, 8);
  });

  test('timetable slot presents a readable day and time label', () {
    final slot = TimetableSlot.fromMap({
      'id': 'slot-1',
      'day_of_week': 2,
      'starts_at': '08:00',
      'ends_at': '08:45',
      'disciplinary_field': 'Langues et communication',
      'discipline': 'Français',
      'subject': 'Grammaire',
    });

    expect(slot.displayLabel, 'Mardi 08:00–08:45 · Grammaire');
  });

  test('groups timetable sessions by day and sorts each day by start time', () {
    const first = TimetableSlot(
      id: 'later',
      dayOfWeek: 2,
      startsAt: '10:00:00',
      endsAt: '10:45:00',
      disciplinaryField: 'Langues et communication',
      discipline: 'Français',
      subject: 'Grammaire',
    );
    const second = TimetableSlot(
      id: 'earlier',
      dayOfWeek: 2,
      startsAt: '08:00:00',
      endsAt: '08:45:00',
      disciplinaryField: 'Langues et communication',
      discipline: 'Français',
      subject: 'Lecture',
    );
    const otherDay = TimetableSlot(
      id: 'monday',
      dayOfWeek: 1,
      startsAt: '09:00:00',
      endsAt: '09:45:00',
      disciplinaryField: 'Mathématiques, sciences et technologie',
      discipline: 'Mathématiques',
      subject: 'Arithmétique',
    );

    final grouped = groupTimetableSlotsByDay([first, otherDay, second]);

    expect(grouped.keys, [1, 2, 3, 4, 5, 6]);
    expect(grouped[1]!.map((slot) => slot.id), ['monday']);
    expect(grouped[2]!.map((slot) => slot.id), ['earlier', 'later']);
    expect(grouped[6], isEmpty);
  });

  test('program progress statuses use stable database values', () {
    expect(
      ProgramLessonProgress.values
          .map(
            (status) =>
                ProgramLessonProgress.fromDatabase(status.databaseValue),
          )
          .toList(),
      ProgramLessonProgress.values,
    );
  });

  test(
    'schedule suggestion skips completed lessons and matches the subject',
    () {
      const slot = TimetableSlot(
        id: 'slot-1',
        dayOfWeek: 1,
        startsAt: '08:00',
        endsAt: '08:45',
        disciplinaryField: 'Langues et communication',
        discipline: 'Français',
        subject: 'Lecture',
      );

      ProgramLesson lesson(String id, ProgramLessonProgress progress) =>
          ProgramLesson(
            id: id,
            disciplinaryField: 'Langues et communication',
            discipline: 'Français',
            subject: 'Lecture',
            theme: 'Les sons',
            title: 'Étude du son',
            plannedMonth: 10,
            sequence: 1,
            progress: progress,
          );

      final suggested = suggestProgramLessonForSlot([
        lesson('done', ProgramLessonProgress.completed),
        lesson('next', ProgramLessonProgress.planned),
      ], slot);

      expect(suggested?.id, 'next');
    },
  );
}
