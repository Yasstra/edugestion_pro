import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/supabase/supabase_config.dart';
import '../../../core/offline/offline_store.dart';
import '../../students/data/students_repository.dart';
import '../../students/data/student.dart';
import '../../workspace/data/workspace_repository.dart';

enum AttendanceStatus { present, absent, late, excused }

/// Un relevé d'appel : statut + justification optionnelle.
class AttendanceEntry {
  const AttendanceEntry({
    required this.status,
    this.justification,
  });

  final AttendanceStatus status;
  final String? justification;

  Map<String, dynamic> toMap() => {
    'status': status.name,
    'justification': justification,
  };
}

enum AttendanceSession {
  morning('morning', 'Matin'),
  evening('evening', 'Soir'),
  day('day', 'Journée');

  const AttendanceSession(this.databaseValue, this.label);

  final String databaseValue;
  final String label;
}

class StudentMonthlyAttendance {
  const StudentMonthlyAttendance({
    required this.student,
    required this.recordedSessions,
    required this.possibleSessions,
    required this.present,
    required this.absent,
    required this.late,
    required this.excused,
  });

  final Student student;
  final int recordedSessions;
  final int possibleSessions;
  final int present;
  final int absent;
  final int late;
  final int excused;

  int get totalAbsences => absent + excused;
  int get effectiveSessions => possibleSessions - totalAbsences;
  double? get presenceRate =>
      possibleSessions == 0 ? null : effectiveSessions / possibleSessions;
  double? get absenceRate =>
      possibleSessions == 0 ? null : totalAbsences / possibleSessions;
}

class AttendanceGroupSummary {
  const AttendanceGroupSummary({
    required this.studentCount,
    required this.possibleAttendances,
    required this.absences,
    required this.effectiveAttendances,
  });

  final int studentCount;
  final int possibleAttendances;
  final int absences;
  final int effectiveAttendances;

  double? get presenceRate => possibleAttendances == 0
      ? null
      : effectiveAttendances / possibleAttendances;
  double? get absenceRate =>
      possibleAttendances == 0 ? null : absences / possibleAttendances;
}

class MonthlyAttendanceReport {
  const MonthlyAttendanceReport({
    required this.recordedHalfDays,
    required this.rows,
    required this.boys,
    required this.girls,
    required this.total,
  });

  final int recordedHalfDays;
  final List<StudentMonthlyAttendance> rows;
  final AttendanceGroupSummary boys;
  final AttendanceGroupSummary girls;
  final AttendanceGroupSummary total;
}

MonthlyAttendanceReport summarizeMonthlyAttendance({
  required List<Student> students,
  required Iterable<Map<String, dynamic>> records,
}) {
  final uniqueRecords = <String, Map<String, dynamic>>{};
  final sessionsByDate = <String, Set<String>>{};
  for (final row in records) {
    final studentId = row['student_id'] as String;
    final date = row['attendance_date'] as String? ?? '';
    final session = row['attendance_session'] as String? ?? 'day';
    uniqueRecords['${studentId}_${date}_$session'] = row;
    final dailySessions = sessionsByDate.putIfAbsent(date, () => <String>{});
    if (session == 'day') {
      dailySessions
        ..add('morning')
        ..add('evening');
    } else {
      dailySessions.add(session);
    }
  }

  final recordedHalfDays = sessionsByDate.values.fold<int>(
    0,
    (total, sessions) => total + sessions.length,
  );
  final totalsByStudent = <String, Map<String, int>>{};
  for (final row in uniqueRecords.values.where((row) {
    final date = row['attendance_date'] as String? ?? '';
    final session = row['attendance_session'] as String? ?? 'day';
    return session == 'day' ||
        !uniqueRecords.containsKey('${row['student_id']}_${date}_day');
  })) {
    final session = row['attendance_session'] as String? ?? 'day';
    final halfDayCount = session == 'day' ? 2 : 1;
    final totals = totalsByStudent.putIfAbsent(
      row['student_id'] as String,
      () => {'recorded': 0, 'present': 0, 'absent': 0, 'late': 0, 'excused': 0},
    );
    totals['recorded'] = totals['recorded']! + halfDayCount;
    final status = row['status'] as String;
    if (totals.containsKey(status)) {
      totals[status] = totals[status]! + halfDayCount;
    }
  }

  final rows = [
    for (final student in students)
      StudentMonthlyAttendance(
        student: student,
        recordedSessions: totalsByStudent[student.id]?['recorded'] ?? 0,
        possibleSessions: recordedHalfDays,
        present: totalsByStudent[student.id]?['present'] ?? 0,
        absent: totalsByStudent[student.id]?['absent'] ?? 0,
        late: totalsByStudent[student.id]?['late'] ?? 0,
        excused: totalsByStudent[student.id]?['excused'] ?? 0,
      ),
  ];

  AttendanceGroupSummary summarizeGroup(
    Iterable<StudentMonthlyAttendance> group,
  ) {
    final members = group.toList();
    final possible = members.length * recordedHalfDays;
    final absences = members.fold<int>(
      0,
      (total, row) => total + row.totalAbsences,
    );
    return AttendanceGroupSummary(
      studentCount: members.length,
      possibleAttendances: possible,
      absences: absences,
      effectiveAttendances: possible - absences,
    );
  }

  return MonthlyAttendanceReport(
    recordedHalfDays: recordedHalfDays,
    rows: rows,
    boys: summarizeGroup(
      rows.where((row) => row.student.gender == StudentGender.boy),
    ),
    girls: summarizeGroup(
      rows.where((row) => row.student.gender == StudentGender.girl),
    ),
    total: summarizeGroup(rows),
  );
}

