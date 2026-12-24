import 'dart:typed_data';

import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

/// Données nécessaires pour générer les documents scolaires (carte + certificat)
/// selon le modèle Burkina Faso.
class SchoolDocumentData {
  final String dreppnf;
  final String dpeppnf;
  final String ceb;
  final String commune;
  final String ville;
  final String etablissement;
  final String codeEcole;
  final String anneeScolaire;
  final String directeur;
  final String civiliteDirecteur;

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
  final String dateInscription;
  final String numeroActe;
  final Uint8List? photoBytes;

  const SchoolDocumentData({
    required this.dreppnf,
    required this.dpeppnf,
    required this.ceb,
    required this.commune,
    required this.ville,
    required this.etablissement,
    required this.codeEcole,
    required this.anneeScolaire,
    required this.directeur,
    this.civiliteDirecteur = 'Monsieur/Madame',
    required this.matricule,
    required this.nom,
    required this.prenoms,
    required this.sexe,
    required this.dateNaissance,
    required this.lieuNaissance,
    required this.classe,
    required this.nomPere,
    required this.nomMere,
    required this.nomTuteur,
    required this.telephoneTuteur,
    required this.adresse,
    required this.dateInscription,
    this.numeroActe = '001',
    this.photoBytes,
  });
}

class SchoolPdfService {
  static const _cr80 = PdfPageFormat(
    85.6 * PdfPageFormat.mm,
    54.0 * PdfPageFormat.mm,
    marginAll: 2.2 * PdfPageFormat.mm,
  );

  /// 1. Genere un PDF contenant la carte scolaire recto-verso (CR80)
  ///    et le certificat de scolarite (A4).
  static Future<Uint8List> buildCombinedPdf(SchoolDocumentData d) async {
    final doc = pw.Document();
    doc.addPage(pw.Page(pageFormat: _cr80, build: (_) => _buildCardFront(d)));
    doc.addPage(pw.Page(pageFormat: _cr80, build: (_) => _buildCardBack(d)));
    doc.addPage(pw.Page(
      pageFormat: PdfPageFormat.a4,
      margin: const pw.EdgeInsets.all(24),
      build: (_) => _buildCertificate(d),
    ));
    return doc.save();
  }

  /// 2. Genere uniquement la carte scolaire recto-verso (CR80).
  static Future<Uint8List> buildCardOnlyPdf(SchoolDocumentData d) async {
    final doc = pw.Document();
    doc.addPage(pw.Page(pageFormat: _cr80, build: (_) => _buildCardFront(d)));
    doc.addPage(pw.Page(pageFormat: _cr80, build: (_) => _buildCardBack(d)));
    return doc.save();
  }

  /// 3. Genere uniquement le certificat de scolarite (A4).
  static Future<Uint8List> buildCertificateOnlyPdf(SchoolDocumentData d) async {
    final doc = pw.Document();
    doc.addPage(pw.Page(
      pageFormat: PdfPageFormat.a4,
      margin: const pw.EdgeInsets.all(24),
      build: (_) => _buildCertificate(d),
    ));
    return doc.save();
  }

