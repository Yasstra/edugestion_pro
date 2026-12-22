import 'dart:typed_data';

import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

import '../../students/data/student.dart';
import 'assessments_repository.dart';
import 'grade_appreciation.dart';

/// Service de génération des bulletins de notes (A4, PDF).
class BulletinService {
  const BulletinService();

  /// Génère un bulletin de notes pour un élève.
  Future<Uint8List> genererBulletin({
    required Student student,
    required List<ReportLine> lines,
    required double average,
    required int rank,
    required int rankedStudents,
    required double classAverage,
    required String nomEcole,
    required String ville,
    required String directeur,
    String? adresse,
    String? tel,
  }) async {
    final document = pw.Document(title: 'Bulletin - ${student.fullName}');
    final now = DateTime.now();
    final dateFormatee = DateFormat('dd/MM/yyyy', 'fr_FR').format(now);
    final appreciation = gradeAppreciation(average, 10);

    document.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(24),
        build: (context) {
          return pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Row(
                children: [
                  pw.Expanded(
                    child: pw.Text(
                      nomEcole,
                      style: const pw.TextStyle(
                        fontSize: 16,
                        fontWeight: pw.FontWeight.bold,
                      ),
                    ),
                  ),
                  pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.end,
                    children: [
                      pw.Text(
                        'BULLETIN DE NOTES',
                        style: const pw.TextStyle(
                          fontSize: 10,
                          color: PdfColors.grey600,
                        ),
                      ),
                      pw.Text(
                        '${now.year}-${now.year + 1}',
                        style: const pw.TextStyle(
                          fontSize: 10,
                          color: PdfColors.grey600,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              if ((adresse ?? '').isNotEmpty || (tel ?? '').isNotEmpty)
                pw.Text(
                  '${adresse ?? ''} ${tel != null ? ' • $tel' : ''}'.trim(),
                  style: const pw.TextStyle(fontSize: 8, color: PdfColors.grey600),
                ),
              pw.SizedBox(height: 24),
              pw.Text(
                'BULLETIN DE NOTES',
                style: const pw.TextStyle(
                  fontSize: 20,
                  fontWeight: pw.FontWeight.bold,
                ),
                textAlign: pw.TextAlign.center,
              ),
              pw.SizedBox(height: 16),
              pw.Row(
                children: [
                  pw.Expanded(
                    child: pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.start,
                      children: [
                        pw.Text(
                          'Élève : ${student.prenom} ${student.nom}',
                          style: const pw.TextStyle(fontSize: 12),
                        ),
                        pw.Text(
                          'Matricule : ${student.matricule}',
                          style: const pw.TextStyle(fontSize: 12),
                        ),
                        pw.Text(
                          'Classe : ${student.classe ?? ''}  •  Année : ${student.anneeScolaire ?? ''}',
                          style: const pw.TextStyle(fontSize: 12),
                        ),
                      ],
                    ),
                  ),
                  pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.end,
                    children: [
                      pw.Text(
                        'Moyenne : ${average.toStringAsFixed(1)} / 10',
                        style: const pw.TextStyle(
                          fontSize: 12,
                          fontWeight: pw.FontWeight.bold,
                        ),
                      ),
                      pw.Text(
                        'Rang : $rank / $rankedStudents',
                        style: const pw.TextStyle(fontSize: 12),
                      ),
                    ],
                  ),
                ],
              ),
              pw.SizedBox(height: 20),
              // Tableau des notes
              pw.TableHelper.fromTextArray(
                context: context,
                data: [
                  ['Matière', 'Évaluation', 'Note', 'Sur', 'Appréciation'],
                  for (final line in lines)
                    [
                      line.subject,
                      line.assessmentTitle,
                      line.score.toStringAsFixed(1),
                      line.maxScore.toStringAsFixed(1),
                      line.appreciation,
                    ],
                ],
                columnWidths: {
                  0: pw.FixedColumnWidth(40),
                  1: pw.FixedColumnWidth(80),
                  2: pw.FixedColumnWidth(40),
                  3: pw.FixedColumnWidth(30),
                  4: pw.FixedColumnWidth(70),
                },
                cellStyle: const pw.TextStyle(fontSize: 9),
                headerStyle: const pw.TextStyle(
                  fontSize: 9,
                  fontWeight: pw.FontWeight.bold,
                ),
                headerDecoration: const pw.BoxDecoration(
                  color: PdfColors.grey300,
                ),
              ),
              pw.SizedBox(height: 20),
              // Résumé
              pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      pw.Text(
                        'Moyenne de la classe : ${classAverage.toStringAsFixed(1)} / 10',
                        style: const pw.TextStyle(fontSize: 9),
                      ),
                      pw.Text(
                        'Meilleure moyenne : ${gradeAppreciation(average, 10)}',
                        style: const pw.TextStyle(fontSize: 9),
                      ),
                    ],
                  ),
                  pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.end,
                    children: [
                      pw.Text(
                        'Appréciation : $appreciation',
                        style: const pw.TextStyle(
                          fontSize: 10,
                          fontWeight: pw.FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              pw.SizedBox(height: 40),
              pw.Text(
                'Fait à $ville, le $dateFormatee',
                style: const pw.TextStyle(fontSize: 10),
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

    return document.save();
  }

  /// Imprime un bulletin PDF.
  Future<void> imprimer({
    required Uint8List document,
    required String title,
  }) async {
    await Printing.layoutPdf(
      onLayout: (format) async => document,
      name: title,
    );
  }

  /// Partage un bulletin PDF.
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
