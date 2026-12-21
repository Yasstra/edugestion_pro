abstract final class LibraryGradeLevel {
  static const inclusive = 'Inclusives';

  static const all = ['CP1', 'CP2', 'CE1', 'CE2', 'CM1', 'CM2', inclusive];

  static Uri get officialIndexPage => Uri.https(
    'www.fasoeducation.bf',
    '/espace-enseignants/fiches-aide-preparation.html',
  );

  static const _officialPagePaths = {
    'CP1': 'fiches-api-cp1.html',
    'CP2': 'fiches-api-cp2.html',
    'CE1': 'fiches-api-ce1.html',
    'CE2': 'fiches-api-ce2.html',
    'CM1': 'fiches-api-cm1.html',
    'CM2': 'fiches-api-cm2.html',
    inclusive: 'fiches-api-inclusives.html',
  };

  static Uri? officialPage(String level) {
    final path = _officialPagePaths[level];
    if (path == null) return null;
    return Uri.https(
      'www.fasoeducation.bf',
      '/espace-enseignants/fiches-aide-preparation/$path',
    );
  }

  static String? fromClassName(String className) {
    final normalized = className.trim().toUpperCase();
    for (final level in all) {
      if (normalized == level || normalized.startsWith('$level ')) {
        return level;
      }
    }
    return null;
  }

  static int compare(String a, String b) {
    final aIndex = all.indexOf(a);
    final bIndex = all.indexOf(b);
    if (aIndex == -1 && bIndex == -1) return a.compareTo(b);
    if (aIndex == -1) return 1;
    if (bIndex == -1) return -1;
    return aIndex.compareTo(bIndex);
  }
}
