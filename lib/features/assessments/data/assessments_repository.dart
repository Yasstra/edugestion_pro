import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/supabase/supabase_config.dart';
import '../../../core/offline/offline_store.dart';
import '../../workspace/data/workspace_repository.dart';
import '../../students/data/student.dart';
import '../../students/data/students_repository.dart';
import 'assessment.dart';
import 'grade_appreciation.dart';

class StudentAverage {
  const StudentAverage({
    required this.studentId,
    required this.studentName,
    required this.average,
    required this.completedAssessments,
    required this.totalAssessments,
  });

  final String studentId;
  final String studentName;
  final double average;
  final int completedAssessments;
  final int totalAssessments;
}

class ReportLine {
  const ReportLine({
    required this.subject,
    required this.assessmentTitle,
    required this.score,
    required this.maxScore,
  });

  final String subject;
  final String assessmentTitle;
  final double score;
  final double maxScore;

  String get appreciation => gradeAppreciation(score, maxScore);
}

class StudentReport {
  const StudentReport({
    required this.student,
    required this.lines,
    required this.average,
  });

  final Student student;
  final List<ReportLine> lines;
  final double average;
}

class AssessmentsRepository {
  const AssessmentsRepository();

  Future<List<Assessment>> fetchAssessments() async {
    if (!SupabaseConfig.isConfigured) return const [];
    final client = Supabase.instance.client;
    final userId = client.auth.currentUser?.id;
    if (userId == null) return const [];
    final key = 'assessments_$userId';
    try {
      final response = await client
          .from('assessments')
          .select(
            'id, class_id, title, subject, assessment_date, max_score, period',
          )
          .eq('teacher_id', userId)
          .order('assessment_date', ascending: false);
      final rows = {
        for (final row in response as List)
          (row as Map<String, dynamic>)['id'] as String:
              Map<String, dynamic>.from(row),
      };
      for (final operation in await OfflineStore.instance.pendingOperations(
        table: 'assessments',
      )) {
        if (operation['operation'] == 'delete') {
          final id = (operation['filters'] as Map<String, dynamic>)['id'];
          if (id is String) rows.remove(id);
        } else if (operation['operation'] == 'upsert') {
          final payload = operation['payload'] as Map<String, dynamic>;
          if (payload['teacher_id'] == userId) {
            rows[payload['id'] as String] = payload;
          }
        }
      }
      final assessments = rows.values.map(Assessment.fromMap).toList()
        ..sort((a, b) => b.assessmentDate.compareTo(a.assessmentDate));
      await OfflineStore.instance.writeJson(
        key,
        assessments.map((assessment) => assessment.toMap()).toList(),
      );
      return assessments;
    } on PostgrestException {
      rethrow;
    } catch (_) {
      final cached =
          await OfflineStore.instance.readJson(key) as List<dynamic>? ?? [];
      final deletedIds = {
        for (final operation in await OfflineStore.instance.pendingOperations(
          table: 'assessments',
        ))
          if (operation['operation'] == 'delete')
            (operation['filters'] as Map<String, dynamic>)['id'],
      };
      final assessments = cached
          .map((row) => Assessment.fromMap(row as Map<String, dynamic>))
          .where((assessment) => !deletedIds.contains(assessment.id))
          .toList();
      await OfflineStore.instance.writeJson(
        key,
        assessments.map((assessment) => assessment.toMap()).toList(),
      );
      return assessments;
    }
  }

  Future<bool> createAssessment({
    required String title,
    required String subject,
    required String maxScore,
    required String period,
  }) async {
    final client = Supabase.instance.client;
    final userId = client.auth.currentUser?.id;
    if (userId == null) throw StateError('Aucun utilisateur connecté.');
    final workspace = await WorkspaceRepository().fetchActiveWorkspace();
    final assessmentId = OfflineStore.instance.newLocalId();
    final payload = {
      'id': assessmentId,
      'class_id': workspace.classId,
      'teacher_id': userId,
      'title': title,
      'subject': subject,
      'assessment_date': DateTime.now().toIso8601String().substring(0, 10),
      'max_score': double.tryParse(maxScore.replaceAll(',', '.')) ?? 20,
      'period': period.isEmpty ? null : period,
    };
    var synced = true;
    try {
      await client.from('assessments').insert(payload);
      await OfflineStore.instance.acknowledgeConflicts(
        'assessments',
        onConflict: 'id',
        keys: [
          {'id': assessmentId},
        ],
      );
    } on PostgrestException {
      rethrow;
    } catch (_) {
      await OfflineStore.instance.enqueueUpsert(
        'assessments',
        payload,
        onConflict: 'id',
      );
      synced = false;
    }
    await _cacheAssessment(userId, assessmentId, payload);
    return synced;
  }