class AttendanceRepository {
  const AttendanceRepository();

  Future<bool> saveAttendance({
    required String classId,
    required DateTime date,
    required AttendanceSession session,
    required Map<String, AttendanceEntry> statuses,
    Map<String, String?> justifications = const {},
  }) async {
    if (!SupabaseConfig.isConfigured) {
      throw StateError('Supabase n’est pas configuré.');
    }
    final userId = Supabase.instance.client.auth.currentUser?.id;
    if (userId == null) throw StateError('Aucun utilisateur connecté.');

    final studentIds = statuses.keys.toList();
    final rows = statuses.entries
        .map(
          (entry) => {
            'student_id': entry.key,
            'attendance_date': _date(date),
            'attendance_session': session.databaseValue,
            'status': entry.value.status.name,
            'justification': justifications[entry.key] ?? entry.value.justification,
            'recorded_by': userId,
          },
        )
        .toList();

    if (studentIds.isEmpty) return true;
    try {
      await Supabase.instance.client
          .from('attendance')
          .upsert(
            rows,
            onConflict: 'student_id,attendance_date,attendance_session',
          );
      await OfflineStore.instance.acknowledgeConflicts(
        'attendance',
        onConflict: 'student_id,attendance_date,attendance_session',
        keys: [
          for (final row in rows)
            {
              'student_id': row['student_id'],
              'attendance_date': row['attendance_date'],
              'attendance_session': row['attendance_session'],
            },
        ],
      );
      await _cacheAttendance(classId, date, session, statuses);
      return true;
    } on PostgrestException {
      rethrow;
    } catch (_) {
      for (final row in rows) {
        await OfflineStore.instance.enqueueUpsert(
          'attendance',
          row,
          onConflict: 'student_id,attendance_date,attendance_session',
        );
      }
      await _cacheAttendance(classId, date, session, statuses);
      return false;
    }
  }

  Future<bool> saveAttendanceByNames({
    required DateTime date,
    required AttendanceSession session,
    required Map<String, AttendanceStatus> statuses,
    Map<String, String?> justifications = const {},
  }) async {
    if (!SupabaseConfig.isConfigured) {
      throw StateError('Supabase n’est pas configuré.');
    }
    final client = Supabase.instance.client;
    final userId = client.auth.currentUser?.id;
    if (userId == null) throw StateError('Aucun utilisateur connecté.');

    final studentsRepository = StudentsRepository();
    final classId = await studentsRepository.fetchActiveClassId();
    final students = await studentsRepository.fetchStudents(classId: classId);
    final idsByName = <String, String>{
      for (final student in students) student.fullName: student.id,
    };
    final justById = <String, String?>{};
    for (final entry in justifications.entries) {
      final id = idsByName[entry.key];
      if (id != null) justById[id] = entry.value;
    }
    final rows = <String, AttendanceEntry>{
      for (final entry in statuses.entries)
        if (idsByName.containsKey(entry.key))
          idsByName[entry.key]!: AttendanceEntry(
            status: entry.value,
            justification: justById[idsByName[entry.key]],
          ),
    };
    return saveAttendance(
      classId: classId,
      date: date,
      session: session,
      statuses: rows,
      justifications: justById,
    );
  }

