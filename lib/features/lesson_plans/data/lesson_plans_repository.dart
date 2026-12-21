import 'dart:typed_data';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/supabase/supabase_config.dart';
import '../../../core/offline/offline_store.dart';
import '../../workspace/data/workspace_repository.dart';
import 'curriculum_schedule.dart';
import 'lesson_plan.dart';

class LessonPlanSaveResult {
  const LessonPlanSaveResult({required this.id, required this.synced});

  final String id;
  final bool synced;
}

class LessonPlansRepository {
  final SupabaseClient _client;

  LessonPlansRepository({SupabaseClient? client})
      : _client = client ?? Supabase.instance.client;

  Future<List<LessonPlan>> fetchPlans({
    String? classId,
    int? limit,
    int? offset,
  }) async {
    if (!SupabaseConfig.isConfigured) return const [];
    final userId = _client.auth.currentUser?.id;
    if (userId == null) return const [];
    try {
      List<dynamic> response;
      try {
        response = await _fetchPlanRows(
          _client,
          userId,
          includeHomeworkAttachments: true,
        );
      } on PostgrestException catch (error) {
        if (!error.message.contains('homework_attachment')) rethrow;
        response = await _fetchPlanRows(_client, userId);
      }
      final rows = {
        for (final row in response)
          (row as Map<String, dynamic>)['id'] as String:
              Map<String, dynamic>.from(row),
      };
      for (final operation in await OfflineStore.instance.pendingOperations(
        table: 'lesson_plans',
      )) {
        if (operation['operation'] == 'delete') {
          final filters = operation['filters'] as Map<String, dynamic>;
          final id = filters['id'];
          if (id is String) rows.remove(id);
        } else if (operation['operation'] == 'upsert' ||
            operation['operation'] == 'update') {
          final payload = operation['payload'] as Map<String, dynamic>;
          if (payload['teacher_id'] == userId) {
            final id = payload['id'] as String;
            rows[id] = {
              if (rows[id] != null) ...rows[id]!,
              ...payload,
            };
          }
        }
      }
      final plans = rows.values.map(LessonPlan.fromMap).toList();
      await OfflineStore.instance.writeJson(
        'lesson_plans_$userId',
        plans.map((plan) => plan.toMap()).toList(),
      );
      return plans;
    } on PostgrestException {
      rethrow;
    } catch (_) {
      final cached =
          await OfflineStore.instance.readJson('lesson_plans_$userId')
              as List<dynamic>?;
      if (cached == null) return const [];
      final deletedIds = {
        for (final operation in await OfflineStore.instance.pendingOperations(
          table: 'lesson_plans',
        ))
          if (operation['operation'] == 'delete')
            (operation['filters'] as Map<String, dynamic>)['id'],
      };
      final plans = cached
          .map((row) => LessonPlan.fromMap(row as Map<String, dynamic>))
          .where((plan) => !deletedIds.contains(plan.id))
          .toList();
      await OfflineStore.instance.writeJson(
        'lesson_plans_$userId',
        plans.map((plan) => plan.toMap()).toList(),
      );
      return plans;
    }
  }

  Future<bool> isSchoolAdmin() async {
    if (!SupabaseConfig.isConfigured) return false;
    final userId = _client.auth.currentUser?.id;
    if (userId == null) return false;
    final profile = await _client
        .from('profiles')
        .select('role')
        .eq('id', userId)
        .maybeSingle();
    return profile?['role'] == 'admin';
  }

  Future<List<Map<String, dynamic>>> fetchSubmittedPlans() async {
    final response = await Supabase.instance.client
        .from('lesson_plans')
        .select(
          'id, lesson_date, subject, theme, discipline, objective, '
          'duration_minutes, techniques, materials, procedure, assessment, '
          'observations, phase_introduction, phase_development, phase_closure, '
          'approval_status, approval_comment, title, disciplinary_field, '
          'learning_objectives, lesson_phases, program_lesson_id, '
          'timetable_slot_id, submitted_at, teacher_id, class_id, '
          'teacher:profiles!lesson_plans_teacher_id_fkey(first_name,last_name), '
          'school_class:classes!lesson_plans_class_id_fkey(name,level)',
        )
        .eq('approval_status', 'submitted')
        .order('submitted_at');
    return (response as List)
        .map((row) => Map<String, dynamic>.from(row as Map))
        .toList();
  }

