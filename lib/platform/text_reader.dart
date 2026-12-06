import 'dart:io';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_tesseract_ocr/flutter_tesseract_ocr.dart';
import 'package:path_provider/path_provider.dart';

/// Reads the text on a scan, on this phone. Overridden in tests.
abstract interface class TextReader {
  bool get supported;

  /// The text in [jpeg], empty when there is none. [page] reads a whole
  /// page (a passport, a policy); otherwise a card's few blocks of text.
  Future<String> read(Uint8List jpeg, {bool page = false});
}

final textReaderProvider = Provider<TextReader>(
  (ref) => const TesseractTextReader(),
);

/// Tesseract with the English and Hebrew models bundled in the app (the
/// same as ZT Notes). Nothing is uploaded: the picture is written to the
/// app's own temporary folder for Tesseract to open, and deleted as soon
/// as it has been read.
class TesseractTextReader implements TextReader {
  const TesseractTextReader();

  @override
  bool get supported =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);

  @override
  Future<String> read(Uint8List jpeg, {bool page = false}) async {
    final dir = Directory('${(await getTemporaryDirectory()).path}/scan_text');
    await dir.create(recursive: true);
    final name = List.generate(
      16,
      (_) => Random.secure().nextInt(16).toRadixString(16),
    ).join();
    final file = File('${dir.path}/$name.jpg');
    try {
      await file.writeAsBytes(jpeg, flush: true);
      // 3 finds the layout of a page by itself; 11 finds scattered text,
      // which suits a card's number, name and date in separate places.
      return await FlutterTesseractOcr.extractText(
        file.path,
        language: 'eng+heb',
        args: {'psm': page ? '3' : '11', 'preserve_interword_spaces': '1'},
      );
    } finally {
      try {
        await file.delete();
      } on Object {
        // Already gone.
      }
    }
  }
}
