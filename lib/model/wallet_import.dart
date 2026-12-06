import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';

import 'card_number.dart';
import 'item_code.dart';
import 'wallet_item.dart';

/// Where an import came from.
enum ImportSource { protonPass, bitwarden, catima }

/// Why a file couldn't be imported.
enum ImportProblem {
  /// Not an export the Wallet knows.
  unknown,

  /// An encrypted export (Proton Pass with a PGP passphrase, Bitwarden
  /// "password protected" or account restricted). Export again without it.
  encryptedExport,

  /// A Catima export with a password: ask for it and try again.
  needsPassword,

  /// The password for a Catima export is wrong.
  wrongPassword,

  /// A known export, but with no payment or loyalty cards in it.
  nothingToImport,
}

class ImportFailed implements Exception {
  const ImportFailed(this.problem);
  final ImportProblem problem;

  @override
  String toString() => 'ImportFailed($problem)';
}

/// A picture that came with an imported card (Catima's front and back).
class ImportedImage {
  const ImportedImage(this.bytes, this.side);
  final Uint8List bytes;
  final ScanSide side;
}

/// One card from an export, ready to save. The security code is kept apart:
/// it goes to this phone only (see `CardCodes`), never into the item.
class ImportedItem {
  const ImportedItem({
    required this.item,
    this.cvv,
    this.folder,
    this.images = const [],
  });

  final WalletItem item;
  final String? cvv;

  /// The name of the folder (a Catima group) it belongs in, or null.
  final String? folder;
  final List<ImportedImage> images;

  /// What makes two cards the same, to skip ones already in the Wallet: a
  /// payment card's number, a loyalty card's shop and member number.
  String get sameAs => sameKey(item);

  static String sameKey(WalletItem item) => switch (item.type) {
    ItemType.payment =>
      'card:${CardNumber.digits(item.field(WalletField.cardNumber))}',
    ItemType.loyalty =>
      'loyalty:${item.field(WalletField.shop).trim().toLowerCase()}:'
          '${item.field(WalletField.memberNumber).trim()}',
    _ => 'item:${item.id}',
  };
}

/// What was found in an export.
class ImportResult {
  const ImportResult(this.source, this.items, {this.leftOut = 0});

  final ImportSource source;
  final List<ImportedItem> items;

  /// Entries that were not cards (logins, notes, identities) or were in the
  /// export's trash, so were left out.
  final int leftOut;

  int get paymentCards =>
      items.where((i) => i.item.type == ItemType.payment).length;
  int get loyaltyCards =>
      items.where((i) => i.item.type == ItemType.loyalty).length;
}

/// WL5: reads card exports from other apps, on the phone. Only payment
/// cards (Proton Pass, Bitwarden) and loyalty cards (Catima) are taken;
/// passwords, logins and notes in those files are never read into the
/// Wallet.
///
/// - Proton Pass: the unencrypted JSON export (`.zip` with
///   `Proton Pass/data.json`, or the `.json` itself), items of type
///   `creditCard`.
/// - Bitwarden: the unencrypted `.json` export, items of type 3 (card).
///   Bitwarden's CSV has no cards.
/// - Catima: the `.zip` export (with or without its password), or its
///   `catima.csv`; card pictures come along as front and back scans, groups
///   as folders.
abstract final class WalletImport {
  /// Reads [bytes] (a file called [name]). [newId] gives each item its id;
  /// [password] opens a Catima export that has one. Throws [ImportFailed].
  static ImportResult read(
    String name,
    Uint8List bytes, {
    required String Function() newId,
    String? password,
    String balanceLabel = 'Balance',
    String validFromLabel = 'Valid from',
    DateTime? now,
  }) {
    _now = now ?? DateTime.now();
    final labels = (balance: balanceLabel, validFrom: validFromLabel);
    if (_isZip(bytes)) {
      return _zip(bytes, newId, password, labels);
    }
    final text = _text(bytes);
    if (text == null) throw const ImportFailed(ImportProblem.unknown);
    final trimmed = text.trimLeft();
    if (trimmed.startsWith('{')) {
      final Object? json;
      try {
        json = jsonDecode(trimmed);
      } on FormatException {
        throw const ImportFailed(ImportProblem.unknown);
      }
      if (json is! Map) throw const ImportFailed(ImportProblem.unknown);
      return _json(json.cast<String, Object?>(), newId);
    }
    if (trimmed.startsWith('-----BEGIN PGP')) {
      throw const ImportFailed(ImportProblem.encryptedExport);
    }
    final catima = _catimaCsv(text, newId, const {}, labels);
    if (catima != null) return catima;
    throw const ImportFailed(ImportProblem.unknown);
  }

