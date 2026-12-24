import 'dart:typed_data';

import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

import 'bulletin_model.dart';

class BulletinPdfService {
  static String _fmt(double v) => v.toStringAsFixed(2).replaceAll('.', ',');
  static String _fmt1(double v) => v.toStringAsFixed(1).replaceAll('.', ',');

  static Future<Uint8List> buildPdf(BulletinData data) async {
    final doc = pw.Document();

    doc.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(18),
        build: (context) {
          return pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.stretch,
            children: [
              pw.Center(
                child: pw.Column(
                  children: [
                    pw.Text(
                      'BURKINA FASO',
                      style: pw.TextStyle(
                        fontSize: 11,
                        fontWeight: pw.FontWeight.bold,
                      ),
                    ),
                    pw.Text(
                      'Unité - Progrès - Justice',
                      style: const pw.TextStyle(fontSize: 8),
                    ),
                    pw.Text(
                      'La Patrie ou la Mort, nous Vaincrons',
                      style: pw.TextStyle(
                        fontSize: 8,
                        fontStyle: pw.FontStyle.italic,
                      ),
                    ),
                    pw.SizedBox(height: 3),
                    pw.Row(
                      mainAxisSize: pw.MainAxisSize.min,
                      children: [
                        pw.Container(
                          width: 22,
                          height: 4,
                          color: PdfColors.red700,
                        ),
                        pw.Container(
                          width: 22,
                          height: 4,
                          color: PdfColors.green700,
                        ),
                      ],
                    ),
                    pw.SizedBox(height: 5),
                    pw.Text(
                      "MINISTÈRE DE L'ÉDUCATION NATIONALE, DE L'ALPHABÉTISATION ET\nDE LA PROMOTION DES LANGUES NATIONALES (MENAPLN)",
                      textAlign: pw.TextAlign.center,
                      style: pw.TextStyle(
                        fontSize: 8,
                        fontWeight: pw.FontWeight.bold,
                      ),
                    ),
                    pw.Text(
                      'DIRECTION RÉGIONALE : ${data.dreppnf}',
                      style: const pw.TextStyle(fontSize: 7.5),
                    ),
                    pw.Text(
                      'CIRCONSCRIPTION D\'ÉDUCATION DE BASE (CEB) : ${data.ceb}',
                      style: const pw.TextStyle(fontSize: 7.5),
                    ),
                    pw.Text(
                      data.ecole,
                      style: pw.TextStyle(
                        fontSize: 8.5,
                        fontWeight: pw.FontWeight.bold,
                      ),
                    ),
                    pw.Text(
                      'ANNÉE SCOLAIRE : ${data.anneeScolaire}',
                      style: const pw.TextStyle(fontSize: 8),
                    ),
                  ],
                ),
              ),
              pw.SizedBox(height: 6),

              pw.Container(
                padding: const pw.EdgeInsets.symmetric(vertical: 4),
                decoration: pw.BoxDecoration(
                  border: pw.Border.all(color: PdfColors.black, width: 0.8),
                ),
                child: pw.Column(
                  children: [
                    pw.Text(
                      'BULLETIN DE NOTES - ENSEIGNEMENT PRIMAIRE',
                      style: pw.TextStyle(
                        fontSize: 10.5,
                        fontWeight: pw.FontWeight.bold,
                      ),
                    ),
                    pw.Text(
                      data.trimestre.toUpperCase(),
                      style: pw.TextStyle(
                        fontSize: 9,
                        fontWeight: pw.FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
              pw.SizedBox(height: 6),

              pw.Table(
                border: pw.TableBorder.all(width: 0.6),
                columnWidths: {
                  0: const pw.FlexColumnWidth(2.2),
                  1: const pw.FlexColumnWidth(1.2),
                  2: const pw.FlexColumnWidth(1.6),
                },
                children: [
                  pw.TableRow(
                    children: [
                      _cell('Nom et Prénom(s) : ${data.nomPrenom}', bold: true),
                      _cell('Matricule : ${data.matricule}'),
                      _cell('Sexe : ${data.sexe}'),
                    ],
                  ),
                  pw.TableRow(
                    children: [
                      _cell('Né(e) le : ${data.dateLieuNaissance}'),
                      _cell('Classe : ${data.classe}'),
                      _cell('Effectif : ${data.effectif} élèves'),
                    ],
                  ),
                ],
              ),
              pw.SizedBox(height: 6),

              pw.Table(
                border: pw.TableBorder.all(width: 0.6),
                columnWidths: {
                  0: const pw.FlexColumnWidth(3.1),
                  1: const pw.FlexColumnWidth(0.8),
                  2: const pw.FlexColumnWidth(0.8),
                  3: const pw.FlexColumnWidth(2.8),
                },
                children: [
                  pw.TableRow(
                    decoration: const pw.BoxDecoration(color: PdfColors.grey300),
                    children: [
                      _cell('Disciplines / Matières', bold: true, align: pw.TextAlign.center),
                      _cell('Barème', bold: true, align: pw.TextAlign.center),
                      _cell('Note', bold: true, align: pw.TextAlign.center),
                      _cell('Appréciation du Maître', bold: true, align: pw.TextAlign.center),
                    ],
                  ),
                  for (final domaine in data.domaines) ...[
                    pw.TableRow(
                      decoration: const pw.BoxDecoration(color: PdfColors.grey100),
                      children: [
                        pw.Padding(
                          padding: const pw.EdgeInsets.all(3),
                          child: pw.Text(
                            domaine.titre,
                            style: pw.TextStyle(
                              fontSize: 8,
                              fontWeight: pw.FontWeight.bold,
                              fontStyle: pw.FontStyle.italic,
                            ),
                          ),
                        ),
                        _cell(''),
                        _cell(''),
                        _cell(''),
                      ],
                    ),
                    for (final ligne in domaine.lignes)
                      pw.TableRow(
                        children: [
                          _cell('  ${ligne.discipline}'),
                          _cell('/ 10', align: pw.TextAlign.center),
                          _cell(_fmt1(ligne.note / ligne.bareme * 10), align: pw.TextAlign.center),
                          _cell(ligne.appreciation),
                        ],
                      ),
                  ],
                  pw.TableRow(
                    decoration: const pw.BoxDecoration(color: PdfColors.grey200),
                    children: [
                      _cell('TOTAL DES POINTS :', bold: true, align: pw.TextAlign.right),
                      _cell('/ ${data.domaines.fold(0, (s, d) => s + d.lignes.length * 10)}', bold: true, align: pw.TextAlign.center),
                      _cell(_fmt1(data.totalPoints / data.totalBareme * data.domaines.fold(0, (s, d) => s + d.lignes.length * 10)), bold: true, align: pw.TextAlign.center),
                      _cell(''),
                    ],
                  ),
                ],
              ),
              pw.SizedBox(height: 6),

              pw.Table(
                border: pw.TableBorder.all(width: 0.6),
                children: [
                  pw.TableRow(
                    children: [
                      _cell('Moyenne : ${_fmt(data.moyenneSur10)} / 10', bold: true),
                      _cell('Rang : ${data.rang}e / ${data.effectif}', bold: true),
                      _cell('Moyenne de classe : ${_fmt(data.moyenneClasse)}', bold: true),
                      _cell('Mention : ${data.mention}', bold: true),
                    ],
                  ),
                  pw.TableRow(
                    children: [
                      pw.Padding(
                        padding: const pw.EdgeInsets.all(4),
                        child: pw.Text(
                          'Absences : ${data.absences}   |   Retards : ${data.retards}',
                          style: const pw.TextStyle(fontSize: 8),
                        ),
                      ),
                    ],
                  ),
                  pw.TableRow(
                    children: [
                      pw.Padding(
                        padding: const pw.EdgeInsets.all(4),
                        child: pw.Text(
                          'Appréciation globale du maître : ${data.appreciationGlobale}',
                          style: const pw.TextStyle(fontSize: 8),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              pw.Spacer(),

              pw.Table(
                border: pw.TableBorder.all(width: 0.6),
                children: [
                  pw.TableRow(
                    children: [
                      _sigBlock('Le Titulaire de la Classe', data.titulaire, 'Date : ${data.dateSignature}'),
                      _sigBlock('Le Directeur de l\'École', '', 'Cachet & Signature :'),
                      _sigBlock('Le Parent / Tuteur', '', 'Signature :'),
                    ],
                  ),
                ],
              ),
            ],
          );
        },
      ),
    );

    return doc.save();
  }

  static pw.Widget _cell(
    String text, {
    bool bold = false,
    pw.TextAlign align = pw.TextAlign.left,
  }) {
    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(horizontal: 4, vertical: 2.5),
      child: pw.Text(
        text,
        textAlign: align,
        style: pw.TextStyle(
          fontSize: 7.8,
          fontWeight: bold ? pw.FontWeight.bold : pw.FontWeight.normal,
        ),
      ),
    );
  }

  static pw.Widget _sigBlock(String title, String centerText, String footer) {
    return pw.Container(
      height: 68,
      padding: const pw.EdgeInsets.all(5),
      child: pw.Column(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [
          pw.Text(
            title,
            textAlign: pw.TextAlign.center,
            style: pw.TextStyle(fontSize: 8, fontWeight: pw.FontWeight.bold),
          ),
          pw.Text(
            centerText,
            style: pw.TextStyle(fontSize: 10, fontStyle: pw.FontStyle.italic),
          ),
          pw.Align(
            alignment: pw.Alignment.centerLeft,
            child: pw.Text(footer, style: const pw.TextStyle(fontSize: 7.5)),
          ),
        ],
      ),
    );
  }

  static Future<void> openPreview(BulletinData data) async {
    await Printing.layoutPdf(
      onLayout: (_) => buildPdf(data),
      name: 'bulletin_${data.nomPrenom.replaceAll(' ', '_')}.pdf',
    );
  }
}
