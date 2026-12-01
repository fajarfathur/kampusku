import 'dart:js_interop';
import 'dart:typed_data';

@JS('kampuskuOcrImageBytes')
external JSPromise<JSString> _kampuskuOcrImageBytes(JSUint8Array bytes);

/// Implementasi OCR di browser menggunakan Tesseract.js (WebAssembly).
Future<String> recognizeImageBytes(Uint8List bytes) async {
  final result = await _kampuskuOcrImageBytes(bytes.toJS).toDart;
  return result.toDart;
}