  static pw.Widget _buildCardFront(SchoolDocumentData d) {
    return pw.Container(
      decoration: pw.BoxDecoration(
        border: pw.Border.all(color: PdfColors.green800, width: 1.2),
        borderRadius: pw.BorderRadius.circular(4),
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.stretch,
        children: [
          pw.Container(
            color: PdfColors.green900,
            padding: const pw.EdgeInsets.symmetric(horizontal: 6, vertical: 3),
            child: pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [
                pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Text(
                      'BURKINA FASO',
                      style: pw.TextStyle(
                        color: PdfColors.white,
                        fontSize: 7.5,
                        fontWeight: pw.FontWeight.bold,
                      ),
                    ),
                    pw.Text(
                      'La Patrie ou la Mort, Nous Vaincrons',
                      style: const pw.TextStyle(
                        color: PdfColors.amber200,
                        fontSize: 4.8,
                      ),
                    ),
                  ],
                ),
                pw.Text(
                  d.anneeScolaire,
                  style: pw.TextStyle(
                    color: PdfColors.amber300,
                    fontSize: 6.5,
                    fontWeight: pw.FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
          pw.Center(
            child: pw.Padding(
              padding: const pw.EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              child: pw.Text(
                'DREPPNF: ${d.dreppnf} | DPEPPNF: ${d.dpeppnf} | CEB: ${d.ceb}',
                style: const pw.TextStyle(fontSize: 4.8, color: PdfColors.grey800),
                maxLines: 1,
                textAlign: pw.TextAlign.center,
              ),
            ),
          ),
          pw.Center(
            child: pw.Text(
              d.etablissement.toUpperCase(),
              style: pw.TextStyle(
                fontSize: 6.5,
                fontWeight: pw.FontWeight.bold,
                color: PdfColors.red900,
              ),
            ),
          ),
          pw.SizedBox(height: 2),
          pw.Expanded(
            child: pw.Padding(
              padding: const pw.EdgeInsets.symmetric(horizontal: 6),
              child: pw.Row(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Container(
                    width: 46,
                    height: 58,
                    decoration: pw.BoxDecoration(
                      border: pw.Border.all(color: PdfColors.grey600, width: 0.8),
                      color: PdfColors.grey200,
                    ),
                    child: d.photoBytes != null
                        ? pw.Image(pw.MemoryImage(d.photoBytes!), fit: pw.BoxFit.cover)
                        : pw.Center(
                            child: pw.Text('PHOTO', style: const pw.TextStyle(fontSize: 6)),
                          ),
                  ),
                  pw.SizedBox(width: 6),
                  pw.Expanded(
                    child: pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.start,
                      mainAxisAlignment: pw.MainAxisAlignment.spaceEvenly,
                      children: [
                        pw.Text('Nom : ${d.nom}', style: pw.TextStyle(fontSize: 6.5, fontWeight: pw.FontWeight.bold)),
                        pw.Text('Prenom(s) : ${d.prenoms}', style: const pw.TextStyle(fontSize: 6.2)),
                        pw.Text('Ne(e) le : ${d.dateNaissance} a ${d.lieuNaissance}', style: const pw.TextStyle(fontSize: 5.8)),
                        pw.Text('Sexe : ${d.sexe}   |   Classe : ${d.classe}', style: const pw.TextStyle(fontSize: 5.8)),
                        pw.Text('Matricule : ${d.matricule}', style: pw.TextStyle(fontSize: 6, fontWeight: pw.FontWeight.bold)),
                        pw.Text('Pere : ${d.nomPere} | Mere : ${d.nomMere}', style: const pw.TextStyle(fontSize: 5.4)),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  static pw.Widget _buildCardBack(SchoolDocumentData d) {
    final qrPayload = 'BF|${d.codeEcole}|${d.anneeScolaire}|${d.matricule}|${d.nom}';
    return pw.Container(
      padding: const pw.EdgeInsets.all(6),
      decoration: pw.BoxDecoration(
        border: pw.Border.all(color: PdfColors.green800, width: 1.2),
        borderRadius: pw.BorderRadius.circular(4),
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.stretch,
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [
          pw.Text(
            'CARTE SCOLAIRE - ATTESTATION & URGENCES',
            textAlign: pw.TextAlign.center,
            style: pw.TextStyle(fontSize: 6.5, fontWeight: pw.FontWeight.bold, color: PdfColors.green900),
          ),
          pw.Text(
            'Le/La titulaire est regulierement inscrit(e) en ${d.classe} pour l\'annee ${d.anneeScolaire}.',
            style: const pw.TextStyle(fontSize: 5.8),
          ),
          pw.Text(
            'Urgence : ${d.nomTuteur} (${d.telephoneTuteur}) - ${d.adresse}',
            style: const pw.TextStyle(fontSize: 5.6),
          ),
          pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            crossAxisAlignment: pw.CrossAxisAlignment.end,
            children: [
              pw.BarcodeWidget(
                barcode: pw.Barcode.qrCode(),
                data: qrPayload,
                width: 38,
                height: 38,
              ),
              pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.end,
                children: [
                  pw.Text('Le/La Directeur(trice)', style: pw.TextStyle(fontSize: 6, fontWeight: pw.FontWeight.bold)),
                  pw.SizedBox(height: 14),
                  pw.Text(d.directeur, style: const pw.TextStyle(fontSize: 5.8)),
                ],
              ),
            ],
          ),
          pw.Text(
            'Carte strictement personnelle et incessible.',
            textAlign: pw.TextAlign.center,
            style: const pw.TextStyle(fontSize: 5, color: PdfColors.grey700),
          ),
        ],
      ),
    );
  }

  static pw.Widget _buildCertificate(SchoolDocumentData d) {
    final anneeCourte = d.anneeScolaire.replaceAll('/', '-');
    final now = DateTime.now();
    final dateStr = '${now.day.toString().padLeft(2, '0')}/${now.month.toString().padLeft(2, '0')}/${now.year}';
    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.stretch,
      children: [
        pw.Row(
          mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Text('MINISTERE DE L\'ENSEIGNEMENT DE BASE,', style: pw.TextStyle(fontSize: 8.5, fontWeight: pw.FontWeight.bold)),
                pw.Text('DE L\'ALPHABETISATION ET DE LA PROMOTION', style: pw.TextStyle(fontSize: 8.5, fontWeight: pw.FontWeight.bold)),
                pw.Text('DES LANGUES NATIONALES', style: pw.TextStyle(fontSize: 8.5, fontWeight: pw.FontWeight.bold)),
                pw.SizedBox(height: 4),
                pw.Text('DREPPNF : ${d.dreppnf}', style: const pw.TextStyle(fontSize: 8.5)),
                pw.Text('DPEPPNF : ${d.dpeppnf}', style: const pw.TextStyle(fontSize: 8.5)),
                pw.Text('CEB : ${d.ceb}', style: const pw.TextStyle(fontSize: 8.5)),
                pw.Text('Ecole : ${d.etablissement}', style: pw.TextStyle(fontSize: 8.5, fontWeight: pw.FontWeight.bold)),
                pw.Text('N° ${d.numeroActe} / ${d.codeEcole} / $anneeCourte', style: const pw.TextStyle(fontSize: 8.5)),
              ],
            ),
            pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.center,
              children: [
                pw.Text('BURKINA FASO', style: pw.TextStyle(fontSize: 10, fontWeight: pw.FontWeight.bold)),
                pw.Text('La Patrie ou la Mort,', style: pw.TextStyle(fontSize: 8.5, fontStyle: pw.FontStyle.italic)),
                pw.Text('Nous Vaincrons', style: pw.TextStyle(fontSize: 8.5, fontStyle: pw.FontStyle.italic)),
              ],
            ),
          ],
        ),
        pw.SizedBox(height: 28),
        pw.Center(
          child: pw.Container(
            padding: const pw.EdgeInsets.symmetric(horizontal: 18, vertical: 6),
            decoration: pw.BoxDecoration(border: pw.Border.all(width: 1.5)),
            child: pw.Text('CERTIFICAT DE SCOLARITE', style: pw.TextStyle(fontSize: 15, fontWeight: pw.FontWeight.bold)),
          ),
        ),
        pw.SizedBox(height: 8),
        pw.Center(child: pw.Text('Annee scolaire : ${d.anneeScolaire}', style: const pw.TextStyle(fontSize: 11))),
        pw.SizedBox(height: 24),
        pw.Text(
          'Je soussigne(e), ${d.civiliteDirecteur} ${d.directeur}, Directeur(trice) de ${d.etablissement}, commune de ${d.commune}, certifie que :',
          style: const pw.TextStyle(fontSize: 11, lineSpacing: 4),
        ),
        pw.SizedBox(height: 14),
        pw.Text('• Nom et Prenom(s) : ${d.nom} ${d.prenoms}', style: pw.TextStyle(fontSize: 11, fontWeight: pw.FontWeight.bold)),
        pw.Text('• Ne(e) le : ${d.dateNaissance} a ${d.lieuNaissance}', style: const pw.TextStyle(fontSize: 11)),
        pw.Text('• Fils / Fille de : ${d.nomPere} et de ${d.nomMere}', style: const pw.TextStyle(fontSize: 11)),
        pw.Text('• Matricule / Registre : ${d.matricule}', style: const pw.TextStyle(fontSize: 11)),
        pw.SizedBox(height: 12),
        pw.Text(
          'est regulierement inscrit(e) dans l\'etablissement depuis le ${d.dateInscription} et frequente assidument en classe de ${d.classe}.',
          style: const pw.TextStyle(fontSize: 11, lineSpacing: 4),
        ),
        pw.SizedBox(height: 12),
        pw.Text(
          'En foi de quoi, le present certificat lui est delivre pour servir et valoir ce que de droit.',
          style: const pw.TextStyle(fontSize: 11),
        ),
        pw.Spacer(),
        pw.Row(
          mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
          crossAxisAlignment: pw.CrossAxisAlignment.end,
          children: [
            pw.BarcodeWidget(
              barcode: pw.Barcode.qrCode(),
              data: 'CERT|${d.codeEcole}|${d.numeroActe}|${d.matricule}|${d.anneeScolaire}',
              width: 72,
              height: 72,
            ),
            pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.center,
              children: [
                pw.Text('Fait a ${d.ville}, le $dateStr', style: const pw.TextStyle(fontSize: 10.5)),
                pw.SizedBox(height: 6),
                pw.Text('Le / La Directeur(trice)', style: pw.TextStyle(fontSize: 10.5, fontWeight: pw.FontWeight.bold)),
                pw.SizedBox(height: 46),
                pw.Text(d.directeur, style: pw.TextStyle(fontSize: 10.5, fontWeight: pw.FontWeight.bold)),
              ],
            ),
          ],
        ),
        pw.SizedBox(height: 16),
        pw.Text(
          'NB : Toute rature ou surcharge entraine la nullite du present document.',
          style: const pw.TextStyle(fontSize: 8.5, color: PdfColors.grey700),
        ),
      ],
    );
  }

  static Future<void> printOrShare(SchoolDocumentData data) async {
    final bytes = await buildCombinedPdf(data);
    await Printing.layoutPdf(onLayout: (_) async => bytes);
  }

  static Future<void> printCardOnly(SchoolDocumentData data) async {
    final bytes = await buildCardOnlyPdf(data);
    await Printing.layoutPdf(onLayout: (_) async => bytes);
  }

  static Future<void> printCertificateOnly(SchoolDocumentData data) async {
    final bytes = await buildCertificateOnlyPdf(data);
    await Printing.layoutPdf(onLayout: (_) async => bytes);
  }
}
