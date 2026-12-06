import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';

import 'item_code.dart';
import 'wallet_item.dart';

/// Reads an Apple Wallet pass (`.pkpass`: a zip with `pass.json`, pictures
/// and translations) into a new wallet item for the person to check and
/// save. Live updates (the pass's web service) are never used: the pass is
/// kept as imported.
abstract final class PkPass {
  /// Null when [bytes] is not a pass.
  static WalletItem? read(
    Uint8List bytes, {
    required String id,
    String language = 'en',
    DateTime? now,
  }) {
    final Archive zip;
    try {
      zip = ZipDecoder().decodeBytes(bytes);
    } on Object {
      return null;
    }
    final passFile = zip.findFile('pass.json');
    if (passFile == null) return null;
    final Object? decoded;
    try {
      decoded = jsonDecode(_text(passFile.content));
    } on Object {
      return null;
    }
    if (decoded is! Map) return null;
    final pass = decoded.cast<String, Object?>();
    final strings = _strings(zip, language);
    return _item(pass, strings, id: id, now: now ?? DateTime.now());
  }

  /// UTF-8, or UTF-16 with a byte order mark (how `pass.strings` files
  /// usually come).
  static String _text(List<int> bytes) {
    if (bytes.length >= 2 && bytes[0] == 0xFF && bytes[1] == 0xFE) {
      return _utf16(bytes.sublist(2), little: true);
    }
    if (bytes.length >= 2 && bytes[0] == 0xFE && bytes[1] == 0xFF) {
      return _utf16(bytes.sublist(2), little: false);
    }
    final text = utf8.decode(bytes, allowMalformed: true);
    return text.startsWith('﻿') ? text.substring(1) : text;
  }

  static String _utf16(List<int> b, {required bool little}) {
    final units = <int>[
      for (var i = 0; i + 1 < b.length; i += 2)
        little ? b[i] | (b[i + 1] << 8) : (b[i] << 8) | b[i + 1],
    ];
    return String.fromCharCodes(units);
  }

  /// `"key" = "value";` lines of the pass's translation for [language]
  /// (English when it has none).
  static Map<String, String> _strings(Archive zip, String language) {
    final file =
        zip.findFile('$language.lproj/pass.strings') ??
        zip.findFile('en.lproj/pass.strings');
    if (file == null) return const {};
    return parseStrings(_text(file.content));
  }

  static Map<String, String> parseStrings(String text) {
    String unescape(String s) => s.replaceAllMapped(
      RegExp(r'\\(.)'),
      (m) => switch (m[1]) {
        'n' => '\n',
        't' => '\t',
        _ => m[1]!,
      },
    );
    return {
      for (final m in RegExp(
        r'"((?:[^"\\]|\\.)*)"\s*=\s*"((?:[^"\\]|\\.)*)"\s*;',
      ).allMatches(text))
        unescape(m[1]!): unescape(m[2]!),
    };
  }

  static const _styles = [
    'boardingPass',
    'eventTicket',
    'storeCard',
    'coupon',
    'generic',
  ];

