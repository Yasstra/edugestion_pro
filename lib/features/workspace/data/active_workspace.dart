class ActiveWorkspace {
  const ActiveWorkspace({
    required this.classId,
    required this.className,
    required this.level,
    required this.schoolName,
    required this.yearLabel,
    required this.teacherName,
    this.schoolYearId,
  });

  final String classId;
  final String className;
  final String level;
  final String schoolName;
  final String yearLabel;
  final String teacherName;
  final String? schoolYearId;

  Map<String, dynamic> toMap() => {
    'class_id': classId,
    'class_name': className,
    'level': level,
    'school_name': schoolName,
    'year_label': yearLabel,
    'teacher_name': teacherName,
    'school_year_id': schoolYearId,
  };

  factory ActiveWorkspace.fromMap(Map<String, dynamic> map) => ActiveWorkspace(
    classId: map['class_id'] as String,
    className: map['class_name'] as String? ?? '',
    level: map['level'] as String? ?? '',
    schoolName: map['school_name'] as String? ?? '',
    yearLabel: map['year_label'] as String? ?? '',
    teacherName: map['teacher_name'] as String? ?? '',
    schoolYearId: map['school_year_id'] as String?,
  );
}
