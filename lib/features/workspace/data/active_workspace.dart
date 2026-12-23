class ActiveWorkspace {
  const ActiveWorkspace({
    required this.classId,
    required this.className,
    required this.level,
    required this.schoolId,
    required this.schoolName,
    this.schoolAddress,
    this.schoolPhone,
    this.schoolCity,
    this.schoolDirector,
    this.schoolDreppnf,
    this.schoolDpeppnf,
    this.schoolCeb,
    required this.yearLabel,
    required this.teacherName,
    this.schoolYearId,
  });

  final String classId;
  final String className;
  final String level;
  final String schoolId;
  final String schoolName;
  final String? schoolAddress;
  final String? schoolPhone;
  final String? schoolCity;
  final String? schoolDirector;
  final String? schoolDreppnf;
  final String? schoolDpeppnf;
  final String? schoolCeb;
  final String yearLabel;
  final String teacherName;
  final String? schoolYearId;

  Map<String, dynamic> toMap() => {
    'class_id': classId,
    'class_name': className,
    'level': level,
    'school_id': schoolId,
    'school_name': schoolName,
    'school_address': schoolAddress,
    'school_phone': schoolPhone,
    'school_city': schoolCity,
    'school_director': schoolDirector,
    'school_dreppnf': schoolDreppnf,
    'school_dpeppnf': schoolDpeppnf,
    'school_ceb': schoolCeb,
    'year_label': yearLabel,
    'teacher_name': teacherName,
    'school_year_id': schoolYearId,
  };

  factory ActiveWorkspace.fromMap(Map<String, dynamic> map) => ActiveWorkspace(
    classId: map['class_id'] as String,
    className: map['class_name'] as String? ?? '',
    level: map['level'] as String? ?? '',
    schoolId: map['school_id'] as String? ?? map['schoolId'] as String? ?? '',
    schoolName: map['school_name'] as String? ?? '',
    schoolAddress: map['school_address'] as String?,
    schoolPhone: map['school_phone'] as String?,
    schoolCity: map['school_city'] as String?,
    schoolDirector: map['school_director'] as String?,
    schoolDreppnf: map['school_dreppnf'] as String?,
    schoolDpeppnf: map['school_dpeppnf'] as String?,
    schoolCeb: map['school_ceb'] as String?,
    yearLabel: map['year_label'] as String? ?? '',
    teacherName: map['teacher_name'] as String? ?? '',
    schoolYearId: map['school_year_id'] as String?,
  );
}
