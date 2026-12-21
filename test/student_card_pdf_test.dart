import 'package:flutter_test/flutter_test.dart';
import 'package:gestion_classe_pro/features/students/data/student.dart';
import 'package:gestion_classe_pro/features/students/data/student_card_pdf.dart';

void main() {
  test('genere un PDF de cartes scolaires', () async {
    final bytes = await buildStudentCardsPdf(
      schoolName: 'Ecole test',
      className: 'CM2',
      yearLabel: '2026-2027',
      students: const [
        Student(
          id: '1',
          firstName: 'Awa',
          lastName: 'Ouedraogo',
          registration: 'M001',
          gender: StudentGender.girl,
        ),
      ],
    );
    expect(String.fromCharCodes(bytes.take(4)), '%PDF');
  });
}