  Future<bool> deleteAssessment(String id) async {
    final client = Supabase.instance.client;
    final userId = client.auth.currentUser?.id;
    if (userId == null) throw StateError('Aucun utilisateur connecté.');

    var synced = true;
    Map<String, dynamic>? deleted;
    try {
      deleted = await client
          .from('assessments')
          .delete()
          .eq('id', id)
          .select('id')
          .maybeSingle();
    } on PostgrestException {
      rethrow;
    } catch (_) {
      await OfflineStore.instance.enqueueDelete(
        'assessments',
        filters: {'id': id},
      );
      synced = false;
    }
    if (synced && deleted == null) {
      throw StateError(
        'L’évaluation est introuvable ou votre compte n’est pas autorisé à la supprimer.',
      );
    }

    final key = 'assessments_$userId';
    final cached =
        await OfflineStore.instance.readJson(key) as List<dynamic>? ?? [];
    await OfflineStore.instance.writeJson(
      key,
      cached.where((row) => (row as Map<String, dynamic>)['id'] != id).toList(),
    );
    await OfflineStore.instance.writeJson('grades_$id', <String, double>{});
    return synced;
  }

  Future<void> _cacheAssessment(
    String userId,
    String id,
    Map<String, dynamic> payload,
  ) async {
    final key = 'assessments_$userId';
    final cached =
        await OfflineStore.instance.readJson(key) as List<dynamic>? ?? [];
    final assessments = <Map<String, dynamic>>[
      for (final item in cached)
        if ((item as Map<String, dynamic>)['id'] != id)
          Map<String, dynamic>.from(item),
    ];
    assessments.add(payload);
    await OfflineStore.instance.writeJson(key, assessments);
  }

  Future<List<Student>> fetchStudentsForAssessment(Assessment assessment) {
    return StudentsRepository().fetchStudents(
      classId: assessment.classId,
    );
  }

  Future<Map<String, double>> fetchGrades(String assessmentId) async {
    try {
      final response = await Supabase.instance.client
          .from('grades')
          .select('student_id, score')
          .eq('assessment_id', assessmentId);
      final grades = <String, double>{
        for (final row in response as List)
          row['student_id'] as String: (row['score'] as num).toDouble(),
      };
      for (final operation in await OfflineStore.instance.pendingOperations(
        table: 'grades',
      )) {
        if (operation['operation'] == 'upsert') {
          final row = operation['payload'] as Map<String, dynamic>;
          if (row['assessment_id'] == assessmentId) {
            grades[row['student_id'] as String] = (row['score'] as num)
                .toDouble();
          }
        } else if (operation['operation'] == 'delete') {
          final filters = operation['filters'] as Map<String, dynamic>;
          if (filters['assessment_id'] == assessmentId) {
            grades.remove(filters['student_id'] as String);
          }
        }
      }
      await OfflineStore.instance.writeJson('grades_$assessmentId', grades);
      return grades;
    } on PostgrestException {
      rethrow;
    } catch (_) {
      final cached = await OfflineStore.instance.readJson(
        'grades_$assessmentId',
      );
      return {
        for (final entry in (cached as Map<String, dynamic>? ?? {}).entries)
          entry.key: (entry.value as num).toDouble(),
      };
    }
  }

