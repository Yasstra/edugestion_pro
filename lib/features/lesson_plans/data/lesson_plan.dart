import 'curriculum_schedule.dart';

class LessonPlan {
  const LessonPlan({
    required this.id,
    required this.lessonDate,
    required this.subject,
    required this.theme,
    this.title,
    this.disciplinaryField,
    this.discipline,
    this.programLessonId,
    this.timetableSlotId,
    this.objective,
    this.learningObjectives = const [],
    this.lessonPhases = const [],
    this.durationMinutes,
    this.techniques,
    this.materials,
    this.procedure,
    this.assessment,
    this.observations,
    this.phaseIntroduction,
    this.phaseDevelopment,
    this.phaseClosure,
    this.approvalStatus = 'draft',
    this.approvalComment,
    this.homeworkAttachmentPath,
    this.homeworkAttachmentName,
    this.homeworkAttachmentMimeType,
  });

  factory LessonPlan.fromMap(Map<String, dynamic> map) {
    return LessonPlan(
      id: map['id'] as String,
      lessonDate: DateTime.parse(map['lesson_date'] as String),
      subject: map['subject'] as String,
      theme: map['theme'] as String,
      title: map['title'] as String?,
      disciplinaryField: map['disciplinary_field'] as String?,
      discipline: map['discipline'] as String?,
      programLessonId: map['program_lesson_id'] as String?,
      timetableSlotId: map['timetable_slot_id'] as String?,
      objective: map['objective'] as String?,
      learningObjectives:
          (map['learning_objectives'] as List<dynamic>?)
              ?.whereType<String>()
              .toList() ??
          const [],
      lessonPhases:
          (map['lesson_phases'] as List<dynamic>?)
              ?.whereType<Map<String, dynamic>>()
              .map(LessonPhase.fromMap)
              .toList() ??
          const [],
      durationMinutes: map['duration_minutes'] as int?,
      techniques: map['techniques'] as String?,
      materials: map['materials'] as String?,
      procedure: map['procedure'] as String?,
      assessment: map['assessment'] as String?,
      observations: map['observations'] as String?,
      phaseIntroduction: map['phase_introduction'] as String?,
      phaseDevelopment: map['phase_development'] as String?,
      phaseClosure: map['phase_closure'] as String?,
      approvalStatus: map['approval_status'] as String? ?? 'draft',
      approvalComment: map['approval_comment'] as String?,
      homeworkAttachmentPath: map['homework_attachment_path'] as String?,
      homeworkAttachmentName: map['homework_attachment_name'] as String?,
      homeworkAttachmentMimeType:
          map['homework_attachment_mime_type'] as String?,
    );
  }

  final String id;
  final DateTime lessonDate;
  final String subject;
  final String theme;
  final String? title;
  final String? disciplinaryField;
  final String? discipline;
  final String? programLessonId;
  final String? timetableSlotId;
  final String? objective;
  final List<String> learningObjectives;
  final List<LessonPhase> lessonPhases;
  final int? durationMinutes;
  final String? techniques;
  final String? materials;
  final String? procedure;
  final String? assessment;
  final String? observations;
  final String? phaseIntroduction;
  final String? phaseDevelopment;
  final String? phaseClosure;
  final String approvalStatus;
  final String? approvalComment;
  final String? homeworkAttachmentPath;
  final String? homeworkAttachmentName;
  final String? homeworkAttachmentMimeType;

  Map<String, dynamic> toMap() => {
    'id': id,
    'lesson_date': lessonDate.toIso8601String().substring(0, 10),
    'subject': subject,
    'theme': theme,
    'title': title,
    'disciplinary_field': disciplinaryField,
    'discipline': discipline,
    'program_lesson_id': programLessonId,
    'timetable_slot_id': timetableSlotId,
    'objective': objective,
    'learning_objectives': learningObjectives,
    'lesson_phases': lessonPhases.map((phase) => phase.toMap()).toList(),
    'duration_minutes': durationMinutes,
    'techniques': techniques,
    'materials': materials,
    'procedure': procedure,
    'assessment': assessment,
    'observations': observations,
    'phase_introduction': phaseIntroduction,
    'phase_development': phaseDevelopment,
    'phase_closure': phaseClosure,
    'approval_status': approvalStatus,
    'approval_comment': approvalComment,
    'homework_attachment_path': homeworkAttachmentPath,
    'homework_attachment_name': homeworkAttachmentName,
    'homework_attachment_mime_type': homeworkAttachmentMimeType,
  };
}

class DailyHomeworkItem {
  const DailyHomeworkItem({required this.plan, required this.phase});

  final LessonPlan plan;
  final LessonPhase phase;
}

class ScheduledDailyHomework {
  const ScheduledDailyHomework({
    required this.item,
    this.timetableSlot,
    this.programLesson,
  });

  final DailyHomeworkItem item;
  final TimetableSlot? timetableSlot;
  final ProgramLesson? programLesson;
}

const dailyHomeworkLimit = 2;

List<DailyHomeworkItem> dailyHomeworkForDate(
  Iterable<LessonPlan> plans,
  DateTime date,
) {
  bool isSameDate(DateTime value) =>
      value.year == date.year &&
      value.month == date.month &&
      value.day == date.day;

  return [
    for (final plan in plans)
      if (isSameDate(plan.lessonDate))
        for (final phase in plan.lessonPhases)
          if (phase.name.toLowerCase().contains('devoir') &&
              (phase.teacherActivity.trim().isNotEmpty ||
                  phase.learnerActivity.trim().isNotEmpty))
            DailyHomeworkItem(plan: plan, phase: phase),
  ];
}

List<ScheduledDailyHomework> dailyHomeworkForSchedule({
  required Iterable<LessonPlan> plans,
  required DateTime date,
  required Iterable<TimetableSlot> timetableSlots,
  required Iterable<ProgramLesson> programLessons,
}) {
  final slotsById = {
    for (final slot in timetableSlots)
      if (slot.dayOfWeek == date.weekday) slot.id: slot,
  };
  final lessonsById = {for (final lesson in programLessons) lesson.id: lesson};
  final scheduled = dailyHomeworkForDate(plans, date).map((item) {
    final slot = slotsById[item.plan.timetableSlotId];
    return ScheduledDailyHomework(
      item: item,
      timetableSlot: slot,
      programLesson: lessonsById[item.plan.programLessonId],
    );
  }).toList();
  scheduled.sort((a, b) {
    final firstSlot = a.timetableSlot;
    final secondSlot = b.timetableSlot;
    if (firstSlot == null) return secondSlot == null ? 0 : 1;
    if (secondSlot == null) return -1;
    return firstSlot.startsAt.compareTo(secondSlot.startsAt);
  });
  return scheduled;
}

class LessonPhase {
  const LessonPhase({
    required this.name,
    this.step,
    this.teacherActivity = '',
    this.learnerActivity = '',
    this.observations = '',
  });

  factory LessonPhase.fromMap(Map<String, dynamic> map) => LessonPhase(
    name: map['name'] as String? ?? '',
    step: map['step'] as String?,
    teacherActivity: map['teacher_activity'] as String? ?? '',
    learnerActivity: map['learner_activity'] as String? ?? '',
    observations: map['observations'] as String? ?? '',
  );

  final String name;
  final String? step;
  final String teacherActivity;
  final String learnerActivity;
  final String observations;

  Map<String, dynamic> toMap() => {
    'name': name,
    'step': step,
    'teacher_activity': teacherActivity,
    'learner_activity': learnerActivity,
    'observations': observations,
  };
}
