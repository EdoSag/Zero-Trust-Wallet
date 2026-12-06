import 'package:barcode_widget/barcode_widget.dart';

/// The barcode and QR code formats a wallet card can carry: what shop
/// tills, gates and boarding readers scan.
enum CodeFormat {
  qr('QR'),
  code128('Code 128'),
  code39('Code 39'),
  code93('Code 93'),
  ean13('EAN-13'),
  ean8('EAN-8'),
  upcA('UPC-A'),
  upcE('UPC-E'),
  itf('ITF'),
  codabar('Codabar'),
  pdf417('PDF417'),
  aztec('Aztec'),
  dataMatrix('Data Matrix');

  const CodeFormat(this.label);

  /// The format's own name, the same in every language.
  final String label;

  static CodeFormat? byName(Object? name) {
    for (final f in values) {
      if (f.name == name) return f;
    }
    return null;
  }

  /// Square codes (QR, Aztec, Data Matrix) as opposed to long bars.
  bool get square =>
      this == CodeFormat.qr ||
      this == CodeFormat.aztec ||
      this == CodeFormat.dataMatrix;

  /// Codes whose value is the number printed under the bars, which is
  /// usually the card's member number too.
  bool get linear => !square && this != CodeFormat.pdf417;

  Barcode get barcode => switch (this) {
    CodeFormat.qr => Barcode.qrCode(),
    CodeFormat.code128 => Barcode.code128(),
    CodeFormat.code39 => Barcode.code39(),
    CodeFormat.code93 => Barcode.code93(),
    CodeFormat.ean13 => Barcode.ean13(drawEndChar: true),
    CodeFormat.ean8 => Barcode.ean8(),
    CodeFormat.upcA => Barcode.upcA(),
    CodeFormat.upcE => Barcode.upcE(fallback: true),
    CodeFormat.itf => Barcode.itf(),
    CodeFormat.codabar => Barcode.codabar(),
    CodeFormat.pdf417 => Barcode.pdf417(),
    CodeFormat.aztec => Barcode.aztec(),
    CodeFormat.dataMatrix => Barcode.dataMatrix(),
  };

  /// Whether [value] can be drawn in this format (EAN needs digits of the
  /// right length, and so on).
  bool accepts(String value) => value.isNotEmpty && barcode.isValid(value);
}

/// A card's barcode or QR code: the value it holds and how it is drawn.
/// Kept in the item (`code`), so it is encrypted and synced with it.
class ItemCode {
  const ItemCode({required this.value, required this.format});

  final String value;
  final CodeFormat format;

  static ItemCode? fromJson(Object? json) {
    if (json is! Map) return null;
    final value = json['v'];
    final format = CodeFormat.byName(json['f']);
    if (value is! String || value.isEmpty || format == null) return null;
    return ItemCode(value: value, format: format);
  }

  Map<String, Object?> toJson() => {'v': value, 'f': format.name};

  @override
  bool operator ==(Object other) =>
      other is ItemCode && other.value == value && other.format == format;

  @override
  int get hashCode => Object.hash(value, format);
}