  Future<Map<String, AttendanceEntry>> fetchAttendanceByNames({
    required DateTime date,
    required AttendanceSession session,
  }) async {
    if (!SupabaseConfig.isConfigured) return {};
    final client = Supabase.instance.client;
    final classId = await StudentsRepository().fetchActiveClassId();
    final students = await StudentsRepository().fetchStudents(
      classId: classId,
    );
    if (students.isEmpty) return {};
    Map<String, AttendanceEntry> statusByStudentId;
    try {
      final attendance = await client
          .from('attendance')
          .select(
            'student_id, status, attendance_session, justification',
          )
          .eq('attendance_date', _date(date))
          .eq('attendance_session', session.databaseValue)
          .inFilter('student_id', [for (final student in students) student.id]);
      statusByStudentId = {
        for (final row in attendance)
          row['student_id'] as String:
              AttendanceEntry(
                status: _statusFromName(row['status'] as String),
                justification: row['justification'] as String?,
              ),
      };
      final studentIds = students.map((student) => student.id).toSet();
      for (final operation in await OfflineStore.instance.pendingOperations(
        table: 'attendance',
      )) {
        final row = operation['payload'] as Map<String, dynamic>;
        if (operation['operation'] == 'upsert' &&
            row['attendance_date'] == _date(date) &&
            (row['attendance_session'] as String? ?? 'day') ==
                session.databaseValue &&
            studentIds.contains(row['student_id'])) {
          statusByStudentId[row['student_id'] as String] = AttendanceEntry(
            status: _statusFromName(row['status'] as String),
            justification: row['justification'] as String?,
          );
        }
      }
      await _cacheAttendanceIds(classId, date, session, statusByStudentId);
    } on PostgrestException {
      rethrow;
    } catch (_) {
      final cached = await OfflineStore.instance.readJson(
        _attendanceCacheKey(classId, date, session),
      );
      statusByStudentId = {
        for (final entry in (cached as Map<String, dynamic>? ?? {}).entries)
          entry.key: AttendanceEntry(
            status: _statusFromName(entry.value['status'] as String),
            justification: entry.value['justification'] as String?,
          ),
      };
    }
    return {
      for (final student in students)
        student.fullName:
            statusByStudentId[student.id] ??
            const AttendanceEntry(status: AttendanceStatus.present),
    };
  }

  String _date(DateTime value) => value.toIso8601String().substring(0, 10);

  String _attendanceCacheKey(
    String classId,
    DateTime date,
    AttendanceSession session,
  ) => 'attendance_${classId}_${_date(date)}_${session.databaseValue}';

  Future<void> _cacheAttendance(
    String classId,
    DateTime date,
    AttendanceSession session,
    Map<String, AttendanceEntry> statuses,
  ) => _cacheAttendanceIds(classId, date, session, statuses);

  Future<void> _cacheAttendanceIds(
    String classId,
    DateTime date,
    AttendanceSession session,
    Map<String, AttendanceEntry> statuses,
  ) => OfflineStore.instance.writeJson(
    _attendanceCacheKey(classId, date, session),
    {for (final entry in statuses.entries) entry.key: entry.value.toMap()},
  );

  Future<MonthlyAttendanceReport> fetchMonthlySummary({
    required DateTime month,
  }) async {
    final workspace = await WorkspaceRepository().fetchActiveWorkspace();
    final students = await StudentsRepository().fetchStudents(
      classId: workspace.classId,
    );
    final firstDay = DateTime(month.year, month.month);
    final nextMonth = DateTime(month.year, month.month + 1);
    final start = _date(firstDay);
    final end = _date(nextMonth);
    final cacheKey =
        'attendance_month_${workspace.classId}_${month.year}_${month.month}';
    final studentIds = students.map((student) => student.id).toSet();
    final recordsByKey = <String, Map<String, dynamic>>{};
    try {
      if (studentIds.isNotEmpty) {
        final rows = await Supabase.instance.client
            .from('attendance')
            .select('student_id, attendance_date, attendance_session, status')
            .inFilter('student_id', studentIds.toList())
            .gte('attendance_date', start)
            .lt('attendance_date', end);
        for (final row in rows as List) {
          final record = Map<String, dynamic>.from(row as Map);
          recordsByKey[_recordKey(record)] = record;
        }
      }
    } on PostgrestException {
      rethrow;
    } catch (_) {
      final cached = await OfflineStore.instance.readJson(cacheKey);
      if (cached == null) rethrow;
      for (final row in cached as List) {
        final record = Map<String, dynamic>.from(row as Map);
        recordsByKey[_recordKey(record)] = record;
      }
    }

    for (final operation in await OfflineStore.instance.pendingOperations(
      table: 'attendance',
    )) {
      final row = operation['payload'] as Map<String, dynamic>;
      if (operation['operation'] != 'upsert' ||
          !studentIds.contains(row['student_id']) ||
          (row['attendance_date'] as String? ?? '').compareTo(start) < 0 ||
          (row['attendance_date'] as String? ?? '').compareTo(end) >= 0) {
        continue;
      }
      final record = {
        ...row,
        'attendance_session': row['attendance_session'] ?? 'day',
      };
      recordsByKey[_recordKey(record)] = record;
    }

    await OfflineStore.instance.writeJson(
      cacheKey,
      recordsByKey.values.toList(),
    );
    return summarizeMonthlyAttendance(
      students: students,
      records: recordsByKey.values,
    );
  }

  String _recordKey(Map<String, dynamic> row) =>
      '${row['student_id']}_${row['attendance_date']}_'
      '${row['attendance_session'] ?? 'day'}';

  AttendanceStatus _statusFromName(String name) =>
      AttendanceStatus.values.firstWhere(
        (status) => status.name == name,
        orElse: () => AttendanceStatus.present,
      );
}
