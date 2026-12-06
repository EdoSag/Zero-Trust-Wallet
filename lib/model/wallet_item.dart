import 'package:zero_trust_core/zero_trust_core.dart' show ZtAttachmentRef;

import 'card_number.dart';
import 'item_code.dart';

/// What a wallet item is. Each type has its own fields (see [WalletField])
/// and is stored under one of three synced kinds (see [syncKind]).
enum ItemType {
  payment,
  identity,
  insurance,
  loyalty,
  pass,
  custom;

  static ItemType byName(Object? name) => ItemType.values.firstWhere(
    (t) => t.name == name,
    orElse: () => ItemType.custom,
  );

  /// The synced kind (`vault_items` app `wallet`): payment cards, documents
  /// (IDs, insurance, anything else) and passes (loyalty cards, tickets).
  String get syncKind => switch (this) {
    ItemType.payment => 'card',
    ItemType.identity || ItemType.insurance || ItemType.custom => 'document',
    ItemType.loyalty || ItemType.pass => 'pass',
  };

  /// The fields this type asks for, in order.
  List<WalletField> get fields => switch (this) {
    ItemType.payment => const [
      WalletField.cardholder,
      WalletField.cardNumber,
      WalletField.cardExpiry,
      WalletField.issuer,
      WalletField.billingAddress,
    ],
    ItemType.identity => const [
      WalletField.documentKind,
      WalletField.documentNumber,
      WalletField.fullName,
      WalletField.birthDate,
      WalletField.issueDate,
      WalletField.expiryDate,
      WalletField.country,
    ],
    ItemType.insurance => const [
      WalletField.insurer,
      WalletField.policyNumber,
      WalletField.insured,
      WalletField.validFrom,
      WalletField.expiryDate,
      WalletField.claimsPhone,
    ],
    ItemType.loyalty => const [
      WalletField.shop,
      WalletField.memberNumber,
      WalletField.memberName,
      WalletField.expiryDate,
    ],
    ItemType.pass => const [
      WalletField.passKind,
      WalletField.when,
      WalletField.place,
      WalletField.reference,
      WalletField.seat,
    ],
    ItemType.custom => const [WalletField.expiryDate],
  };
}

/// How a field is typed in and shown.
enum FieldInput {
  text,
  number,
  date,

  /// A day and a time, `YYYY-MM-DDTHH:MM` on this phone's clock (a flight,
  /// a show). Older items may hold free text, which is shown as it is.
  dateTime,
  phone,
  cardNumber,
  cardExpiry,
  choice,
}

/// One field of a wallet item. [secret] fields are masked until revealed,
/// after the fingerprint or password.
enum WalletField {
  cardholder(FieldInput.text),
  cardNumber(FieldInput.cardNumber, secret: true),
  cardExpiry(FieldInput.cardExpiry),
  issuer(FieldInput.text),
  billingAddress(FieldInput.text, multiline: true),
  documentKind(FieldInput.choice),
  documentNumber(FieldInput.text, secret: true),
  fullName(FieldInput.text),
  birthDate(FieldInput.date),
  issueDate(FieldInput.date),
  expiryDate(FieldInput.date),
  country(FieldInput.text),
  insurer(FieldInput.text),
  policyNumber(FieldInput.text, secret: true),
  insured(FieldInput.text, multiline: true),
  validFrom(FieldInput.date),
  claimsPhone(FieldInput.phone),
  shop(FieldInput.text),
  memberNumber(FieldInput.number),
  memberName(FieldInput.text),
  passKind(FieldInput.choice),
  when(FieldInput.dateTime),
  place(FieldInput.text),
  reference(FieldInput.text),
  seat(FieldInput.text);

  const WalletField(this.input, {this.secret = false, this.multiline = false});

  final FieldInput input;
  final bool secret;
  final bool multiline;

  /// The choices of a [FieldInput.choice] field, by stored value.
  List<String> get choices => switch (this) {
    WalletField.documentKind => const [
      'id_card',
      'passport',
      'driving_licence',
      'residence_permit',
      'other',
    ],
    WalletField.passKind => const [
      'boarding_pass',
      'ticket',
      'voucher',
      'other',
    ],
    _ => const [],
  };
}

