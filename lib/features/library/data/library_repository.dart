import 'package:supabase_flutter/supabase_flutter.dart';

import '../../workspace/data/workspace_repository.dart';

class LibraryRepository {
  const LibraryRepository();

  Future<List<Map<String, dynamic>>> fetchResources() async {
    final workspace = await WorkspaceRepository().fetchActiveWorkspace();
    final response = await Supabase.instance.client
        .from('resources')
        .select(
          'id, title, resource_type, file_url, subject, tags, '
          'disciplinary_field, discipline, theme, lesson_title, '
          'program_lesson_id, class_id, grade_level, created_at',
        )
        .or('class_id.is.null,class_id.eq.${workspace.classId}')
        .order('created_at', ascending: false);
    return (response as List)
        .map((row) => row as Map<String, dynamic>)
        .toList();
  }

  Future<void> createResource({
    required String title,
    required String type,
    required String disciplinaryField,
    required String subject,
    required String discipline,
    required String gradeLevel,
    String? theme,
    String? lessonTitle,
    String? programLessonId,
    String? fileUrl,
    String? tags,
  }) async {
    final client = Supabase.instance.client;
    final userId = client.auth.currentUser?.id;
    if (userId == null) throw StateError('Aucun utilisateur connecté.');
    final workspace = await WorkspaceRepository().fetchActiveWorkspace();
    await client.from('resources').insert({
      'teacher_id': userId,
      'class_id': workspace.classId,
      'grade_level': gradeLevel,
      'title': title,
      'resource_type': type,
      'file_url': fileUrl?.isEmpty == true ? null : fileUrl,
      'disciplinary_field': disciplinaryField,
      'subject': subject,
      'discipline': discipline.isEmpty ? null : discipline,
      'theme': theme?.isEmpty == true ? null : theme,
      'lesson_title': lessonTitle?.isEmpty == true ? null : lessonTitle,
      'program_lesson_id': programLessonId,
      'tags': tags?.isEmpty == true ? null : tags,
    });
  }

  Future<void> deleteResource(String id) async {
    await Supabase.instance.client.from('resources').delete().eq('id', id);
  }
}
