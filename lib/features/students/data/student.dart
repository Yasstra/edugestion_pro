enum StudentGender { girl, boy }

class Student {
  const Student({
    required this.id,
    required this.firstName,
    required this.lastName,
    required this.registration,
    required this.gender,
    this.birthDate,
    this.birthPlace = '',
    this.admissionClass = '',
    this.identityReference = '',
    this.enrolledOn,
    this.guardianName = '',
    this.guardianRelationship = '',
    this.guardianPhone = '',
    this.exitOn,
    this.exitDestination = '',
    this.photoPath,
    this.classe,
    this.anneeScolaire,
  });

  factory Student.fromMap(Map<String, dynamic> map) {
    return Student(
      id: map['id'] as String,
      firstName: map['first_name'] as String? ?? '',
      lastName: map['last_name'] as String? ?? '',
      registration: map['registration'] as String? ?? '',
      gender: map['gender'] == 'girl' ? StudentGender.girl : StudentGender.boy,
      birthDate: DateTime.tryParse(map['birth_date'] as String? ?? ''),
      birthPlace: map['birth_place'] as String? ?? '',
      admissionClass: map['admission_class'] as String? ?? '',
      identityReference: map['identity_reference'] as String? ?? '',
      enrolledOn: DateTime.tryParse(map['enrolled_on'] as String? ?? ''),
      guardianName: map['guardian_name'] as String? ?? '',
      guardianRelationship: map['guardian_relationship'] as String? ?? '',
      guardianPhone: map['guardian_phone'] as String? ?? '',
      exitOn: DateTime.tryParse(map['exit_on'] as String? ?? ''),
      exitDestination: map['exit_destination'] as String? ?? '',
      photoPath: map['photo_path'] as String?,
      classe: map['classe'] as String?,
      anneeScolaire: map['annee_scolaire'] as String?,
    );
  }

  final String id;
  final String firstName;
  final String lastName;
  final String registration;
  final StudentGender gender;
  final DateTime? birthDate;
  final String birthPlace;
  final String admissionClass;
  final String identityReference;
  final DateTime? enrolledOn;
  final String guardianName;
  final String guardianRelationship;
  final String guardianPhone;
  final DateTime? exitOn;
  final String exitDestination;
  final String? photoPath;
  final String? classe;
  final String? anneeScolaire;

  String get matricule => registration;
  String get nom => lastName;
  String get prenom => firstName;

  String get fullName => '$lastName $firstName'.trim();
  String get genderLabel => gender == StudentGender.girl ? 'Fille' : 'Garçon';

  Map<String, dynamic> toMap(String classId) => {
    'class_id': classId,
    'first_name': firstName,
    'last_name': lastName,
    'registration': registration.isEmpty ? null : registration,
    'gender': gender == StudentGender.girl ? 'girl' : 'boy',
    'birth_date': birthDate?.toIso8601String().substring(0, 10),
    'birth_place': birthPlace,
    'admission_class': admissionClass,
    'identity_reference': identityReference,
    'enrolled_on': enrolledOn?.toIso8601String().substring(0, 10),
    'guardian_name': guardianName,
    'guardian_relationship': guardianRelationship,
    'guardian_phone': guardianPhone,
    'exit_on': exitOn?.toIso8601String().substring(0, 10),
    'exit_destination': exitDestination,
    'photo_path': photoPath,
    'classe': classe,
    'annee_scolaire': anneeScolaire,
  };
}
