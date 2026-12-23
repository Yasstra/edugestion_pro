import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/supabase/supabase_config.dart';
import '../../../core/offline/offline_store.dart';
import 'active_workspace.dart';

class WorkspaceRepository {
  final SupabaseClient _client;

  WorkspaceRepository({SupabaseClient? client})
      : _client = client ?? Supabase.instance.client;

  Future<ActiveWorkspace> fetchActiveWorkspace() async {
    if (!SupabaseConfig.isConfigured) {
      throw StateError('Supabase n’est pas configuré.');
    }
    final userId = _client.auth.currentUser?.id;
    if (userId == null) throw StateError('Aucun utilisateur connecté.');

    final workspaces = await fetchAvailableWorkspaces();
    if (workspaces.isEmpty) {
      throw StateError('Aucune classe active configurée.');
    }

    final selectedId =
        await OfflineStore.instance.readJson(_selectionKey(userId)) as String?;
    final workspace = workspaces.firstWhere(
      (item) => item.classId == selectedId,
      orElse: () => workspaces.first,
    );
    await _persistSelection(userId, workspace);
    return workspace;
  }

  Future<List<ActiveWorkspace>> fetchAvailableWorkspaces() async {
    if (!SupabaseConfig.isConfigured) {
      throw StateError('Supabase n’est pas configuré.');
    }
    final userId = _client.auth.currentUser?.id;
    if (userId == null) throw StateError('Aucun utilisateur connecté.');

    try {
      final rows = await _client
          .from('classes')
          .select(
            'id, name, level, school_year_id, schools(id, name, address, phone, city, director_name), school_years(label), '
            'profiles(first_name, last_name)',
          )
          .eq('teacher_id', userId)
          .order('created_at');
      final workspaces = (rows as List)
          .map((row) => _workspaceFromRow(row as Map<String, dynamic>))
          .toList();
      await OfflineStore.instance.writeJson(
        _workspacesKey(userId),
        workspaces.map((item) => item.toMap()).toList(),
      );
      return workspaces;
    } on PostgrestException {
      rethrow;
    } catch (_) {
      final cached = await OfflineStore.instance.readJson(
        _workspacesKey(userId),
      );
      if (cached == null) {
        final legacy = await OfflineStore.instance.readJson('active_workspace');
        if (legacy == null) rethrow;
        return [ActiveWorkspace.fromMap(legacy as Map<String, dynamic>)];
      }
      return (cached as List)
          .map((row) => ActiveWorkspace.fromMap(row as Map<String, dynamic>))
          .toList();
    }
  }

  Future<ActiveWorkspace> selectActiveWorkspace(String classId) async {
    final userId = _client.auth.currentUser?.id;
    if (userId == null) throw StateError('Aucun utilisateur connecté.');

    final workspaces = await fetchAvailableWorkspaces();
    final matches = workspaces.where((item) => item.classId == classId);
    if (matches.isEmpty) {
      throw StateError('Cette classe n’est pas accessible à votre compte.');
    }
    final workspace = matches.first;
    await _persistSelection(userId, workspace);
    return workspace;
  }

  ActiveWorkspace _workspaceFromRow(Map<String, dynamic> row) {
    final school = row['schools'] as Map<String, dynamic>?;
    final year = row['school_years'] as Map<String, dynamic>?;
    final profile = row['profiles'] as Map<String, dynamic>?;
    return ActiveWorkspace(
      classId: row['id'] as String,
      className: row['name'] as String? ?? '',
      level: row['level'] as String? ?? '',
      schoolId: school?['id'] as String? ?? '',
      schoolName: school?['name'] as String? ?? '',
      schoolAddress: school?['address'] as String?,
      schoolPhone: school?['phone'] as String?,
      schoolCity: school?['city'] as String?,
      schoolDirector: school?['director_name'] as String?,
      schoolDreppnf: school?['dreppnf'] as String?,
      schoolDpeppnf: school?['dpeppnf'] as String?,
      schoolCeb: school?['ceb'] as String?,
      yearLabel: year?['label'] as String? ?? '',
      teacherName:
          '${profile?['first_name'] ?? ''} ${profile?['last_name'] ?? ''}'
              .trim(),
      schoolYearId: row['school_year_id'] as String?,
    );
  }

  Future<void> _persistSelection(String userId, ActiveWorkspace workspace) =>
      OfflineStore.instance.writeJson(_selectionKey(userId), workspace.classId);

  Future<int> countStudents(String classId) async {
    final response = await _client
        .from('students')
        .select('id')
        .eq('class_id', classId)
        .eq('is_active', true);
    return (response as List).length;
  }

  String _selectionKey(String userId) => 'active_workspace_selection_$userId';

  String _workspacesKey(String userId) => 'available_workspaces_$userId';
}