  Future<LessonPlanSaveResult> createPlan({
    required String subject,
    required String disciplinaryField,
    required String theme,
    required String title,
    required String discipline,
    required DateTime lessonDate,
    required String objective,
    required List<String> learningObjectives,
    required List<Map<String, dynamic>> lessonPhases,
    required String duration,
    required String techniques,
    required String materials,
    required String procedure,
    required String assessment,
    required String observations,
    required String phaseIntroduction,
    required String phaseDevelopment,
    required String phaseClosure,
    required List<String> resourceIds,
    String? programLessonId,
    String? timetableSlotId,
    Uint8List? homeworkAttachmentBytes,
    String? homeworkAttachmentName,
    String? homeworkAttachmentMimeType,
    String? id,
    bool resetApproval = false,
  }) async {
    final userId = _client.auth.currentUser?.id;
    if (userId == null) throw StateError('Aucun utilisateur connecté.');
    final workspace = await WorkspaceRepository().fetchActiveWorkspace();
    final planId = id ?? OfflineStore.instance.newLocalId();
    String? attachmentPath;
    if (homeworkAttachmentBytes != null) {
      if (homeworkAttachmentName == null ||
          homeworkAttachmentMimeType == null) {
        throw ArgumentError(
          'Le nom et le type du fichier joint sont obligatoires.',
        );
      }
      final safeName = homeworkAttachmentName.replaceAll(
        RegExp(r'[^A-Za-z0-9._-]'),
        '_',
      );
      attachmentPath = '$userId/$planId/$safeName';
      await _client.storage
          .from('daily-homework')
          .uploadBinary(
            attachmentPath,
            homeworkAttachmentBytes,
            fileOptions: FileOptions(
              contentType: homeworkAttachmentMimeType,
              upsert: false,
            ),
          );
    }
    final payload = {
      'id': planId,
      'class_id': workspace.classId,
      'teacher_id': userId,
      'lesson_date': lessonDate.toIso8601String().substring(0, 10),
      'program_lesson_id': programLessonId,
      'timetable_slot_id': timetableSlotId,
      'subject': subject,
      'disciplinary_field': disciplinaryField.isEmpty
          ? null
          : disciplinaryField,
      'theme': theme,
      'title': title.isEmpty ? theme : title,
      'discipline': discipline.isEmpty ? null : discipline,
      'objective': objective.isEmpty ? null : objective,
      'learning_objectives': learningObjectives,
      'lesson_phases': lessonPhases,
      'duration_minutes': int.tryParse(duration),
      'techniques': techniques.isEmpty ? null : techniques,
      'materials': materials.isEmpty ? null : materials,
      'procedure': procedure.isEmpty ? null : procedure,
      'assessment': assessment.isEmpty ? null : assessment,
      'observations': observations.isEmpty ? null : observations,
      'phase_introduction': phaseIntroduction.isEmpty
          ? null
          : phaseIntroduction,
      'phase_development': phaseDevelopment.isEmpty ? null : phaseDevelopment,
      'phase_closure': phaseClosure.isEmpty ? null : phaseClosure,
    };
    if (attachmentPath != null) {
      payload.addAll({
        'homework_attachment_path': attachmentPath,
        'homework_attachment_name': homeworkAttachmentName,
        'homework_attachment_mime_type': homeworkAttachmentMimeType,
      });
    }
    if (id != null && resetApproval) {
      payload['approval_status'] = 'draft';
    }
    if (id == null) {
      try {
        await _client.from('lesson_plans').insert(payload);
        await OfflineStore.instance.acknowledgeConflicts(
          'lesson_plans',
          onConflict: 'id',
          keys: [
            {'id': planId},
          ],
        );
      } on PostgrestException catch (error) {
        if (attachmentPath != null) {
          await _client.storage.from('daily-homework').remove([attachmentPath]);
          if (error.message.contains('homework_attachment')) {
            throw StateError(
              'Appliquez la migration 016_daily_homework_attachments.sql '
              'dans Supabase avant de joindre un fichier.',
            );
          }
        }
        rethrow;
      } catch (_) {
        if (attachmentPath != null) {
          await _client.storage.from('daily-homework').remove([attachmentPath]);
          throw StateError(
            'Le devoir avec pièce jointe nécessite une connexion active. '
            'Aucun devoir n’a été enregistré.',
          );
        }
        await OfflineStore.instance.enqueueUpsert(
          'lesson_plans',
          payload,
          onConflict: 'id',
        );
        await _cachePlan(userId, planId, payload);
        return LessonPlanSaveResult(id: planId, synced: false);
      }
    } else {
      try {
        await _client.from('lesson_plans').update(payload).eq('id', id);
        await OfflineStore.instance.acknowledgeUpdate('lesson_plans', id);
      } on PostgrestException catch (error) {
        if (attachmentPath != null) {
          await _client.storage.from('daily-homework').remove([attachmentPath]);
          if (error.message.contains('homework_attachment')) {
            throw StateError(
              'Appliquez la migration 016_daily_homework_attachments.sql '
              'dans Supabase avant de joindre un fichier.',
            );
          }
        }
        rethrow;
      } catch (_) {
        if (attachmentPath != null) {
          await _client.storage.from('daily-homework').remove([attachmentPath]);
          throw StateError(
            'Le devoir avec pièce jointe nécessite une connexion active. '
            'Aucun devoir n’a été enregistré.',
          );
        }
        await OfflineStore.instance.enqueueUpdate(
          'lesson_plans',
          id: id,
          payload: payload,
        );
        await _cachePlan(userId, planId, payload);
        return LessonPlanSaveResult(id: planId, synced: false);
      }
    }
    await _replacePlanResources(
      planId: planId,
      teacherId: userId,
      resourceIds: resourceIds,
    );
    await _cachePlan(userId, planId, payload);
    return LessonPlanSaveResult(id: planId, synced: true);
  }