  /// When this import was made: each item's `createdAt`.
  static DateTime _now = DateTime.now();

  static bool _isZip(Uint8List b) =>
      b.length > 4 && b[0] == 0x50 && b[1] == 0x4b && b[2] == 3 && b[3] == 4;

  static String? _text(Uint8List bytes) {
    try {
      var s = utf8.decode(bytes);
      if (s.startsWith('﻿')) s = s.substring(1);
      return s;
    } on FormatException {
      return null;
    }
  }

  static ImportResult _zip(
    Uint8List bytes,
    String Function() newId,
    String? password,
    _Labels labels,
  ) {
    final Archive zip;
    try {
      zip = ZipDecoder().decodeBytes(bytes, password: password);
    } on ArchiveException {
      throw ImportFailed(
        password == null
            ? ImportProblem.needsPassword
            : ImportProblem.wrongPassword,
      );
    } on Object {
      throw const ImportFailed(ImportProblem.unknown);
    }
    Uint8List? read(ArchiveFile f) {
      try {
        return f.readBytes();
      } on ArchiveException {
        throw ImportFailed(
          password == null
              ? ImportProblem.needsPassword
              : ImportProblem.wrongPassword,
        );
      }
    }

    ArchiveFile? named(bool Function(String) test) {
      for (final f in zip.files) {
        if (f.isFile && test(f.name)) return f;
      }
      return null;
    }

    final csv = named((n) => n.split('/').last == 'catima.csv');
    if (csv != null) {
      final data = read(csv);
      final text = data == null ? null : _text(data);
      if (text == null) throw const ImportFailed(ImportProblem.unknown);
      final images = <String, Uint8List>{};
      for (final f in zip.files) {
        final base = f.name.split('/').last;
        if (f.isFile &&
            RegExp(r'^card_\d+_(front|back)\.png$').hasMatch(base)) {
          final b = read(f);
          if (b != null && b.isNotEmpty) images[base] = b;
        }
      }
      final result = _catimaCsv(text, newId, images, labels);
      if (result == null) throw const ImportFailed(ImportProblem.unknown);
      return result;
    }
    final data = named((n) => n.endsWith('data.json'));
    if (data != null) {
      final b = read(data);
      final text = b == null ? null : _text(b);
      if (text == null) throw const ImportFailed(ImportProblem.unknown);
      final Object? json;
      try {
        json = jsonDecode(text);
      } on FormatException {
        throw const ImportFailed(ImportProblem.unknown);
      }
      if (json is! Map) throw const ImportFailed(ImportProblem.unknown);
      return _json(json.cast<String, Object?>(), newId);
    }
    if (named((n) => n.endsWith('.pgp')) != null) {
      throw const ImportFailed(ImportProblem.encryptedExport);
    }
    throw const ImportFailed(ImportProblem.unknown);
  }

  static ImportResult _json(Map<String, Object?> json, String Function() id) {
    if (json['encrypted'] == true) {
      throw const ImportFailed(ImportProblem.encryptedExport);
    }
    if (json['vaults'] is Map) return _proton(json, id);
    if (json['items'] is List) return _bitwarden(json, id);
    throw const ImportFailed(ImportProblem.unknown);
  }

  // ---- Proton Pass ---------------------------------------------------------

  static ImportResult _proton(Map<String, Object?> json, String Function() id) {
    final out = <ImportedItem>[];
    var leftOut = 0;
    for (final vault in (json['vaults']! as Map).values) {
      if (vault is! Map) continue;
      final items = vault['items'];
      if (items is! List) continue;
      for (final raw in items) {
        if (raw is! Map) continue;
        final data = raw['data'];
        // State 2 is Proton Pass's trash.
        if (data is! Map || data['type'] != 'creditCard' || raw['state'] == 2) {
          leftOut++;
          continue;
        }
        final meta = data['metadata'] is Map ? data['metadata'] as Map : {};
        final c = data['content'] is Map ? data['content'] as Map : {};
        final card = _card(
          id: id,
          title: _s(meta['name']),
          holder: _s(c['cardholderName']),
          number: _s(c['number']),
          expiry: _protonExpiry(_s(c['expirationDate'])),
          note: _s(meta['note']),
          cvv: _s(c['verificationNumber']),
          pinned: raw['pinned'] == true,
        );
        if (card == null) {
          leftOut++;
        } else {
          out.add(card);
        }
      }
    }
    return _done(ImportSource.protonPass, out, leftOut);
  }

