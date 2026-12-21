import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

import 'student.dart';

/// Service de génération des documents scolaires (cartes et certificats).
class StudentDocumentsService {
  const StudentDocumentsService();

  /// Génère un PDF avec une carte recto et une page verso par élève.
  Future<Uint8List> genererCartes({
    required List<Student> eleves,
    required String nomEcole,
    String? adresse,
    String? tel,
  }) async {
    final document = pw.Document(title: 'Cartes scolaires - $nomEcole');

    for (final eleve in eleves) {
      // Recto
      document.addPage(
        pw.Page(
          pageFormat: PdfPageFormat(85.6 * PdfPageFormat.mm, 54 * PdfPageFormat.mm),
          margin: const pw.EdgeInsets.all(4),
          build: (context) {
            return pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Text(
                  nomEcole,
                  maxLines: 2,
                  style: const pw.TextStyle(
                    fontSize: 7,
                    fontWeight: pw.FontWeight.bold,
                  ),
                ),
                pw.SizedBox(height: 6),
                pw.Text(
                  'CARTE SCOLAIRE',
                  style: const pw.TextStyle(
                    fontSize: 6.5,
                    fontWeight: pw.FontWeight.bold,
                  ),
                ),
                pw.SizedBox(height: 4),
                pw.Text(
                  '${eleve.prenom} ${eleve.nom}',
                  style: const pw.TextStyle(fontSize: 8),
                ),
                pw.Text(
                  '${eleve.classe ?? ''}  •  ${eleve.anneeScolaire ?? ''}',
                  style: const pw.TextStyle(fontSize: 6),
                ),
                pw.Text(
                  'Matricule : ${eleve.matricule}',
                  style: const pw.TextStyle(fontSize: 6),
                ),
              ],
            );
          },
        ),
      );

      // Verso
      document.addPage(
        pw.Page(
          pageFormat: PdfPageFormat(85.6 * PdfPageFormat.mm, 54 * PdfPageFormat.mm),
          margin: const pw.EdgeInsets.all(4),
          build: (context) {
            return pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Container(
                  width: 20,
                  height: 20,
                  decoration: pw.BoxDecoration(
                    border: pw.Border.all(color: PdfColors.black),
                  ),
                  child: pw.BarcodeWidget(
                    barcode: pw.Barcode.qrCode(),
                    data: 'MAT:${eleve.matricule}',
                    width: 20,
                    height: 20,
                  ),
                ),
                pw.SizedBox(height: 6),
                pw.Text(
                  'CARTE PERSONNELLE, À RESTITUER EN CAS DE PERTE.',
                  style: const pw.TextStyle(fontSize: 5.5),
                ),
                if (adresse != null && adresse.isNotEmpty)
                  pw.Text('Adresse : $adresse',
                      style: const pw.TextStyle(fontSize: 5.5)),
                if (tel != null && tel.isNotEmpty)
                  pw.Text('Tél : $tel', style: const pw.TextStyle(fontSize: 5.5)),
              ],
            );
          },
        ),
      );
    }

    return document.save();
  }

  /// Génère un certificat de scolarité A4 par élève.
  Future<Uint8List> genererCertificats({
    required List<Student> eleves,
    required String nomEcole,
    required String ville,
    required String directeur,
    String? adresse,
    String? tel,
  }) async {
    final document = pw.Document(title: 'Certificats de scolarité - $nomEcole');
    final now = DateTime.now();
    final dateFormatee = DateFormat('dd/MM/yyyy', 'fr_FR').format(now);

    for (final eleve in eleves) {
      final numero = 'CS-${eleve.anneeScolaire ?? now.year}-${eleve.matricule}';
      document.addPage(
        pw.Page(
          pageFormat: PdfPageFormat.a4,
          margin: const pw.EdgeInsets.all(24),
          build: (context) {
            return pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Text(
                  nomEcole,
                  style: const pw.TextStyle(
                    fontSize: 16,
                    fontWeight: pw.FontWeight.bold,
                  ),
                ),
                pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.end,
                  children: [
                    pw.Text(
                      numero,
                      style: const pw.TextStyle(
                        fontSize: 8,
                        color: PdfColors.grey600,
                      ),
                    ),
                    pw.Container(
                      width: 14,
                      height: 14,
                      margin: const pw.EdgeInsets.only(top: 4),
                      decoration: pw.BoxDecoration(
                        border: pw.Border.all(color: PdfColors.black),
                      ),
                      child: pw.BarcodeWidget(
                        barcode: pw.Barcode.qrCode(),
                        data: numero,
                        width: 14,
                        height: 14,
                      ),
                    ),
                  ],
                ),
                pw.SizedBox(height: 24),
                pw.Text(
                  'CERTIFICAT DE SCOLARITÉ',
                  style: const pw.TextStyle(
                    fontSize: 18,
                    fontWeight: pw.FontWeight.bold,
                  ),
                  textAlign: pw.TextAlign.center,
                ),
                pw.SizedBox(height: 16),
                pw.Text(
                  'Je soussigné(e), $directeur, directeur(trice) de '
                  '$nomEcole, certifie que l\'élève '
                  '${eleve.prenom} ${eleve.nom}, '
                  'matricule ${eleve.matricule}, est régulièrement '
                  'inscrit(e) en classe de ${eleve.classe ?? ''} '
                  'pour l\'année scolaire ${eleve.anneeScolaire ?? ''}. '
                  'Ce certificat est délivré pour servir et valoir ce que de droit.',
                  style: const pw.TextStyle(fontSize: 12, height: 1.5),
                  textAlign: pw.TextAlign.justify,
                ),
                pw.SizedBox(height: 20),
                pw.Text(
                  'Fait à $ville, le $dateFormatee',
                  style: const pw.TextStyle(fontSize: 12),
                ),
                pw.SizedBox(height: 30),
                pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  children: [
                    pw.Container(
                      width: 60,
                      height: 2,
                      color: PdfColors.black,
                    ),
                    pw.Text(
                      'Signature et cachet du directeur',
                      style: const pw.TextStyle(fontSize: 9),
                      textAlign: pw.TextAlign.center,
                    ),
                  ],
                ),
              ],
            );
          },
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
}
