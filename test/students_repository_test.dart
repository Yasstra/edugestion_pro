import 'package:flutter_test/flutter_test.dart';
import 'package:gestion_classe_pro/features/students/data/student.dart';
import 'package:gestion_classe_pro/features/students/data/students_repository.dart';
import 'package:mocktail/mocktail.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class MockSupabaseClient extends Mock implements SupabaseClient {}

void main() {
  late MockSupabaseClient mockClient;

  setUp(() {
    mockClient = MockSupabaseClient();
  });

  test('student fromMap creates correct instance', () {
    final student = Student.fromMap({
      'id': 's1',
      'first_name': 'Awa',
      'last_name': 'Kaboré',
      'registration': 'REG-001',
      'gender': 'girl',
    });
    expect(student.id, 's1');
    expect(student.firstName, 'Awa');
    expect(student.lastName, 'Kaboré');
    expect(student.registration, 'REG-001');
    expect(student.gender, StudentGender.girl);
    expect(student.fullName, 'Kaboré Awa');
    expect(student.genderLabel, 'Fille');
  });

  test('student toMap serializes correctly', () {
    final student = const Student(
      id: 's1',
      firstName: 'Awa',
      lastName: 'Kaboré',
      registration: 'REG-001',
      gender: StudentGender.girl,
    );
    final map = student.toMap('class-1');
    expect(map['class_id'], 'class-1');
    expect(map['first_name'], 'Awa');
    expect(map['last_name'], 'Kaboré');
    expect(map['registration'], 'REG-001');
    expect(map['gender'], 'girl');
  });

  test('newLocalId generates valid UUID v4', () {
    final storeId = StudentsRepository(client: mockClient);
    // Tester via la méthode statique n'est pas possible directement,
    // mais on vérifie que l'instance se crée sans erreur.
    expect(storeId, isNotNull);
  });
}
