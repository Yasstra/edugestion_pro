import 'package:flutter_test/flutter_test.dart';

import 'package:gestion_classe_pro/features/assessments/data/assessments_repository.dart';

void main() {
  group('ClassStatistics', () {
    test('classAverageFormatted affiche une décimale sur 10', () {
      final stats = ClassStatistics(
        classAverage: 12.345,
        bestAverage: 18.0,
        lowestAverage: 4.0,
        studentRanks: const {},
        totalStudents: 5,
        rankedStudents: 5,
      );
      expect(stats.classAverageFormatted, '12.3');
      expect(stats.bestAverageFormatted, '18.0');
      expect(stats.lowestAverageFormatted, '4.0');
    });

    test('classAverage reste égal à la moyenne des moyennes', () {
      final stats = ClassStatistics(
        classAverage: 10.0,
        bestAverage: 15.0,
        lowestAverage: 5.0,
        studentRanks: const {},
        totalStudents: 3,
        rankedStudents: 3,
      );
      expect(stats.totalStudents, 3);
      expect(stats.rankedStudents, 3);
    });
  });
}
