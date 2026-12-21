enum ProgramLessonProgress {
  planned('planned', 'À faire'),
  inProgress('in_progress', 'En cours'),
  completed('completed', 'Faite'),
  postponed('postponed', 'Reportée');

  const ProgramLessonProgress(this.databaseValue, this.label);

  final String databaseValue;
  final String label;

  static ProgramLessonProgress fromDatabase(String value) =>
      ProgramLessonProgress.values.firstWhere(
        (status) => status.databaseValue == value,
        orElse: () =>
            throw FormatException('Statut de progression inconnu : $value'),
      );
}

const academicProgramMonths = [10, 11, 12, 1, 2, 3, 4, 5];

bool isAcademicProgramMonth(int month) => academicProgramMonths.contains(month);

class ProgramLesson {
  const ProgramLesson({
    required this.id,
    required this.disciplinaryField,
    required this.discipline,
    required this.subject,
    required this.theme,
    required this.title,
    required this.plannedMonth,
    required this.sequence,
    required this.progress,
    this.completedOn,
    this.sourceDocument,
    this.sourcePage,
  });

  factory ProgramLesson.fromMap(Map<String, dynamic> map) => ProgramLesson(
    id: map['id'] as String,
    disciplinaryField: map['disciplinary_field'] as String,
    discipline: map['discipline'] as String,
    subject: map['subject'] as String,
    theme: map['theme'] as String,
    title: map['title'] as String,
    plannedMonth: map['planned_month'] as int,
    sequence: map['sequence'] as int? ?? 1,
    progress: ProgramLessonProgress.fromDatabase(
      map['progress_status'] as String,
    ),
    completedOn: map['progress_completed_on'] == null
        ? null
        : DateTime.parse(map['progress_completed_on'] as String),
    sourceDocument: map['source_document'] as String?,
    sourcePage: map['source_page'] as int?,
  );

  final String id;
  final String disciplinaryField;
  final String discipline;
  final String subject;
  final String theme;
  final String title;
  final int plannedMonth;
  final int sequence;
  final ProgramLessonProgress progress;
  final DateTime? completedOn;
  final String? sourceDocument;
  final int? sourcePage;
}

ProgramLesson? suggestProgramLessonForSlot(
  Iterable<ProgramLesson> lessons,
  TimetableSlot slot,
) {
  for (final lesson in lessons) {
    if (lesson.progress != ProgramLessonProgress.completed &&
        lesson.disciplinaryField == slot.disciplinaryField &&
        lesson.discipline == slot.discipline &&
        lesson.subject == slot.subject) {
      return lesson;
    }
  }
  return null;
}

class TimetableSlot {
  const TimetableSlot({
    required this.id,
    required this.dayOfWeek,
    required this.startsAt,
    required this.endsAt,
    required this.disciplinaryField,
    required this.discipline,
    required this.subject,
    this.sourceDocument,
    this.sourcePage,
  });

  factory TimetableSlot.fromMap(Map<String, dynamic> map) => TimetableSlot(
    id: map['id'] as String,
    dayOfWeek: map['day_of_week'] as int,
    startsAt: map['starts_at'] as String,
    endsAt: map['ends_at'] as String,
    disciplinaryField: map['disciplinary_field'] as String,
    discipline: map['discipline'] as String,
    subject: map['subject'] as String,
    sourceDocument: map['source_document'] as String?,
    sourcePage: map['source_page'] as int?,
  );

  final String id;
  final int dayOfWeek;
  final String startsAt;
  final String endsAt;
  final String disciplinaryField;
  final String discipline;
  final String subject;
  final String? sourceDocument;
  final int? sourcePage;

  String get displayStartsAt => _displayTime(startsAt);

  String get displayEndsAt => _displayTime(endsAt);

  String get displayLabel {
    const days = {
      1: 'Lundi',
      2: 'Mardi',
      3: 'Mercredi',
      4: 'Jeudi',
      5: 'Vendredi',
      6: 'Samedi',
    };
    return '${days[dayOfWeek] ?? 'Jour'} $displayStartsAt–$displayEndsAt · $subject';
  }
}

Map<int, List<TimetableSlot>> groupTimetableSlotsByDay(
  Iterable<TimetableSlot> slots,
) {
  final grouped = {
    for (var day = DateTime.monday; day <= DateTime.saturday; day++)
      day: <TimetableSlot>[],
  };
  for (final slot in slots) {
    grouped[slot.dayOfWeek]?.add(slot);
  }
  for (final daySlots in grouped.values) {
    daySlots.sort((a, b) => a.startsAt.compareTo(b.startsAt));
  }
  return grouped;
}

String _displayTime(String value) =>
    value.length >= 5 ? value.substring(0, 5) : value;
