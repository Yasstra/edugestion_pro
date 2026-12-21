import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/supabase/supabase_config.dart';
import '../../../core/offline/offline_store.dart';

class DashboardStats {
  const DashboardStats({
    required this.students,
    required this.presentToday,
    required this.lessonPlans,
    required this.assessments,
  });

  final int students;
  final int presentToday;
  final int lessonPlans;
  final int assessments;

  Map<String, dynamic> toMap() => {
    'students': students,
    'present_today': presentToday,
    'lesson_plans': lessonPlans,
    'assessments': assessments,
  };

  factory DashboardStats.fromMap(Map<String, dynamic> map) => DashboardStats(
    students: map['students'] as int? ?? 0,
    presentToday: map['present_today'] as int? ?? 0,
    lessonPlans: map['lesson_plans'] as int? ?? 0,
    assessments: map['assessments'] as int? ?? 0,
  );
}

class DashboardRepository {
  final SupabaseClient _client;

  DashboardRepository({SupabaseClient? client})
      : _client = client ?? Supabase.instance.client;

  Future<DashboardStats> fetchStats(String classId) async {
    if (!SupabaseConfig.isConfigured) {
      return const DashboardStats(
        students: 0,
        presentToday: 0,
        lessonPlans: 0,
        assessments: 0,
      );
    }
    final today = DateTime.now().toIso8601String().substring(0, 10);
    try {
      final students = await _client
          .from('students')
          .select('id')
          .eq('class_id', classId)
          .eq('is_active', true);
      final studentIds = (students as List)
          .map((student) => student['id'] as String)
          .toList();
      final attendance = studentIds.isEmpty
          ? const <Map<String, dynamic>>[]
          : await _client
                .from('attendance')
                .select('student_id')
                .eq('attendance_date', today)
                .eq('status', 'present')
                .inFilter('attendance_session', ['morning', 'evening', 'day'])
                .inFilter('student_id', studentIds);
      final plans = await _client
          .from('lesson_plans')
          .select('id')
          .eq('class_id', classId);
      final assessments = await _client
          .from('assessments')
          .select('id')
          .eq('class_id', classId);
      final stats = DashboardStats(
        students: studentIds.length,
        presentToday: (attendance as List)
            .map((row) => row['student_id'] as String)
            .toSet()
            .length,
        lessonPlans: (plans as List).length,
        assessments: (assessments as List).length,
      );
      await OfflineStore.instance.writeJson(
        'dashboard_$classId',
        stats.toMap(),
      );
      return stats;
    } on PostgrestException {
      rethrow;
    } catch (_) {
      final cached = await OfflineStore.instance.readJson('dashboard_$classId');
      if (cached == null) rethrow;
      return DashboardStats.fromMap(cached as Map<String, dynamic>);
    }
  }
}
