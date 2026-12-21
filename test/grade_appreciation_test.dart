import 'package:flutter_test/flutter_test.dart';
import 'package:gestion_classe_pro/features/assessments/data/grade_appreciation.dart';

void main() {
  group('gradeAppreciation', () {
    test('assigns the requested appreciation bands on a ten-point scale', () {
      expect(gradeAppreciation(10, 10), 'Très satisfaisante');
      expect(gradeAppreciation(9, 10), 'Très satisfaisante');
      expect(gradeAppreciation(8, 10), 'Satisfaisante');
      expect(gradeAppreciation(7, 10), 'Satisfaisante');
      expect(gradeAppreciation(6, 10), 'Moyen');
      expect(gradeAppreciation(5, 10), 'Moyen');
      expect(gradeAppreciation(4, 10), 'Insuffisant');
      expect(gradeAppreciation(3, 10), 'Insuffisant');
      expect(gradeAppreciation(2.99, 10), 'Très insuffisant');
    });

    test(
      'normalizes scores with a different maximum before classification',
      () {
        expect(gradeAppreciation(18, 20), 'Très satisfaisante');
        expect(gradeAppreciation(16, 20), 'Satisfaisante');
        expect(gradeAppreciation(12, 20), 'Moyen');
        expect(gradeAppreciation(8, 20), 'Insuffisant');
        expect(gradeAppreciation(4, 20), 'Très insuffisant');
      },
    );

    test('rejects a non-positive maximum score', () {
      expect(() => gradeAppreciation(5, 0), throwsArgumentError);
    });
  });
}