/// A field the user named themselves, on any item.
class CustomField {
  const CustomField({
    required this.label,
    required this.value,
    this.secret = false,
  });

  final String label;
  final String value;

  /// Masked like a card number until revealed.
  final bool secret;

  factory CustomField.fromJson(Map<String, Object?> json) => CustomField(
    label: json['label'] as String? ?? '',
    value: json['value'] as String? ?? '',
    secret: json['secret'] == true,
  );

  Map<String, Object?> toJson() => {
    'label': label,
    'value': value,
    if (secret) 'secret': true,
  };

  @override
  bool operator ==(Object other) =>
      other is CustomField &&
      other.label == label &&
      other.value == value &&
      other.secret == secret;

  @override
  int get hashCode => Object.hash(label, value, secret);
}

/// Which side of a card or which page a scan shows.
enum ScanSide { front, back, page }

/// A photo or PDF of the item: an encrypted file kept with the core's
/// attachments (its own random key lives only here, inside the item, which
/// is itself encrypted). Shared copies (Family) never carry scans.
class ItemScan {
  const ItemScan({required this.ref, this.side = ScanSide.page});

  final ZtAttachmentRef ref;
  final ScanSide side;

  bool get isPdf => ref.mimeType == 'application/pdf';

  static ItemScan? fromJson(Object? json) {
    if (json is! Map) return null;
    try {
      final map = json.cast<String, Object?>();
      return ItemScan(
        ref: ZtAttachmentRef.fromJson(map),
        side: ScanSide.values.firstWhere(
          (s) => s.name == map['side'],
          orElse: () => ScanSide.page,
        ),
      );
    } on Object {
      return null;
    }
  }

  Map<String, Object?> toJson() => {...ref.toJson(), 'side': side.name};

  @override
  bool operator ==(Object other) =>
      other is ItemScan && other.ref == ref && other.side == side;

  @override
  int get hashCode => Object.hash(ref, side);
}

/// How soon an item runs out, for the list's badges.
enum ExpiryStatus { none, valid, soon, expired }

/// One card or document in the wallet.
///
/// Synced, end-to-end encrypted, as an item of the Wallet app. A payment
/// card's security code is never part of it: it stays on the phone it was
/// typed on (see `CardCodes`).
class WalletItem {
  const WalletItem({
    required this.id,
    required this.type,
    this.title = '',
    this.fields = const {},
    this.custom = const [],
    this.note = '',
    this.folderId,
    this.pinned = false,
    this.createdAt,
    this.trashedAt,
    this.scans = const [],
    this.code,
    this.remind = true,
    this.familyCircle,
  });

  final String id;
  final ItemType type;

  /// What the user calls it: "Visa Max", "Passport", "Super-Pharm".
  final String title;

  /// The type's fields by name ([WalletField.name]); empty ones are left
  /// out. Dates are `YYYY-MM-DD`, a card's expiry `MM/YY`.
  final Map<String, String> fields;
  final List<CustomField> custom;
  final String note;
  final String? folderId;
  final bool pinned;
  final DateTime? createdAt;

  /// When it was moved to the trash, or null.
  final DateTime? trashedAt;

  /// Photos and PDFs of the item, front first.
  final List<ItemScan> scans;

  /// The barcode or QR code shown at a till or gate, or null.
  final ItemCode? code;

  /// Whether to remind before it runs out (Settings, Reminders).
  final bool remind;

  /// The ZT Family circle (by id) that sees a copy of it, or null. Its
  /// folder can share it too (see [WalletFolder.familyCircle]).
  final String? familyCircle;

  /// When a pass is for (a flight, a show), or null.
  DateTime? get happensAt =>
      type == ItemType.pass ? parseDateTime(field(WalletField.when)) : null;

  /// Whether this type can carry a barcode (loyalty cards, passes, custom
  /// documents). Payment and ID cards never show theirs.
  bool get canHaveCode =>
      type == ItemType.loyalty ||
      type == ItemType.pass ||
      type == ItemType.custom;

