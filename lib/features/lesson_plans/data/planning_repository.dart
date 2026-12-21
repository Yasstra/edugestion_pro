import 'package:supabase_flutter/supabase_flutter.dart';

import 'curriculum_schedule.dart';
import '../../workspace/data/active_workspace.dart';
import '../../workspace/data/workspace_repository.dart';

class PlanningRepository {
  const PlanningRepository();

  Future<ActiveWorkspace> _workspace() =>
      WorkspaceRepository().fetchActiveWorkspace();

  Future<List<Map<String, dynamic>>> fetchProgramLessons() async {
    final workspace = await _workspace();
    if (workspace.schoolYearId == null) return const [];
    final response = await Supabase.instance.client
        .from('program_lessons')
        .select(
          'id, disciplinary_field, discipline, subject, theme, title, '
          'planned_month, sequence, source_document, source_page, '
          'progress_status, progress_completed_on',
        )
        .eq('class_id', workspace.classId)
        .eq('school_year_id', workspace.schoolYearId!)
        .order('planned_month')
        .order('sequence');
    return (response as List)
        .map((row) => row as Map<String, dynamic>)
        .toList();
  }

  Future<List<Map<String, dynamic>>> fetchTimetableSlots() async {
    final workspace = await _workspace();
    if (workspace.schoolYearId == null) return const [];
    final response = await Supabase.instance.client
        .from('class_timetable_slots')
        .select(
          'id, day_of_week, starts_at, ends_at, disciplinary_field, '
          'discipline, subject, source_document, source_page, is_active',
        )
        .eq('class_id', workspace.classId)
        .eq('school_year_id', workspace.schoolYearId!)
        .eq('is_active', true)
        .order('day_of_week')
        .order('starts_at');
    return (response as List)
        .map((row) => row as Map<String, dynamic>)
        .toList();
  }

  Future<void> saveProgramLesson({
    String? id,
    required String field,
    required String discipline,
    required String subject,
    required String theme,
    required String title,
    required int month,
    required int sequence,
    required String sourceDocument,
    required String sourcePage,
  }) async {
    if (!isAcademicProgramMonth(month)) {
      throw ArgumentError.value(
        month,
        'month',
        'Le programme annuel doit être planifié entre octobre et mai.',
      );
    }
    final workspace = await _workspace();
    final schoolYearId = workspace.schoolYearId;
    if (schoolYearId == null) {
      throw StateError('Aucune année scolaire active pour cette classe.');
    }
    final userId = Supabase.instance.client.auth.currentUser?.id;
    if (userId == null) throw StateError('Aucun utilisateur connecté.');
    final payload = {
      'class_id': workspace.classId,
      'school_year_id': schoolYearId,
      'teacher_id': userId,
      'disciplinary_field': field,
      'discipline': discipline,
      'subject': subject,
      'theme': theme,
      'title': title,
      'planned_month': month,
      'sequence': sequence,
      'source_document': sourceDocument.isEmpty ? null : sourceDocument,
      'source_page': int.tryParse(sourcePage),
    };
    final table = Supabase.instance.client.from('program_lessons');
    if (id == null) {
      await table.insert(payload);
    } else {
      await table.update(payload).eq('id', id);
    }
  }

  Future<void> saveTimetableSlot({
    String? id,
    required int dayOfWeek,
    required String startsAt,
    required String endsAt,
    required String field,
    required String discipline,
    required String subject,
    required String sourceDocument,
    required String sourcePage,
  }) async {
    final validTime = RegExp(r'^(?:[01]\d|2[0-3]):[0-5]\d$');
    if (dayOfWeek < 1 || dayOfWeek > 5 ||
        !validTime.hasMatch(startsAt) || !validTime.hasMatch(endsAt)) {
      throw ArgumentError('Choisissez un jour du lundi au vendredi et des heures valides.');
    }
    int minutes(String value) {
      final parts = value.split(':');
      return int.parse(parts[0]) * 60 + int.parse(parts[1]);
    }
    final start = minutes(startsAt);
    final end = minutes(endsAt);
    final inSchoolPeriod =
        (start >= 450 && end <= 720) || (start >= 900 && end <= 1020);
    if (start >= end || !inSchoolPeriod) {
      throw ArgumentError('Le créneau doit être le matin (07:30–12:00) ou le soir (15:00–17:00).');
    }
    final workspace = await _workspace();
    final schoolYearId = workspace.schoolYearId;
    if (schoolYearId == null) {
      throw StateError('Aucune année scolaire active pour cette classe.');
    }
    final userId = Supabase.instance.client.auth.currentUser?.id;
    if (userId == null) throw StateError('Aucun utilisateur connecté.');
    final payload = {
      'class_id': workspace.classId,
      'school_year_id': schoolYearId,
      'teacher_id': userId,
      'day_of_week': dayOfWeek,
      'starts_at': startsAt,
      'ends_at': endsAt,
      'disciplinary_field': field,
      'discipline': discipline,
      'subject': subject,
      'source_document': sourceDocument.isEmpty ? null : sourceDocument,
      'source_page': int.tryParse(sourcePage),
    };
    final table = Supabase.instance.client.from('class_timetable_slots');
    if (id == null) {
      await table.insert(payload);
    } else {
      await table.update(payload).eq('id', id);
    }
  }

  Future<void> deleteProgramLesson(String id) async {
    await Supabase.instance.client
        .from('program_lessons')
        .delete()
        .eq('id', id);
  }

  Future<void> updateProgramLessonProgress({
    required String id,
    required ProgramLessonProgress progress,
  }) async {
    final payload = {
      'progress_status': progress.databaseValue,
      'progress_completed_on': progress == ProgramLessonProgress.completed
          ? DateTime.now().toIso8601String().substring(0, 10)
          : null,
    };
    await Supabase.instance.client
        .from('program_lessons')
        .update(payload)
        .eq('id', id);
  }

  Future<void> deleteTimetableSlot(String id) async {
    await Supabase.instance.client
        .from('class_timetable_slots')
        .delete()
        .eq('id', id);
  }
}
