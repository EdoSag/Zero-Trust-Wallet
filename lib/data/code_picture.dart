import 'dart:typed_data';

import 'package:barcode_widget/barcode_widget.dart';
import 'package:image/image.dart' as img;

import '../model/item_code.dart';

/// [code] drawn black on white as a PNG, with a quiet zone around it, for
/// the home screen widget (which cannot run Flutter). Pure Dart.
Uint8List codePicture(ItemCode code) {
  final square = code.format.square;
  final w = square ? 600 : 900;
  final h = square ? 600 : (code.format == CodeFormat.pdf417 ? 360 : 300);
  const margin = 40;
  final image = img.Image(width: w + 2 * margin, height: h + 2 * margin);
  img.fill(image, color: img.ColorRgb8(255, 255, 255));
  final black = img.ColorRgb8(0, 0, 0);
  for (final e in code.format.barcode.make(
    code.value,
    width: w.toDouble(),
    height: h.toDouble(),
  )) {
    if (e is! BarcodeBar || !e.black) continue;
    final x1 = margin + e.left.round();
    final y1 = margin + e.top.round();
    final x2 = margin + (e.left + e.width).round() - 1;
    final y2 = margin + (e.top + e.height).round() - 1;
    if (x2 < x1 || y2 < y1) continue;
    img.fillRect(image, x1: x1, y1: y1, x2: x2, y2: y2, color: black);
  }
  return img.encodePng(image);
}
