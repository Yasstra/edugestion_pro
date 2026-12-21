import 'package:flutter_test/flutter_test.dart';
import 'package:gestion_classe_pro/features/attendance/data/attendance_repository.dart';
import 'package:gestion_classe_pro/features/students/data/student.dart';

void main() {
  test('summarizes both daily sessions and preserves legacy day records', () {
    const students = [
      Student(
        id: 'student-1',
        firstName: 'Awa',
        lastName: 'Kaboré',
        registration: '',
        gender: StudentGender.girl,
      ),
      Student(
        id: 'student-2',
        firstName: 'Issa',
        lastName: 'Sawadogo',
        registration: '',
        gender: StudentGender.boy,
      ),
    ];

    final summary = summarizeMonthlyAttendance(
      students: students,
      records: const [
        {
          'student_id': 'student-1',
          'attendance_session': 'morning',
          'status': 'present',
        },
        {
          'student_id': 'student-1',
          'attendance_session': 'evening',
          'status': 'absent',
        },
        {
          'student_id': 'student-1',
          'attendance_session': 'day',
          'status': 'late',
        },
      ],
    );

    expect(summary.recordedHalfDays, 2);
    expect(summary.rows[0].recordedSessions, 3);
    expect(summary.rows[0].present, 1);
    expect(summary.rows[0].absent, 1);
    expect(summary.rows[0].late, 1);
    expect(summary.rows[0].excused, 0);
    expect(summary.rows[0].possibleSessions, 2);
    expect(summary.rows[0].effectiveSessions, 1);
    expect(summary.rows[1].recordedSessions, 0);
    expect(summary.rows[1].present, 0);
  });

  test('monthly register totals half-days and attendance rates by gender', () {
    const students = [
      Student(
        id: 'boy',
        firstName: 'Issa',
        lastName: 'Sawadogo',
        registration: '',
        gender: StudentGender.boy,
      ),
      Student(
        id: 'girl',
        firstName: 'Awa',
        lastName: 'Kaboré',
        registration: '',
        gender: StudentGender.girl,
      ),
    ];

    final report = summarizeMonthlyAttendance(
      students: students,
      records: const [
        {
          'student_id': 'boy',
          'attendance_date': '2026-10-01',
          'attendance_session': 'morning',
          'status': 'present',
        },
        {
          'student_id': 'girl',
          'attendance_date': '2026-10-01',
          'attendance_session': 'morning',
          'status': 'excused',
        },
        {
          'student_id': 'boy',
          'attendance_date': '2026-10-01',
          'attendance_session': 'evening',
          'status': 'absent',
        },
        {
          'student_id': 'girl',
          'attendance_date': '2026-10-01',
          'attendance_session': 'evening',
          'status': 'late',
        },
        {
          'student_id': 'boy',
          'attendance_date': '2026-10-02',
          'attendance_session': 'day',
          'status': 'present',
        },
        {
          'student_id': 'girl',
          'attendance_date': '2026-10-02',
          'attendance_session': 'day',
          'status': 'present',
        },
      ],
    );

    expect(report.recordedHalfDays, 4);
    expect(report.boys.studentCount, 1);
    expect(report.boys.possibleAttendances, 4);
    expect(report.boys.absences, 1);
    expect(report.boys.effectiveAttendances, 3);
    expect(report.boys.presenceRate, 0.75);
    expect(report.girls.absences, 1);
    expect(report.girls.effectiveAttendances, 3);
    expect(report.total.studentCount, 2);
    expect(report.total.possibleAttendances, 8);
    expect(report.total.absences, 2);
    expect(report.total.effectiveAttendances, 6);
    expect(report.total.absenceRate, 0.25);
  });

  test('keeps morning and evening attendance as separate sessions', () {
    expect(AttendanceSession.morning.databaseValue, 'morning');
    expect(AttendanceSession.evening.databaseValue, 'evening');
    expect(AttendanceSession.day.databaseValue, 'day');
  });
}
