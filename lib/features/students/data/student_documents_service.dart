import 'dart:io';
import 'dart:typed_data';

import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

import 'school_pdf_service.dart';
import 'student.dart';

/// Service de génération des documents scolaires (cartes et certificats).
/// Le rendu PDF suit le modèle Burkina Faso (carte CR80 recto-verso +
/// certificat A4).
class StudentDocumentsService {
  const StudentDocumentsService();

  /// Génère un PDF contenant la carte scolaire recto-verso (CR80) par élève.
  Future<Uint8List> genererCartes({
    required List<Student> eleves,
    required String nomEcole,
    String? adresse,
    String? tel,
  }) async {
    final document = pw.Document(title: 'Cartes scolaires - $nomEcole');

    for (final eleve in eleves) {
      final data = _buildCardData(eleve, nomEcole: nomEcole, adresse: adresse, tel: tel);
      final bytes = await SchoolPdfService.buildCardOnlyPdf(data);
      document.addPage(
        pw.Page(
          pageFormat: PdfPageFormat(85.6 * PdfPageFormat.mm, 54 * PdfPageFormat.mm),
          margin: const pw.EdgeInsets.all(2.2 * PdfPageFormat.mm),
          build: (_) => pw.Image(pw.MemoryImage(bytes)),
        ),
      );
    }

    return document.save();
  }

  /// Génère un certificat de scolarité A4 portrait par élève.
  Future<Uint8List> genererCertificats({
    required List<Student> eleves,
    required String nomEcole,
    required String ville,
    required String directeur,
    String? adresse,
    String? tel,
  }) async {
    final document = pw.Document(title: 'Certificats de scolarité - $nomEcole');

    for (final eleve in eleves) {
      final data = _buildCertificateData(
        eleve,
        nomEcole: nomEcole,
        ville: ville,
        directeur: directeur,
        adresse: adresse,
        tel: tel,
      );
      final bytes = await SchoolPdfService.buildCertificateOnlyPdf(data);
      document.addPage(
        pw.Page(
          pageFormat: PdfPageFormat.a4,
          margin: const pw.EdgeInsets.all(24),
          build: (_) => pw.Image(pw.MemoryImage(bytes)),
        ),
      );
    }

    return document.save();
  }

  /// Imprime un document PDF via le système d'impression.
  Future<void> imprimer({
    required Uint8List document,
    required String title,
  }) async {
    await Printing.layoutPdf(
      onLayout: (format) async => document,
      name: title,
    );
  }

  /// Partage un document PDF via le système de partage.
  Future<void> partager({
    required Uint8List document,
    required String title,
  }) async {
    await Printing.sharePdf(
      bytes: document,
      filename: title,
    );
  }

  SchoolDocumentData _buildCardData(
    Student eleve, {
    required String nomEcole,
    String? adresse,
    String? tel,
  }) {
    return SchoolDocumentData(
      dreppnf: '',
      dpeppnf: '',
      ceb: '',
      commune: '',
      ville: '',
      etablissement: nomEcole,
      codeEcole: eleve.matricule,
      anneeScolaire: eleve.anneeScolaire ?? '',
      directeur: '',
      matricule: eleve.matricule,
      nom: eleve.nom,
      prenoms: eleve.prenom,
      sexe: eleve.gender == StudentGender.girl ? 'F' : 'M',
      dateNaissance: _dateOrNull(eleve.birthDate) ?? '',
      lieuNaissance: eleve.birthPlace,
      classe: eleve.classe ?? '',
      nomPere: '',
      nomMere: '',
      nomTuteur: eleve.guardianName,
      telephoneTuteur: eleve.guardianPhone,
      adresse: adresse ?? '',
      dateInscription: _dateOrNull(eleve.enrolledOn) ?? '',
      numeroActe: '001',
      photoBytes: _readPhotoBytes(eleve.photoPath),
    );
  }

  SchoolDocumentData _buildCertificateData(
    Student eleve, {
    required String nomEcole,
    required String ville,
    required String directeur,
    String? adresse,
    String? tel,
  }) {
    return SchoolDocumentData(
      dreppnf: '',
      dpeppnf: '',
      ceb: '',
      commune: '',
      ville: ville,
      etablissement: nomEcole,
      codeEcole: eleve.matricule,
      anneeScolaire: eleve.anneeScolaire ?? '',
      directeur: directeur,
      matricule: eleve.matricule,
      nom: eleve.nom,
      prenoms: eleve.prenom,
      sexe: eleve.gender == StudentGender.girl ? 'F' : 'M',
      dateNaissance: _dateOrNull(eleve.birthDate) ?? '',
      lieuNaissance: eleve.birthPlace,
      classe: eleve.classe ?? '',
      nomPere: '',
      nomMere: '',
      nomTuteur: eleve.guardianName,
      telephoneTuteur: eleve.guardianPhone,
      adresse: adresse ?? '',
      dateInscription: _dateOrNull(eleve.enrolledOn) ?? '',
      numeroActe: '001',
      photoBytes: _readPhotoBytes(eleve.photoPath),
    );
  }

  String? _dateOrNull(DateTime? value) {
    if (value == null) return null;
    return value.toIso8601String().substring(0, 10);
  }

  Uint8List? _readPhotoBytes(String? path) {
    if (path == null || path.isEmpty) return null;
    try {
      return File(path).readAsBytesSync();
    } catch (_) {
      return null;
    }
  }
}