  static WalletItem? _item(
    Map<String, Object?> pass,
    Map<String, String> strings, {
    required String id,
    required DateTime now,
  }) {
    String loc(Object? v) {
      if (v == null) return '';
      final s = v is num ? _number(v) : '$v';
      return (strings[s] ?? s).trim();
    }

    final style = _styles.firstWhere((s) => pass[s] is Map, orElse: () => '');
    if (style.isEmpty) return null;
    final body = (pass[style] as Map).cast<String, Object?>();
    final fields = <_Field>[
      for (final group in const [
        'headerFields',
        'primaryFields',
        'secondaryFields',
        'auxiliaryFields',
        'backFields',
      ])
        if (body[group] is List)
          for (final f in body[group] as List)
            if (f is Map)
              _Field(
                key: '${f['key'] ?? ''}',
                label: loc(f['label']),
                value: _value(f, loc),
                group: group,
              ),
    ];
    final used = <_Field>{};
    _Field? find(List<String> words, {String? group}) {
      for (final f in fields) {
        if (used.contains(f) || f.value.isEmpty) continue;
        if (group != null && f.group != group) continue;
        final hay = '${f.key} ${f.label}'.toLowerCase();
        if (words.any(hay.contains)) {
          used.add(f);
          return f;
        }
      }
      return null;
    }

    final organisation = loc(pass['organizationName']);
    final description = loc(pass['description']);
    final code = _code(pass);
    final out = <String, String>{};
    ItemType type;
    switch (style) {
      case 'storeCard':
        type = ItemType.loyalty;
        out[WalletField.shop.name] = organisation;
        final number = [code?.altText, code?.value]
            .whereType<String>()
            .map((s) => s.replaceAll(' ', ''))
            .firstWhere(
              (s) => RegExp(r'^\d{4,}$').hasMatch(s),
              orElse: () => '',
            );
        // The name first: "Member" may label either.
        final name = find(['name', 'שם']);
        if (name != null) out[WalletField.memberName.name] = name.value;
        out[WalletField.memberNumber.name] = number.isNotEmpty
            ? number
            : (find([
                    'member',
                    'number',
                    'card',
                    'מספר',
                  ])?.value.replaceAll(RegExp(r'\D'), '') ??
                  '');
        final expires = _date(pass['expirationDate']);
        if (expires != null) {
          out[WalletField.expiryDate.name] = formatDate(expires);
        }
      default:
        type = ItemType.pass;
        out[WalletField.passKind.name] = switch (style) {
          'boardingPass' => 'boarding_pass',
          'eventTicket' => 'ticket',
          'coupon' => 'voucher',
          _ => 'other',
        };
        final when = _date(pass['relevantDate']) ?? _relevantDates(pass);
        final whenField = when == null
            ? find(['depart', 'date', 'time', 'boarding', 'when', 'תאריך'])
            : null;
        if (when != null) {
          out[WalletField.when.name] = formatDateTime(when);
        } else if (whenField != null) {
          out[WalletField.when.name] = whenField.value;
        }
        if (style == 'boardingPass') {
          final primary = [
            for (final f in fields)
              if (f.group == 'primaryFields' && f.value.isNotEmpty) f,
          ];
          if (primary.length >= 2) {
            used.addAll(primary.take(2));
            out[WalletField.place.name] =
                '${primary[0].value} → ${primary[1].value}';
          }
        } else {
          final place = find(['venue', 'location', 'place', 'address', 'מקום']);
          if (place != null) out[WalletField.place.name] = place.value;
        }
        final ref = find([
          'confirmation',
          'booking',
          'reservation',
          'pnr',
          'reference',
          'record',
          'order',
          'הזמנה',
        ]);
        if (ref != null) out[WalletField.reference.name] = ref.value;
        final seat = find(['seat', 'מושב']);
        if (seat != null) out[WalletField.seat.name] = seat.value;
    }
    final custom = <CustomField>[
      for (final f in fields)
        if (!used.contains(f) &&
            f.value.isNotEmpty &&
            // Terms and conditions on the back stay out.
            (f.group != 'backFields' || f.value.length <= 200))
          CustomField(label: f.label.isEmpty ? f.key : f.label, value: f.value),
    ];
    final logo = loc(pass['logoText']);
    return WalletItem(
      id: id,
      type: type,
      title: logo.isNotEmpty && logo != organisation
          ? '$organisation $logo'.trim()
          : organisation.isNotEmpty
          ? organisation
          : description,
      fields: {
        for (final e in out.entries)
          if (e.value.isNotEmpty) e.key: e.value,
      },
      custom: custom.take(20).toList(),
      note: description != organisation ? description : '',
      createdAt: now,
      code: code == null
          ? null
          : ItemCode(value: code.value, format: code.format),
    );
  }

  static String _number(num v) =>
      v == v.roundToDouble() ? v.toInt().toString() : v.toString();

  /// A field's value; dates in the stored form, on this phone's clock.
  static String _value(Map<Object?, Object?> f, String Function(Object?) loc) {
    final raw = f['value'];
    if (raw == null) return '';
    if (f['dateStyle'] != null || f['timeStyle'] != null) {
      final d = _date(raw);
      if (d != null) {
        final noTime = f['timeStyle'] == 'PKDateStyleNone';
        return noTime ? formatDate(d) : formatDateTime(d);
      }
    }
    return loc(raw);
  }

  static DateTime? _date(Object? v) {
    if (v is! String || v.isEmpty) return null;
    return DateTime.tryParse(v)?.toLocal();
  }

  static DateTime? _relevantDates(Map<String, Object?> pass) {
    final list = pass['relevantDates'];
    if (list is! List || list.isEmpty) return null;
    final first = list.first;
    if (first is! Map) return null;
    return _date(first['startDate'] ?? first['date']);
  }

  static _Code? _code(Map<String, Object?> pass) {
    final list = pass['barcodes'];
    final Object? raw = list is List && list.isNotEmpty
        ? list.first
        : pass['barcode'];
    if (raw is! Map) return null;
    final value = '${raw['message'] ?? ''}';
    if (value.isEmpty) return null;
    final format = switch ('${raw['format']}') {
      'PKBarcodeFormatQR' => CodeFormat.qr,
      'PKBarcodeFormatPDF417' => CodeFormat.pdf417,
      'PKBarcodeFormatAztec' => CodeFormat.aztec,
      'PKBarcodeFormatCode128' => CodeFormat.code128,
      _ => CodeFormat.qr,
    };
    if (!format.accepts(value)) return null;
    final alt = raw['altText'];
    return _Code(value, format, alt is String ? alt : null);
  }
}

class _Field {
  _Field({
    required this.key,
    required this.label,
    required this.value,
    required this.group,
  });
  final String key;
  final String label;
  final String value;
  final String group;
}

class _Code {
  _Code(this.value, this.format, this.altText);
  final String value;
  final CodeFormat format;
  final String? altText;
}
