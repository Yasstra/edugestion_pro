import 'dart:typed_data';

import 'package:pdfrx/pdfrx.dart';

import 'lesson_plan_pdf_parser.dart';

export 'lesson_plan_pdf_parser.dart' show LessonPlanPdfDraft;

abstract final class LessonPlanPdfImporter {
  static Future<List<LessonPlanPdfDraft>> extract({
    required Uint8List bytes,
    required String sourceName,
  }) async {
    await pdfrxFlutterInitialize();
    final document = await PdfDocument.openData(bytes, sourceName: sourceName);
    try {
      final pages = <String>[];
      for (final page in document.pages) {
        pages.add((await page.loadStructuredText()).fullText);
      }
      return LessonPlanPdfDraft.fromPages(pages);
    } finally {
      await document.dispose();
    }
  }
}
