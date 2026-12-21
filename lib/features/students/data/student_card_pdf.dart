import 'dart:typed_data';

import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import 'student.dart';

String _date(DateTime? value) {
  if (value == null) return '-';
  final d = value.day.toString().padLeft(2, '0');
  final m = value.month.toString().padLeft(2, '0');
  return '$d/$m/${value.year}';
}

/// Genere des cartes scolaires (format carte 85,6 x 54 mm, 8 par page A4).
Future<Uint8List> buildStudentCardsPdf({
  required String schoolName,
  required String className,
  required String yearLabel,
  required List<Student> students,
  String directorName = '',
  Uint8List? logo,
}) async {
  final document = pw.Document(title: 'Cartes scolaires - $className');
  final cardWidth = 85.6 * PdfPageFormat.mm;
  final cardHeight = 54 * PdfPageFormat.mm;
  final logoImage = logo == null ? null : pw.MemoryImage(logo);

  pw.Widget card(Student student) {
    return pw.Container(
      width: cardWidth,
      height: cardHeight,
      padding: const pw.EdgeInsets.all(6),
      decoration: pw.BoxDecoration(
        border: pw.Border.all(color: PdfColors.blueGrey800, width: 0.8),
        borderRadius: pw.BorderRadius.circular(4),
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Row(
            children: [
              if (logoImage != null)
                pw.SizedBox(width: 22, height: 22, child: pw.Image(logoImage)),
              if (logoImage != null) pw.SizedBox(width: 5),
              pw.Expanded(
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Text(
                      schoolName,
                      maxLines: 2,
                      style: pw.TextStyle(
                        fontSize: 8,
                        fontWeight: pw.FontWeight.bold,
                      ),
                    ),
                    pw.Text(
                      'CARTE SCOLAIRE - $yearLabel',
                      style: const pw.TextStyle(fontSize: 6.5),
                    ),
                  ],
                ),
              ),
            ],
          ),
          pw.Divider(thickness: 0.5, height: 6),
          pw.Row(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Container(
                width: 52,
                height: 62,
                decoration: pw.BoxDecoration(
                  border: pw.Border.all(color: PdfColors.grey600, width: 0.5),
                ),
                alignment: pw.Alignment.center,
                child: pw.Text(
                  'PHOTO',
                  style: const pw.TextStyle(
                    fontSize: 6,
                    color: PdfColors.grey600,
                  ),
                ),
              ),
              pw.SizedBox(width: 6),
              pw.Expanded(
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Text(
                      student.fullName,
                      maxLines: 2,
                      style: pw.TextStyle(
                        fontSize: 9,
                        fontWeight: pw.FontWeight.bold,
                      ),
                    ),
                    pw.SizedBox(height: 2),
                    pw.Text(
                      'Matricule : ${student.registration.isEmpty ? '-' : student.registration}',
                      style: const pw.TextStyle(fontSize: 7),
                    ),
                    pw.Text(
                      'Ne(e) le : ${_date(student.birthDate)}',
                      style: const pw.TextStyle(fontSize: 7),
                    ),
                    pw.Text(
                      'a : ${student.birthPlace.isEmpty ? '-' : student.birthPlace}',
                      style: const pw.TextStyle(fontSize: 7),
                    ),
                    pw.Text(
                      'Classe : $className',
                      style: const pw.TextStyle(fontSize: 7),
                    ),
                    pw.Text(
                      'Parent : ${student.guardianPhone.isEmpty ? '-' : student.guardianPhone}',
                      style: const pw.TextStyle(fontSize: 7),
                    ),
                  ],
                ),
              ),
            ],
          ),
          pw.Spacer(),
          pw.Align(
            alignment: pw.Alignment.centerRight,
            child: pw.Text(
              directorName.isEmpty ? 'Le Directeur' : 'Le Directeur : $directorName',
              style: const pw.TextStyle(fontSize: 6),
            ),
          ),
        ],
      ),
    );
  }

  document.addPage(
    pw.MultiPage(
      pageFormat: PdfPageFormat.a4,
      margin: const pw.EdgeInsets.all(14),
      build: (context) => [
        pw.Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [for (final student in students) card(student)],
        ),
      ],
    ),
  );
  return document.save();
}
