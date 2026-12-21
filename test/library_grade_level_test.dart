import 'package:flutter_test/flutter_test.dart';
import 'package:gestion_classe_pro/features/library/data/library_grade_level.dart';

void main() {
  test('normalizes class labels to the matching library group', () {
    expect(LibraryGradeLevel.fromClassName('CP1'), 'CP1');
    expect(LibraryGradeLevel.fromClassName('cm2 A'), 'CM2');
    expect(LibraryGradeLevel.fromClassName('Primaire'), isNull);
  });

  test('sorts grade groups in primary-school order', () {
    final levels = ['CM2', 'CE1', 'CP2', 'Inclusives', 'CP1']
      ..sort(LibraryGradeLevel.compare);

    expect(levels, ['CP1', 'CP2', 'CE1', 'CM2', 'Inclusives']);
  });

  test('maps each library level to its official Faso e-education page', () {
    const slugs = {
      'CP1': 'cp1',
      'CP2': 'cp2',
      'CE1': 'ce1',
      'CE2': 'ce2',
      'CM1': 'cm1',
      'CM2': 'cm2',
      'Inclusives': 'inclusives',
    };

    for (final entry in slugs.entries) {
      expect(
        LibraryGradeLevel.officialPage(entry.key),
        Uri.https(
          'www.fasoeducation.bf',
          '/espace-enseignants/fiches-aide-preparation/fiches-api-${entry.value}.html',
        ),
      );
    }
    expect(LibraryGradeLevel.officialPage('Autres ressources'), isNull);
  });

  test('links the fiche shortcut to the official resource index', () {
    expect(
      LibraryGradeLevel.officialIndexPage,
      Uri.https(
        'www.fasoeducation.bf',
        '/espace-enseignants/fiches-aide-preparation.html',
      ),
    );
  });
}
