import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:image/image.dart' as img;

/// A photo made ready to keep: turned upright, shrunk so its longest side
/// is at most [ScanImage.longSide], and saved again as JPEG with no EXIF
/// (no place, time or phone model).
class ScanImage {
  const ScanImage(this.bytes, this.width, this.height);

  final Uint8List bytes;
  final int width;
  final int height;

  /// Big enough to read the small print on a passport page.
  static const longSide = 2000;

  /// Null when [bytes] is not a picture.
  static Future<ScanImage?> prepare(Uint8List bytes) =>
      compute(_prepare, bytes);

  /// [rect] (in pixels of this image) cut out, then turned a quarter
  /// clockwise [turns] times.
  Future<ScanImage> crop(CropPixels rect, {int turns = 0}) =>
      compute(_crop, (bytes, rect, turns));

  /// The same picture a quarter turn clockwise.
  Future<ScanImage> rotate() => crop(CropPixels(0, 0, width, height), turns: 1);
}

/// A rectangle in whole pixels.
@immutable
class CropPixels {
  const CropPixels(this.x, this.y, this.width, this.height);
  final int x;
  final int y;
  final int width;
  final int height;

  @override
  bool operator ==(Object other) =>
      other is CropPixels &&
      other.x == x &&
      other.y == y &&
      other.width == width &&
      other.height == height;

  @override
  int get hashCode => Object.hash(x, y, width, height);

  @override
  String toString() => 'CropPixels($x, $y, $width x $height)';
}

Uint8List _encode(img.Image image) {
  image.exif = img.ExifData();
  return img.encodeJpg(image, quality: 85);
}

ScanImage? _prepare(Uint8List bytes) {
  var image = img.decodeImage(bytes);
  if (image == null) return null;
  image = img.bakeOrientation(image);
  final long = math.max(image.width, image.height);
  if (long > ScanImage.longSide) {
    image = image.width >= image.height
        ? img.copyResize(image, width: ScanImage.longSide)
        : img.copyResize(image, height: ScanImage.longSide);
  }
  return ScanImage(_encode(image), image.width, image.height);
}

ScanImage _crop((Uint8List, CropPixels, int) args) {
  final (bytes, r, turns) = args;
  var image = img.decodeImage(bytes)!;
  final x = r.x.clamp(0, image.width - 1);
  final y = r.y.clamp(0, image.height - 1);
  final w = r.width.clamp(1, image.width - x);
  final h = r.height.clamp(1, image.height - y);
  if (x != 0 || y != 0 || w != image.width || h != image.height) {
    image = img.copyCrop(image, x: x, y: y, width: w, height: h);
  }
  final t = turns % 4;
  if (t != 0) image = img.copyRotate(image, angle: 90 * t);
  return ScanImage(_encode(image), image.width, image.height);
}
