class ImportResultat {
  final String matricule;
  final String nom;
  final String prenoms;
  final String sexe;
  final String dateNaissance;
  final String lieuNaissance;
  final String classe;
  final String nomPere;
  final String nomMere;
  final String nomTuteur;
  final String telephoneTuteur;
  final String adresse;
  final Map<String, double> notes; // matière -> note
  final Map<String, String> appreciations; // matière -> appréciation
  final List<String> erreurs;

  const ImportResultat({
    required this.matricule,
    required this.nom,
    required this.prenoms,
    this.sexe = 'M',
    this.dateNaissance = '',
    this.lieuNaissance = '',
    required this.classe,
    this.nomPere = '',
    this.nomMere = '',
    this.nomTuteur = '',
    this.telephoneTuteur = '',
    this.adresse = '',
    this.notes = const {},
    this.appreciations = const {},
    this.erreurs = const [],
  });

  bool get estValide => matricule.isNotEmpty && nom.isNotEmpty && classe.isNotEmpty;
}

class ColonneMapping {
  final int index;
  final String champ;

  const ColonneMapping({required this.index, required this.champ});
}

class LignesBrutes {
  final List<List<String>> lignes;
  final bool hasHeader;

  const LignesBrutes({required this.lignes, this.hasHeader = true});
}