  /// Proton Pass writes `YYYY-MM` (older versions `MMYYYY`).
  static String _protonExpiry(String raw) {
    final t = raw.trim();
    var m = RegExp(r'^(\d{4})-(\d{1,2})$').firstMatch(t);
    if (m != null) return _expiry(m[2]!, m[1]!);
    m = RegExp(r'^(\d{2})(\d{4})$').firstMatch(t);
    if (m != null) return _expiry(m[1]!, m[2]!);
    m = RegExp(r'^(\d{1,2})\s*/\s*(\d{2,4})$').firstMatch(t);
    if (m != null) return _expiry(m[1]!, m[2]!);
    return '';
  }

  // ---- Bitwarden -------------------------------------------------------------

  static ImportResult _bitwarden(
    Map<String, Object?> json,
    String Function() id,
  ) {
    final out = <ImportedItem>[];
    var leftOut = 0;
    for (final raw in json['items']! as List) {
      if (raw is! Map) continue;
      final c = raw['card'];
      if (raw['type'] != 3 || c is! Map || raw['deletedDate'] != null) {
        leftOut++;
        continue;
      }
      final card = _card(
        id: id,
        title: _s(raw['name']),
        holder: _s(c['cardholderName']),
        number: _s(c['number']),
        expiry: _expiry(_s(c['expMonth']), _s(c['expYear'])),
        issuer: _s(c['brand']),
        note: _s(raw['notes']),
        cvv: _s(c['code']),
        pinned: raw['favorite'] == true,
      );
      if (card == null) {
        leftOut++;
      } else {
        out.add(card);
      }
    }
    return _done(ImportSource.bitwarden, out, leftOut);
  }

  // ---- Payment cards, either source ----------------------------------------

  static ImportedItem? _card({
    required String Function() id,
    required String title,
    required String holder,
    required String number,
    required String expiry,
    required String note,
    required String cvv,
    String issuer = '',
    bool pinned = false,
  }) {
    final digits = CardNumber.digits(number);
    if (digits.length < 8 || digits.length > 19) return null;
    final code = CardNumber.digits(cvv);
    final brand = CardBrand.of(digits).label;
    final fields = <String, String>{
      if (holder.trim().isNotEmpty) WalletField.cardholder.name: holder.trim(),
      WalletField.cardNumber.name: digits,
      if (expiry.isNotEmpty) WalletField.cardExpiry.name: expiry,
      if (issuer.trim().isNotEmpty && issuer.trim() != brand)
        WalletField.issuer.name: issuer.trim(),
    };
    return ImportedItem(
      item: WalletItem(
        id: id(),
        type: ItemType.payment,
        title: title.trim(),
        fields: fields,
        note: note.trim(),
        pinned: pinned,
        createdAt: _now,
      ),
      cvv: code.length == 3 || code.length == 4 ? code : null,
    );
  }

  /// `MM/YY` from a month and a 2 or 4 digit year, or '' when not a date.
  static String _expiry(String month, String year) {
    final m = int.tryParse(month.trim());
    final y = int.tryParse(year.trim());
    if (m == null || y == null || m < 1 || m > 12) return '';
    final yy = y % 100;
    if (y >= 100 && (y < 2000 || y > 2099)) return '';
    return '${m.toString().padLeft(2, '0')}/${yy.toString().padLeft(2, '0')}';
  }

  // ---- Catima ----------------------------------------------------------------

  static const _formats = {
    'AZTEC': CodeFormat.aztec,
    'CODABAR': CodeFormat.codabar,
    'CODE_39': CodeFormat.code39,
    'CODE_93': CodeFormat.code93,
    'CODE_128': CodeFormat.code128,
    'DATA_MATRIX': CodeFormat.dataMatrix,
    'EAN_8': CodeFormat.ean8,
    'EAN_13': CodeFormat.ean13,
    'ITF': CodeFormat.itf,
    'PDF_417': CodeFormat.pdf417,
    'QR_CODE': CodeFormat.qr,
    'UPC_A': CodeFormat.upcA,
    'UPC_E': CodeFormat.upcE,
  };

