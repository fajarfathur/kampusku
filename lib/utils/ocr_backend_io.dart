import 'dart:io';
import 'dart:typed_data';

import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import 'package:path_provider/path_provider.dart';

import 'exam_parser.dart';

/// Implementasi OCR offline menggunakan Google ML Kit untuk platform IO (Android/iOS).
Future<String> recognizeImageBytes(Uint8List bytes) async {
  final tempDir = await getTemporaryDirectory();
  final tempFile = File(
    '${tempDir.path}/kampusku_ocr_${DateTime.now().microsecondsSinceEpoch}.png',
  );
  await tempFile.writeAsBytes(bytes, flush: true);

  final recognizer = TextRecognizer(script: TextRecognitionScript.latin);
  try {
    final input = InputImage.fromFilePath(tempFile.path);
    final recognized = await recognizer.processImage(input);
    final items = <PositionedText>[
      for (final block in recognized.blocks)
        for (final line in block.lines)
          PositionedText(line.text, line.boundingBox),
    ];
    final grouped = ExamParser.groupLinesIntoRows(items);
    return grouped.trim().isNotEmpty ? grouped : recognized.text;
  } finally {
    await recognizer.close();
    if (await tempFile.exists()) {
      await tempFile.delete();
    }
  }
}