  Future<bool> saveGrades({
    required String assessmentId,
    required Map<String, double?> scores,
  }) async {
    final client = Supabase.instance.client;
    final rows = scores.entries
        .where((entry) => entry.value != null)
        .map(
          (entry) => {
            'assessment_id': assessmentId,
            'student_id': entry.key,
            'score': entry.value,
          },
        )
        .toList();
    final clearedStudentIds = scores.entries
        .where((entry) => entry.value == null)
        .map((entry) => entry.key)
        .toList();
    var synced = true;
    try {
      if (rows.isNotEmpty) {
        await client
            .from('grades')
            .upsert(rows, onConflict: 'assessment_id,student_id');
      }
      if (clearedStudentIds.isNotEmpty) {
        await client
            .from('grades')
            .delete()
            .eq('assessment_id', assessmentId)
            .inFilter('student_id', clearedStudentIds);
      }
      await OfflineStore.instance.acknowledgeConflicts(
        'grades',
        onConflict: 'assessment_id,student_id',
        keys: [
          for (final studentId in scores.keys)
            {'assessment_id': assessmentId, 'student_id': studentId},
        ],
      );
    } on PostgrestException {
      rethrow;
    } catch (_) {
      for (final row in rows) {
        await OfflineStore.instance.enqueueUpsert(
          'grades',
          row,
          onConflict: 'assessment_id,student_id',
        );
      }
      for (final studentId in clearedStudentIds) {
        await OfflineStore.instance.enqueueDelete(
          'grades',
          filters: {'assessment_id': assessmentId, 'student_id': studentId},
        );
      }
      synced = false;
    }
    final cached = await OfflineStore.instance.readJson('grades_$assessmentId');
    final gradeCache = {
      ...(cached as Map<String, dynamic>? ?? {}),
      for (final entry in scores.entries)
        if (entry.value == null) entry.key: null else entry.key: entry.value,
    }..removeWhere((_, value) => value == null);
    await OfflineStore.instance.writeJson('grades_$assessmentId', gradeCache);
    return synced;
  }

  Future<List<StudentAverage>> fetchAverages({String? period}) async {
    final workspace = await WorkspaceRepository().fetchActiveWorkspace();
    final students = await StudentsRepository().fetchStudents(
      classId: workspace.classId,
    );
    final assessments = (await fetchAssessments())
        .where(
          (assessment) =>
              assessment.classId == workspace.classId &&
              (period == null || period.isEmpty || assessment.period == period),
        )
        .toList();
    if (assessments.isEmpty) {
      return [
        for (final student in students)
          StudentAverage(
            studentId: student.id,
            studentName: student.fullName,
            average: 0,
            completedAssessments: 0,
            totalAssessments: 0,
          ),
      ];
    }
    final gradeByKey = <String, double>{};
    final gradesByAssessment = await Future.wait(
      assessments.map((assessment) => fetchGrades(assessment.id)),
    );
    for (var i = 0; i < assessments.length; i++) {
      for (final grade in gradesByAssessment[i].entries) {
        gradeByKey['${grade.key}:${assessments[i].id}'] = grade.value;
      }
    }
    return [
      for (final student in students)
        () {
          var total = 0.0;
          var completed = 0;
          for (final assessment in assessments) {
            final score = gradeByKey['${student.id}:${assessment.id}'];
            if (score == null) continue;
            completed++;
            final maxScore = assessment.maxScore;
            if (maxScore > 0) total += score / maxScore * 10;
          }
          return StudentAverage(
            studentId: student.id,
            studentName: student.fullName,
            average: completed == 0 ? 0 : total / completed,
            completedAssessments: completed,
            totalAssessments: assessments.length,
          );
        }(),
    ]..sort(
      (a, b) =>
          a.studentName.toLowerCase().compareTo(b.studentName.toLowerCase()),
    );
  }