  /// Catima's CSV, version 1 (one table) or 2 (groups, cards, and which
  /// card is in which group, each table after an empty line). Null when it
  /// isn't one.
  static ImportResult? _catimaCsv(
    String text,
    String Function() id,
    Map<String, Uint8List> images,
    _Labels labels,
  ) {
    final rows = parseCsv(text);
    // The cards table starts at the row naming its columns.
    final start = rows.indexWhere(
      (r) => r.contains('store') && r.contains('cardid') && r.contains('_id'),
    );
    if (start < 0) return null;
    final head = rows[start];
    int col(String name) => head.indexOf(name);
    String get(List<String> row, String name) {
      final i = col(name);
      return i >= 0 && i < row.length ? row[i].trim() : '';
    }

    final cards = <List<String>>[];
    var i = start + 1;
    for (; i < rows.length; i++) {
      final r = rows[i];
      if (r.length == 1 && r.single.trim().isEmpty) break;
      cards.add(r);
    }
    // Version 2: card id -> group name, after the cards.
    final groups = <String, String>{};
    for (; i < rows.length; i++) {
      final r = rows[i];
      if (r.length == 2 && r[0] == 'cardId' && r[1] == 'groupId') {
        for (final link in rows.skip(i + 1)) {
          if (link.length < 2 || link[0].trim().isEmpty) break;
          // A card in several groups goes in the first one.
          groups.putIfAbsent(link[0].trim(), () => link[1].trim());
        }
        break;
      }
    }
    final out = <ImportedItem>[];
    for (final r in cards) {
      final cardId = get(r, '_id');
      final store = get(r, 'store');
      final number = get(r, 'cardid');
      if (store.isEmpty && number.isEmpty) continue;
      final barcode = get(r, 'barcodeid');
      final format = _formats[get(r, 'barcodetype')];
      final value = barcode.isNotEmpty ? barcode : number;
      final code = format != null && format.accepts(value)
          ? ItemCode(value: value, format: format)
          : null;
      final expiry = _day(get(r, 'expiry'));
      final from = _day(get(r, 'validfrom'));
      final balance = get(r, 'balance');
      final balanceType = get(r, 'balancetype');
      final custom = <CustomField>[
        if (from.isNotEmpty) CustomField(label: labels.validFrom, value: from),
        if (balance.isNotEmpty && num.tryParse(balance) != 0)
          CustomField(
            label: labels.balance,
            value: balanceType.isEmpty ? balance : '$balance $balanceType',
          ),
      ];
      out.add(
        ImportedItem(
          item: WalletItem(
            id: id(),
            type: ItemType.loyalty,
            title: store,
            fields: {
              if (store.isNotEmpty) WalletField.shop.name: store,
              if (number.isNotEmpty) WalletField.memberNumber.name: number,
              if (expiry.isNotEmpty) WalletField.expiryDate.name: expiry,
            },
            custom: custom,
            note: get(r, 'note'),
            pinned: get(r, 'starstatus') == '1',
            code: code,
            createdAt: _now,
          ),
          folder: groups[cardId],
          images: [
            if (images['card_${cardId}_front.png'] case final b?)
              ImportedImage(b, ScanSide.front),
            if (images['card_${cardId}_back.png'] case final b?)
              ImportedImage(b, ScanSide.back),
          ],
        ),
      );
    }
    return _done(ImportSource.catima, out, 0);
  }

  /// `YYYY-MM-DD` from Catima's milliseconds since 1970, or ''.
  static String _day(String ms) {
    final n = int.tryParse(ms);
    if (n == null || n <= 0) return '';
    final d = DateTime.fromMillisecondsSinceEpoch(n);
    return '${d.year.toString().padLeft(4, '0')}-'
        '${d.month.toString().padLeft(2, '0')}-'
        '${d.day.toString().padLeft(2, '0')}';
  }

  static ImportResult _done(
    ImportSource source,
    List<ImportedItem> items,
    int leftOut,
  ) {
    if (items.isEmpty) throw const ImportFailed(ImportProblem.nothingToImport);
    return ImportResult(source, items, leftOut: leftOut);
  }

  static String _s(Object? v) => switch (v) {
    String s => s,
    num n => '$n',
    _ => '',
  };

  /// RFC 4180 CSV: quoted fields may hold commas, quotes ("") and line
  /// breaks. An empty line is a row with one empty field.
  static List<List<String>> parseCsv(String text) {
    final rows = <List<String>>[];
    var row = <String>[];
    final field = StringBuffer();
    var quoted = false;
    var i = 0;
    void endField() {
      row.add(field.toString());
      field.clear();
    }

    void endRow() {
      endField();
      rows.add(row);
      row = <String>[];
    }

    while (i < text.length) {
      final c = text[i];
      if (quoted) {
        if (c == '"') {
          if (i + 1 < text.length && text[i + 1] == '"') {
            field.write('"');
            i++;
          } else {
            quoted = false;
          }
        } else {
          field.write(c);
        }
      } else if (c == '"') {
        quoted = true;
      } else if (c == ',') {
        endField();
      } else if (c == '\r') {
        if (i + 1 < text.length && text[i + 1] == '\n') i++;
        endRow();
      } else if (c == '\n') {
        endRow();
      } else {
        field.write(c);
      }
      i++;
    }
    if (field.isNotEmpty || row.isNotEmpty) endRow();
    return rows;
  }
}

typedef _Labels = ({String balance, String validFrom});
