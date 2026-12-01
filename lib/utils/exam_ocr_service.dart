import 'dart:typed_data';

import 'package:printing/printing.dart';
import 'package:syncfusion_flutter_pdf/pdf.dart';

import 'exam_parser.dart';
import 'ocr_backend_io.dart' if (dart.library.js_interop) 'ocr_backend_web.dart'
    as ocr;

/// Layanan ekstraksi teks dari gambar screenshot (ML Kit / Tesseract Web) dan PDF.
class ExamOcrService {
  ExamOcrService._();

  static Future<String> extractTextFromImageBytes(Uint8List bytes) =>
      ocr.recognizeImageBytes(bytes);

  static Future<String> extractTextFromPdfBytes(Uint8List bytes) async {
    final document = PdfDocument(inputBytes: bytes);
    final pageBuffer = StringBuffer();
    try {
      final extractor = PdfTextExtractor(document);
      for (var p = 0; p < document.pages.count; p++) {
        final lines = extractor.extractTextLines(
          startPageIndex: p,
          endPageIndex: p,
        );
        if (lines.isNotEmpty) {
          final grouped = ExamParser.groupLinesIntoRows([
            for (final l in lines) PositionedText(l.text, l.bounds),
          ]);
          pageBuffer.writeln(grouped);
        } else {
          pageBuffer.writeln(
            extractor.extractText(
              startPageIndex: p,
              endPageIndex: p,
              layoutText: true,
            ),
          );
        }
      }
    } finally {
      document.dispose();
    }

    final directText = pageBuffer.toString().trim();
    if (directText.replaceAll(RegExp(r'\s+'), '').length >= 15) {
      return directText;
    }

    // Fallback untuk PDF hasil scan/gambar: rasterize tiap halaman lalu jalankan OCR.
    final ocrBuffer = StringBuffer();
    var pageIndex = 0;
    await for (final raster in Printing.raster(bytes, dpi: 200)) {
      if (pageIndex >= 5) break;
      final pngBytes = await raster.toPng();
      final pageText = await extractTextFromImageBytes(pngBytes);
      if (pageText.trim().isNotEmpty) {
        ocrBuffer.writeln(pageText);
      }
      pageIndex++;
    }
    return ocrBuffer.toString().trim();
  }
}
