import 'package:flutter/foundation.dart';
import 'package:image/image.dart' as img;
import 'package:zxing2/qrcode.dart';

/// The text of the QR code in a picture (a screenshot of a ticket, a photo
/// of a card), or null when none is found. Decoded on the phone, the same
/// way ZT Authenticator reads a picked QR code.
Future<String?> readQrFromImage(Uint8List bytes) => compute(_decodeQr, bytes);

String? _decodeQr(Uint8List bytes) {
  final decoded = img.decodeImage(bytes);
  if (decoded == null) return null;
  // Big photos are slow and no easier to read; shrink them first, then try
  // smaller still, which helps with blurry ones.
  for (final side in const [1200, 800, 500]) {
    var image = decoded;
    if (image.width > side || image.height > side) {
      image = image.width >= image.height
          ? img.copyResize(image, width: side)
          : img.copyResize(image, height: side);
    }
    final pixels = image
        .convert(numChannels: 4)
        .getBytes(order: img.ChannelOrder.abgr)
        .buffer
        .asInt32List();
    final source = RGBLuminanceSource(image.width, image.height, pixels);
    for (final binarizer in [
      HybridBinarizer(source),
      GlobalHistogramBinarizer(source),
    ]) {
      try {
        return QRCodeReader().decode(BinaryBitmap(binarizer)).text;
      } on Object {
        // Try the next way.
      }
    }
    if (decoded.width <= side && decoded.height <= side) break;
  }
  return null;
}
