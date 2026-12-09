import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';

/// A `.pkpass` file (a zip) with [pass] as `pass.json` and [strings] as
/// translations by language, written UTF-16 with a byte order mark as
/// Apple's tools write them.
Uint8List pkpass(
  Map<String, Object?> pass, {
  Map<String, Map<String, String>> strings = const {},
}) {
  final zip = Archive();
  final json = utf8.encode(jsonEncode(pass));
  zip.addFile(ArchiveFile('pass.json', json.length, json));
  for (final e in strings.entries) {
    final text = [
      for (final s in e.value.entries) '"${s.key}" = "${s.value}";',
    ].join('\n');
    final bytes = <int>[0xFF, 0xFE];
    for (final unit in text.codeUnits) {
      bytes
        ..add(unit & 0xFF)
        ..add(unit >> 8);
    }
    zip.addFile(
      ArchiveFile('${e.key}.lproj/pass.strings', bytes.length, bytes),
    );
  }
  return Uint8List.fromList(ZipEncoder().encode(zip));
}

final boardingPass = {
  'formatVersion': 1,
  'passTypeIdentifier': 'pass.com.example.air',
  'serialNumber': 'X1',
  'organizationName': 'Example Air',
  'description': 'Boarding pass',
  'relevantDate': '2027-03-01T10:30:00Z',
  'barcodes': [
    {
      'format': 'PKBarcodeFormatAztec',
      'message': 'M1LEVI/DANA EABC123 TLVLHRXX 0315 060Y012A0001 100',
      'messageEncoding': 'iso-8859-1',
    },
  ],
  'boardingPass': {
    'transitType': 'PKTransitTypeAir',
    'headerFields': [
      {'key': 'gate', 'label': 'GATE', 'value': 'B7'},
    ],
    'primaryFields': [
      {'key': 'origin', 'label': 'Tel Aviv', 'value': 'TLV'},
      {'key': 'destination', 'label': 'London', 'value': 'LHR'},
    ],
    'secondaryFields': [
      {'key': 'passenger', 'label': 'PASSENGER', 'value': 'Dana Levi'},
    ],
    'auxiliaryFields': [
      {'key': 'seat', 'label': 'seat_label', 'value': '12A'},
      {'key': 'confirmation', 'label': 'BOOKING', 'value': 'ABC123'},
      {'key': 'flight', 'label': 'FLIGHT', 'value': 'XX 315'},
    ],
    'backFields': [
      {'key': 'terms', 'label': 'Terms', 'value': 'x' * 400},
    ],
  },
};

final storeCard = {
  'formatVersion': 1,
  'organizationName': 'Super-Pharm',
  'description': 'Club card',
  'expirationDate': '2028-06-30T23:59:00+03:00',
  'barcode': {
    'format': 'PKBarcodeFormatCode128',
    'message': '778899001',
    'altText': '778 899 001',
  },
  'storeCard': {
    'primaryFields': [
      {'key': 'balance', 'label': 'Points', 'value': 1250},
    ],
    'secondaryFields': [
      {'key': 'name', 'label': 'Member', 'value': 'Dana Levi'},
    ],
  },
};
