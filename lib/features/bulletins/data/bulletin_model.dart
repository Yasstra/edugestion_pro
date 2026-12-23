class LigneNote {
  final String discipline;
  final double bareme;
  final double note;
  final String appreciation;

  const LigneNote({
    required this.discipline,
    this.bareme = 10,
    required this.note,
    required this.appreciation,
  });
}

class DomaineBulletin {
  final String titre;
  final List<LigneNote> lignes;

  const DomaineBulletin({required this.titre, required this.lignes});

  double get sousTotal => lignes.fold(0, (sum, item) => sum + item.note);
  double get sousBareme => lignes.fold(0, (sum, item) => sum + item.bareme);
}

class BulletinData {
  final String dreppnf;
  final String ceb;
  final String ecole;
  final String anneeScolaire;
  final String trimestre;
  final String nomPrenom;
  final String dateLieuNaissance;
  final String sexe;
  final String matricule;
  final String classe;
  final int effectif;
  final List<DomaineBulletin> domaines;
  final double moyenneClasse;
  final int rang;
  final String mention;
  final String absences;
  final int retards;
  final String appreciationGlobale;
  final String titulaire;
  final String dateSignature;

  const BulletinData({
    required this.dreppnf,
    required this.ceb,
    required this.ecole,
    required this.anneeScolaire,
    required this.trimestre,
    required this.nomPrenom,
    required this.dateLieuNaissance,
    required this.sexe,
    required this.matricule,
    required this.classe,
    required this.effectif,
    required this.domaines,
    required this.moyenneClasse,
    required this.rang,
    required this.mention,
    required this.absences,
    required this.retards,
    required this.appreciationGlobale,
    required this.titulaire,
    required this.dateSignature,
  });

  double get totalPoints =>
      domaines.fold(0, (sum, d) => sum + d.sousTotal);

  double get totalBareme =>
      domaines.fold(0, (sum, d) => sum + d.sousBareme);

  double get moyenneSur10 =>
      totalBareme == 0 ? 0 : (totalPoints / totalBareme) * 10;
}