  Future<List<dynamic>> _fetchPlanRows(
    SupabaseClient client,
    String userId, {
    bool includeHomeworkAttachments = false,
  }) async {
    final fields = [
      'id, lesson_date, subject, theme, discipline, objective, '
          'duration_minutes, techniques, materials, procedure, assessment, '
          'observations, phase_introduction, phase_development, '
          'phase_closure, approval_status, approval_comment, title, '
          'disciplinary_field, learning_objectives, lesson_phases, '
          'program_lesson_id, timetable_slot_id, submitted_at',
      if (includeHomeworkAttachments)
        'homework_attachment_path, homework_attachment_name, '
            'homework_attachment_mime_type',
    ].join(', ');
    final response = await client
        .from('lesson_plans')
        .select(fields)
        .eq('teacher_id', userId)
        .order('lesson_date', ascending: false);
    return response as List<dynamic>;
  }

  Future<void> _cachePlan(
    String userId,
    String planId,
    Map<String, dynamic> payload,
  ) async {
    final key = 'lesson_plans_$userId';
    final cached =
        await OfflineStore.instance.readJson(key) as List<dynamic>? ?? [];
    final plans = <Map<String, dynamic>>[
      for (final item in cached)
        if ((item as Map<String, dynamic>)['id'] != planId)
          Map<String, dynamic>.from(item),
    ];
    final current = cached.cast<Map<String, dynamic>>().where(
      (item) => item['id'] == planId,
    );
    plans.add({...?current.firstOrNull, ...payload});
    await OfflineStore.instance.writeJson(key, plans);
  }

  Future<List<Map<String, dynamic>>> fetchLibraryResources({
    required String subject,
    required String disciplinaryField,
    required String discipline,
    String? theme,
    String? lessonTitle,
    String? programLessonId,
  }) async {
    final workspace = await WorkspaceRepository().fetchActiveWorkspace();
    final response = await Supabase.instance.client
        .from('resources')
        .select(
          'id, title, resource_type, file_url, subject, tags, '
          'disciplinary_field, discipline, class_id, theme, lesson_title, '
          'program_lesson_id',
        )
        .or('class_id.is.null,class_id.eq.${workspace.classId}')
        .order('title');
    return (response as List).map((row) => row as Map<String, dynamic>).where((
      resource,
    ) {
      final resourceSubject = resource['subject'] as String?;
      final resourceField = resource['disciplinary_field'] as String?;
      final resourceDiscipline = resource['discipline'] as String?;
      final resourceTheme = resource['theme'] as String?;
      final resourceLessonTitle = resource['lesson_title'] as String?;
      final resourceProgramLessonId = resource['program_lesson_id'] as String?;
      return (resourceSubject == null || resourceSubject == subject) &&
          (resourceField == null || resourceField == disciplinaryField) &&
          (resourceDiscipline == null || resourceDiscipline == discipline) &&
          (resourceTheme == null || theme == null || resourceTheme == theme) &&
          (resourceLessonTitle == null ||
              lessonTitle == null ||
              resourceLessonTitle == lessonTitle) &&
          (resourceProgramLessonId == null ||
              (programLessonId != null &&
                  resourceProgramLessonId == programLessonId));
    }).toList();
  }

  Future<List<ProgramLesson>> fetchProgramLessons({
    required DateTime date,
  }) async {
    if (!isAcademicProgramMonth(date.month)) return const [];
    final workspace = await WorkspaceRepository().fetchActiveWorkspace();
    final schoolYearId = workspace.schoolYearId;
    if (schoolYearId == null) return const [];
    final response = await Supabase.instance.client
        .from('program_lessons')
        .select(
          'id, disciplinary_field, discipline, subject, theme, title, '
          'planned_month, sequence, source_document, source_page, '
          'progress_status, progress_completed_on',
        )
        .eq('class_id', workspace.classId)
        .eq('school_year_id', schoolYearId)
        .eq('planned_month', date.month)
        .order('sequence')
        .order('subject')
        .order('title');
    return (response as List)
        .map((row) => ProgramLesson.fromMap(row as Map<String, dynamic>))
        .toList();
  }

