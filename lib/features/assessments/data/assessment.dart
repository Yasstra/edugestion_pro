class Assessment {
  const Assessment({
    required this.id,
    required this.classId,
    required this.title,
    required this.subject,
    required this.assessmentDate,
    required this.maxScore,
    this.period,
  });

  factory Assessment.fromMap(Map<String, dynamic> map) => Assessment(
    id: map['id'] as String,
    classId: map['class_id'] as String,
    title: map['title'] as String,
    subject: map['subject'] as String,
    assessmentDate: DateTime.parse(map['assessment_date'] as String),
    maxScore: (map['max_score'] as num).toDouble(),
    period: map['period'] as String?,
  );

  final String id;
  final String classId;
  final String title;
  final String subject;
  final DateTime assessmentDate;
  final double maxScore;
  final String? period;

  Map<String, dynamic> toMap() => {
    'id': id,
    'class_id': classId,
    'title': title,
    'subject': subject,
    'assessment_date': assessmentDate.toIso8601String().substring(0, 10),
    'max_score': maxScore,
    'period': period,
  };
}