  /// Whether its scans show a secret (a card or document number), so
  /// opening one asks for the fingerprint like a secret field does.
  bool get scansAreSecret =>
      type == ItemType.payment ||
      type == ItemType.identity ||
      type == ItemType.insurance;

  /// How many days before it runs out an item counts as "soon".
  static const soonDays = 30;

  bool get trashed => trashedAt != null;

  String field(WalletField f) => fields[f.name] ?? '';

  /// What to show in a list when the user gave no title.
  String get displayTitle {
    if (title.trim().isNotEmpty) return title.trim();
    final first = switch (type) {
      ItemType.payment => field(WalletField.issuer),
      ItemType.identity => '',
      ItemType.insurance => field(WalletField.insurer),
      ItemType.loyalty => field(WalletField.shop),
      ItemType.pass => field(WalletField.place),
      ItemType.custom => '',
    };
    return first;
  }

  /// Whether it holds a value that stays masked until the owner confirms:
  /// a secret field (card, document or policy number) or a hidden custom
  /// field.
  bool get hasSecrets =>
      type.fields.any((f) => f.secret && field(f).isNotEmpty) ||
      custom.any((c) => c.secret && c.value.isNotEmpty);

  /// The last day the item is good for, or null when it has none.
  DateTime? get expiresOn {
    if (type == ItemType.payment) {
      return CardExpiry.parse(field(WalletField.cardExpiry))?.lastDay;
    }
    return parseDate(field(WalletField.expiryDate));
  }

  ExpiryStatus expiryAt(DateTime now) {
    final end = expiresOn;
    if (end == null) return ExpiryStatus.none;
    final today = DateTime(now.year, now.month, now.day);
    if (end.isBefore(today)) return ExpiryStatus.expired;
    if (end.difference(today).inDays <= soonDays) return ExpiryStatus.soon;
    return ExpiryStatus.valid;
  }

  /// Whether [query] (already lower case) is in the title, a field that is
  /// not secret, a custom field's label, or the note. Secret values are not
  /// searched, so typing part of a card number finds nothing.
  bool matches(String query) {
    if (query.isEmpty) return true;
    bool has(String s) => s.toLowerCase().contains(query);
    if (has(displayTitle) || has(note)) return true;
    for (final f in type.fields) {
      if (!f.secret && has(field(f))) return true;
    }
    for (final c in custom) {
      if (has(c.label) || (!c.secret && has(c.value))) return true;
    }
    return false;
  }

  factory WalletItem.fromJson(String id, Map<String, Object?> json) {
    final rawFields = json['fields'];
    final rawCustom = json['custom'];
    final rawScans = json['scans'];
    return WalletItem(
      id: id,
      type: ItemType.byName(json['type']),
      title: json['title'] as String? ?? '',
      fields: {
        if (rawFields is Map)
          for (final e in rawFields.entries)
            if (e.value is String && (e.value as String).isNotEmpty)
              '${e.key}': e.value as String,
      },
      custom: [
        if (rawCustom is List)
          for (final c in rawCustom)
            if (c is Map) CustomField.fromJson(c.cast<String, Object?>()),
      ],
      note: json['note'] as String? ?? '',
      folderId: json['folder'] as String?,
      pinned: json['pinned'] == true,
      createdAt: DateTime.tryParse(json['created'] as String? ?? ''),
      trashedAt: DateTime.tryParse(json['trashed'] as String? ?? ''),
      scans: [
        if (rawScans is List)
          for (final s in rawScans) ?ItemScan.fromJson(s),
      ],
      code: ItemCode.fromJson(json['code']),
      remind: json['noRemind'] != true,
      familyCircle: json['family'] as String?,
    );
  }

  Map<String, Object?> toJson() => {
    'type': type.name,
    if (title.isNotEmpty) 'title': title,
    if (fields.isNotEmpty)
      'fields': {
        for (final e in fields.entries)
          if (e.value.isNotEmpty) e.key: e.value,
      },
    if (custom.isNotEmpty) 'custom': [for (final c in custom) c.toJson()],
    if (note.isNotEmpty) 'note': note,
    if (folderId != null) 'folder': folderId,
    if (pinned) 'pinned': true,
    if (createdAt != null) 'created': createdAt!.toUtc().toIso8601String(),
    if (trashedAt != null) 'trashed': trashedAt!.toUtc().toIso8601String(),
    if (scans.isNotEmpty) 'scans': [for (final s in scans) s.toJson()],
    if (code != null) 'code': code!.toJson(),
    if (!remind) 'noRemind': true,
    if (familyCircle != null) 'family': familyCircle,
  };

