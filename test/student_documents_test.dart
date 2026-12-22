import 'package:flutter_test/flutter_test.dart';

import 'package:gestion_classe_pro/features/students/data/student.dart';
import 'package:gestion_classe_pro/features/students/data/student_documents_service.dart';

void main() {
  const service = StudentDocumentsService();

  Student eleveSansPhoto() => Student(
        id: 'e1',
        firstName: 'Marie',
        lastName: 'Dubois',
        registration: 'MAT-001',
        gender: StudentGender.girl,
        classe: 'CP1',
        anneeScolaire: '2026-2027',
      );

  Student eleveAvecPhoto() => Student(
        id: 'e2',
        firstName: 'Jean',
        lastName: 'Martin',
        registration: 'MAT-002',
        gender: StudentGender.boy,
        classe: 'CE1',
        anneeScolaire: '2026-2027',
        photoPath: 'chemin/inexistant.png',
      );

  group('genererCartes', () {
    test('retourne des octets non vides pour un eleve sans photo', () async {
      final pdf = await service.genererCartes(
        eleves: [eleveSansPhoto()],
        nomEcole: 'Ecole Test',
      );
      expect(pdf, isNotEmpty);
    });

    test('retourne des octets non vides pour un eleve avec photoPath', () async {
      final pdf = await service.genererCartes(
        eleves: [eleveAvecPhoto()],
        nomEcole: 'Ecole Test',
      );
      expect(pdf, isNotEmpty);
    });
  });

  group('genererCertificats', () {
    test('retourne des octets non vides pour un eleve sans photo', () async {
      final pdf = await service.genererCertificats(
        eleves: [eleveSansPhoto()],
        nomEcole: 'Ecole Test',
        ville: 'Ville',
        directeur: 'Directeur',
      );
      expect(pdf, isNotEmpty);
    });

    test('retourne des octets non vides pour un eleve avec photoPath', () async {
      final pdf = await service.genererCertificats(
        eleves: [eleveAvecPhoto()],
        nomEcole: 'Ecole Test',
        ville: 'Ville',
        directeur: 'Directeur',
      );
      expect(pdf, isNotEmpty);
    });
  });
}