  Future<StudentReport> fetchStudentReport({
    required Student student,
    String? period,
  }) async {
    final workspace = await WorkspaceRepository().fetchActiveWorkspace();
    final assessments = (await fetchAssessments())
        .where(
          (assessment) =>
              assessment.classId == workspace.classId &&
              (period == null || period.isEmpty || assessment.period == period),
        )
        .toList();
    if (assessments.isEmpty) {
      return StudentReport(student: student, lines: const [], average: 0);
    }
    final lines = <ReportLine>[];
    final gradesByAssessment = await Future.wait(
      assessments.map((assessment) => fetchGrades(assessment.id)),
    );
    for (var i = 0; i < assessments.length; i++) {
      final assessment = assessments[i];
      final score = gradesByAssessment[i][student.id];
      if (score == null) continue;
      lines.add(
        ReportLine(
          subject: assessment.subject,
          assessmentTitle: assessment.title,
          score: score,
          maxScore: assessment.maxScore,
        ),
      );
    }
    final double average = lines.isEmpty
        ? 0.0
        : lines.fold<double>(
                0,
                (sum, line) => sum + line.score / line.maxScore * 10,
              ) /
              lines.length;
    return StudentReport(student: student, lines: lines, average: average);
  }

  Future<List<StudentReport>> fetchAllStudentReports({
    required List<Student> students,
    String? period,
  }) async {
    final workspace = await WorkspaceRepository().fetchActiveWorkspace();
    final assessments = (await fetchAssessments())
        .where(
          (assessment) =>
              assessment.classId == workspace.classId &&
              (period == null || period.isEmpty || assessment.period == period),
        )
        .toList();

    if (assessments.isEmpty) {
      return students
          .map((s) => StudentReport(student: s, lines: const [], average: 0))
          .toList();
    }

    final gradesByAssessment = await Future.wait(
      assessments.map((assessment) => fetchGrades(assessment.id)),
    );

    return students.map((student) {
      final lines = <ReportLine>[];
      for (var i = 0; i < assessments.length; i++) {
        final assessment = assessments[i];
        final score = gradesByAssessment[i][student.id];
        if (score == null) continue;
        lines.add(
          ReportLine(
            subject: assessment.subject,
            assessmentTitle: assessment.title,
            score: score,
            maxScore: assessment.maxScore,
          ),
        );
      }
      final double average = lines.isEmpty
          ? 0.0
          : lines.fold<double>(
                  0,
                  (sum, line) => sum + line.score / line.maxScore * 10,
                ) /
                lines.length;
      return StudentReport(student: student, lines: lines, average: average);
    }).toList();
  }

  /// Statistiques de classe pour une période donnée : rang, moyenne de classe,
  /// meilleure et plus faible moyenne (toutes sur 10).
  Future<ClassStatistics> fetchClassStatistics({String? period}) async {
    final averages = await fetchAverages(period: period);
    final withAverage = averages
        .where((a) => a.completedAssessments > 0)
        .toList()
      ..sort((a, b) => b.average.compareTo(a.average));

    final ranked = <String, int>{};
    for (var i = 0; i < withAverage.length; i++) {
      ranked[withAverage[i].studentId] = i + 1;
    }

    final averagesList = withAverage.map((a) => a.average).toList();
    final classAverage = averagesList.isEmpty
        ? 0.0
        : averagesList.reduce((a, b) => a + b) / averagesList.length;
    final bestAverage = averagesList.isEmpty ? 0.0 : averagesList.reduce((a, b) => a > b ? a : b);
    final lowestAverage = averagesList.isEmpty ? 0.0 : averagesList.reduce((a, b) => a < b ? a : b);

    return ClassStatistics(
      classAverage: classAverage,
      bestAverage: bestAverage,
      lowestAverage: lowestAverage,
      studentRanks: ranked,
      totalStudents: averages.length,
      rankedStudents: withAverage.length,
    );
  }
}

/// Statistiques agrégées de la classe pour une période.
class ClassStatistics {
  const ClassStatistics({
    required this.classAverage,
    required this.bestAverage,
    required this.lowestAverage,
    required this.studentRanks,
    required this.totalStudents,
    required this.rankedStudents,
  });

  final double classAverage;
  final double bestAverage;
  final double lowestAverage;
  final Map<String, int> studentRanks;
  final int totalStudents;
  final int rankedStudents;

  String get classAverageFormatted => classAverage.toStringAsFixed(1);
  String get bestAverageFormatted => bestAverage.toStringAsFixed(1);
  String get lowestAverageFormatted => lowestAverage.toStringAsFixed(1);
}