  WalletItem copyWith({
    String? title,
    Map<String, String>? fields,
    List<CustomField>? custom,
    String? note,
    String? Function()? folderId,
    bool? pinned,
    DateTime? Function()? trashedAt,
    List<ItemScan>? scans,
    ItemCode? Function()? code,
    bool? remind,
    String? Function()? familyCircle,
  }) => WalletItem(
    id: id,
    type: type,
    title: title ?? this.title,
    fields: fields ?? this.fields,
    custom: custom ?? this.custom,
    note: note ?? this.note,
    folderId: folderId != null ? folderId() : this.folderId,
    pinned: pinned ?? this.pinned,
    createdAt: createdAt,
    trashedAt: trashedAt != null ? trashedAt() : this.trashedAt,
    scans: scans ?? this.scans,
    code: code != null ? code() : this.code,
    remind: remind ?? this.remind,
    familyCircle: familyCircle != null ? familyCircle() : this.familyCircle,
  );
}

/// A folder the user sorts items into: Personal, Family, Travel, Car.
class WalletFolder {
  const WalletFolder({
    required this.id,
    required this.name,
    this.order = 0,
    this.familyCircle,
  });

  final String id;
  final String name;

  /// Position among the folders; lower comes first.
  final int order;

  /// The ZT Family circle that sees a copy of everything in it, or null.
  final String? familyCircle;

  factory WalletFolder.fromJson(String id, Map<String, Object?> json) =>
      WalletFolder(
        id: id,
        name: json['name'] as String? ?? '',
        order: (json['order'] as num?)?.toInt() ?? 0,
        familyCircle: json['family'] as String?,
      );

  Map<String, Object?> toJson() => {
    'name': name,
    'order': order,
    if (familyCircle != null) 'family': familyCircle,
  };

  WalletFolder copyWith({
    String? name,
    int? order,
    String? Function()? familyCircle,
  }) => WalletFolder(
    id: id,
    name: name ?? this.name,
    order: order ?? this.order,
    familyCircle: familyCircle != null ? familyCircle() : this.familyCircle,
  );
}

/// `YYYY-MM-DD` to a date, or null.
DateTime? parseDate(String text) {
  final m = RegExp(r'^(\d{4})-(\d{2})-(\d{2})$').firstMatch(text.trim());
  if (m == null) return null;
  final y = int.parse(m[1]!), mo = int.parse(m[2]!), d = int.parse(m[3]!);
  if (mo < 1 || mo > 12 || d < 1 || d > 31) return null;
  final date = DateTime(y, mo, d);
  // 2026-02-31 is not a date.
  if (date.month != mo) return null;
  return date;
}

/// A date as stored: `YYYY-MM-DD`.
String formatDate(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-'
    '${d.month.toString().padLeft(2, '0')}-'
    '${d.day.toString().padLeft(2, '0')}';

/// `YYYY-MM-DDTHH:MM` (or a date alone, as midnight) to a time on this
/// phone's clock, or null.
DateTime? parseDateTime(String text) {
  final t = text.trim();
  final m = RegExp(r'^(\d{4}-\d{2}-\d{2})[T ](\d{2}):(\d{2})$').firstMatch(t);
  if (m == null) return parseDate(t);
  final day = parseDate(m[1]!);
  final h = int.parse(m[2]!), min = int.parse(m[3]!);
  if (day == null || h > 23 || min > 59) return null;
  return DateTime(day.year, day.month, day.day, h, min);
}

/// A time as stored: `YYYY-MM-DDTHH:MM`.
String formatDateTime(DateTime d) =>
    '${formatDate(d)}T'
    '${d.hour.toString().padLeft(2, '0')}:'
    '${d.minute.toString().padLeft(2, '0')}';