  Future<List<TimetableSlot>> fetchTimetableSlots({
    required DateTime date,
  }) async {
    final workspace = await WorkspaceRepository().fetchActiveWorkspace();
    final schoolYearId = workspace.schoolYearId;
    if (schoolYearId == null) return const [];
    final response = await Supabase.instance.client
        .from('class_timetable_slots')
        .select(
          'id, day_of_week, starts_at, ends_at, disciplinary_field, '
          'discipline, subject',
        )
        .eq('class_id', workspace.classId)
        .eq('school_year_id', schoolYearId)
        .eq('day_of_week', date.weekday)
        .eq('is_active', true)
        .order('starts_at');
    return (response as List)
        .map((row) => TimetableSlot.fromMap(row as Map<String, dynamic>))
        .toList();
  }

  Future<void> _replacePlanResources({
    required String planId,
    required String teacherId,
    required List<String> resourceIds,
  }) async {
    final client = Supabase.instance.client;
    await client
        .from('lesson_plan_resources')
        .delete()
        .eq('lesson_plan_id', planId);
    if (resourceIds.isEmpty) return;
    await client
        .from('lesson_plan_resources')
        .insert(
          resourceIds
              .map(
                (resourceId) => {
                  'lesson_plan_id': planId,
                  'resource_id': resourceId,
                  'teacher_id': teacherId,
                  'relation_type': 'support',
                },
              )
              .toList(),
        );
  }

  Future<List<String>> fetchPlanResourceIds(String planId) async {
    final response = await _client
        .from('lesson_plan_resources')
        .select('resource_id')
        .eq('lesson_plan_id', planId);
    return (response as List)
        .map((row) => (row as Map<String, dynamic>)['resource_id'] as String)
        .toList();
  }

  Future<List<Map<String, dynamic>>> fetchPlanResources(String planId) async {
    final resourceIds = await fetchPlanResourceIds(planId);
    if (resourceIds.isEmpty) return const [];
    final response = await _client
        .from('resources')
        .select(
          'id, title, resource_type, file_url, subject, tags, '
          'disciplinary_field, discipline, class_id, theme, lesson_title, '
          'program_lesson_id',
        )
        .inFilter('id', resourceIds);
    return (response as List)
        .map((row) => row as Map<String, dynamic>)
        .toList();
  }

  Future<bool> deletePlan(String id) async {
    final userId = _client.auth.currentUser?.id;
    if (userId == null) throw StateError('Aucun utilisateur connecté.');

    var synced = true;
    Map<String, dynamic>? deleted;
    try {
      deleted = await _client
          .from('lesson_plans')
          .delete()
          .eq('id', id)
          .select('id')
          .maybeSingle();
    } on PostgrestException {
      rethrow;
    } catch (_) {
      await OfflineStore.instance.enqueueDelete(
        'lesson_plans',
        filters: {'id': id},
      );
      synced = false;
    }
    if (synced && deleted == null) {
      throw StateError(
        'La fiche est introuvable ou votre compte n’est pas autorisé à la supprimer.',
      );
    }

    final key = 'lesson_plans_$userId';
    final cached =
        await OfflineStore.instance.readJson(key) as List<dynamic>? ?? [];
    await OfflineStore.instance.writeJson(
      key,
      cached.where((row) => (row as Map<String, dynamic>)['id'] != id).toList(),
    );
    return synced;
  }

  Future<void> submitForApproval(String id) async {
    final submitted = await _client
        .from('lesson_plans')
        .update({
          'approval_status': 'submitted',
          'submitted_at': DateTime.now().toIso8601String(),
          'approval_comment': null,
        })
        .eq('id', id)
        .select('id')
        .maybeSingle();
    if (submitted == null) {
      throw StateError('La fiche n’a pas pu être envoyée au directeur.');
    }
  }

  Future<void> reviewPlan({
    required String id,
    required String status,
    String? comment,
  }) async {
    if (status != 'approved' && status != 'changes_requested') {
      throw ArgumentError.value(status, 'status', 'Statut de revue invalide.');
    }
    final userId = _client.auth.currentUser?.id;
    if (userId == null) throw StateError('Aucun utilisateur connecté.');
    final reviewed = await _client
        .from('lesson_plans')
        .update({
          'approval_status': status,
          'approval_comment': comment,
          'reviewed_at': DateTime.now().toIso8601String(),
          'reviewed_by': userId,
        })
        .eq('id', id)
        .eq('approval_status', 'submitted')
        .select('id')
        .maybeSingle();
    if (reviewed == null) {
      throw StateError(
        'Cette fiche a déjà été traitée ou n’est plus disponible.',
      );
    }
  }
}
