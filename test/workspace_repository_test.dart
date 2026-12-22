import 'package:flutter_test/flutter_test.dart';
import 'package:gestion_classe_pro/features/workspace/data/active_workspace.dart';
void main() {
  test('ActiveWorkspace.fromMap creates correct instance', () {
    final workspace = ActiveWorkspace.fromMap({
      'class_id': 'class-1',
      'class_name': '6ème A',
      'level': '6ème',
      'school_name': 'École Primaire',
      'year_label': '2026-2027',
      'teacher_name': 'Jean Dupont',
      'school_year_id': 'year-1',
    });
    expect(workspace.classId, 'class-1');
    expect(workspace.className, '6ème A');
    expect(workspace.level, '6ème');
    expect(workspace.schoolName, 'École Primaire');
    expect(workspace.yearLabel, '2026-2027');
    expect(workspace.teacherName, 'Jean Dupont');
    expect(workspace.schoolYearId, 'year-1');
  });

  test('ActiveWorkspace.toMap serializes correctly', () {
    const workspace = ActiveWorkspace(
      classId: 'class-1',
      className: '6ème A',
      level: '6ème',
      schoolId: 'school-1',
      schoolName: 'École Primaire',
      yearLabel: '2026-2027',
      teacherName: 'Jean Dupont',
      schoolYearId: 'year-1',
    );
    final map = workspace.toMap();
    expect(map['class_id'], 'class-1');
    expect(map['class_name'], '6ème A');
    expect(map['level'], '6ème');
    expect(map['school_name'], 'École Primaire');
    expect(map['year_label'], '2026-2027');
    expect(map['teacher_name'], 'Jean Dupont');
    expect(map['school_year_id'], 'year-1');
  });

  test('ActiveWorkspace.fromMap handles missing optional fields', () {
    final workspace = ActiveWorkspace.fromMap({
      'class_id': 'class-1',
      'class_name': '6ème A',
      'level': '6ème',
      'school_name': '',
      'year_label': '',
      'teacher_name': '',
    });
    expect(workspace.schoolYearId, isNull);
    expect(workspace.schoolName, '');
    expect(workspace.yearLabel, '');
    expect(workspace.teacherName, '');
  });
}
