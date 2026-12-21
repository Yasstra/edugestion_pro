String gradeAppreciation(double score, double maxScore) {
  if (maxScore <= 0) {
    throw ArgumentError.value(maxScore, 'maxScore', 'Must be greater than 0.');
  }

  final scoreOnTen = score / maxScore * 10;
  if (scoreOnTen >= 9) return 'Très satisfaisante';
  if (scoreOnTen >= 7) return 'Satisfaisante';
  if (scoreOnTen >= 5) return 'Moyen';
  if (scoreOnTen >= 3) return 'Insuffisant';
  return 'Très insuffisant';
}
