import 'card_number.dart';
import 'wallet_item.dart';

/// The machine-readable zone of a passport or ID card (ICAO 9303): the two
/// or three lines of capitals, digits and `<` at the bottom of the photo
/// page. Every number in it has a check digit, so a misread is caught
/// rather than saved.
class Mrz {
  const Mrz({
    required this.documentCode,
    required this.issuingState,
    required this.documentNumber,
    required this.surname,
    required this.givenNames,
    required this.nationality,
    required this.birthDate,
    required this.expiryDate,
    required this.sex,
  });

  /// `P` for passports, `I`, `A` or `C` for ID cards and the like.
  final String documentCode;
  final String issuingState;
  final String documentNumber;
  final String surname;
  final String givenNames;
  final String nationality;
  final DateTime birthDate;
  final DateTime expiryDate;

  /// `M`, `F` or `<` (not stated).
  final String sex;

  bool get isPassport => documentCode.startsWith('P');

  /// "Dana Levi": given names first, each word capitalised.
  String get fullName => [
    givenNames,
    surname,
  ].where((s) => s.isNotEmpty).map(_capitalise).join(' ');

  static String _capitalise(String s) => s
      .split(' ')
      .where((w) => w.isNotEmpty)
      .map((w) => w[0] + w.substring(1).toLowerCase())
      .join(' ');

  /// The zone in [text] (what text recognition read off a photo), or null
  /// when there is none or a check digit fails. [now] decides the century
  /// of the birth year.
  static Mrz? find(String text, {DateTime? now}) {
    final lines = [
      for (final raw in text.split('\n'))
        if (_clean(raw).length >= 28) _clean(raw),
    ];
    for (var i = 0; i < lines.length; i++) {
      final a = lines[i];
      final b = i + 1 < lines.length ? lines[i + 1] : null;
      final c = i + 2 < lines.length ? lines[i + 2] : null;
      if (b != null && c != null) {
        final td1 = _td1(_fit(a, 30), _fit(b, 30), _fit(c, 30), now);
        if (td1 != null) return td1;
      }
      if (b != null) {
        final td3 = _two(_fit(a, 44), _fit(b, 44), 44, now);
        if (td3 != null) return td3;
        final td2 = _two(_fit(a, 36), _fit(b, 36), 36, now);
        if (td2 != null) return td2;
      }
    }
    return null;
  }

  /// Capitals, digits and `<` only; what text recognition often reads for
  /// a `<` (a guillemet, a space run) becomes one.
  static String _clean(String line) => line
      .toUpperCase()
      .replaceAll(RegExp(r'\s'), '')
      .replaceAll(RegExp('[«‹(\\[{]'), '<')
      .replaceAll(RegExp(r'[^A-Z0-9<]'), '');

  /// [line] at exactly [length]: a short one is padded with fillers (the
  /// usual misread is a dropped `<` at the end), a long one is not used.
  static String? _fit(String line, int length) {
    if (line.length > length || line.length < length - 2) return null;
    return line.padRight(length, '<');
  }

  static const _digitFix = {
    'O': '0',
    'Q': '0',
    'D': '0',
    'I': '1',
    'L': '1',
    'Z': '2',
    'S': '5',
    'B': '8',
    'G': '6',
    'T': '7',
  };

  /// A field that holds only digits, with look-alike letters read back.
  static String _digits(String s) =>
      s.split('').map((c) => _digitFix[c] ?? c).join();

  static int _value(String c) {
    final u = c.codeUnitAt(0);
    if (u >= 48 && u <= 57) return u - 48;
    if (u >= 65 && u <= 90) return u - 55;
    return 0; // '<'
  }

  /// ICAO 9303 check digit: weights 7, 3, 1.
  static int checkDigit(String s) {
    const weights = [7, 3, 1];
    var sum = 0;
    for (var i = 0; i < s.length; i++) {
      sum += _value(s[i]) * weights[i % 3];
    }
    return sum % 10;
  }

  static bool _checks(String field, String digit) =>
      RegExp(r'^\d$').hasMatch(digit) && checkDigit(field) == int.parse(digit);

  static DateTime? _date(String yymmdd, {required bool past, DateTime? now}) {
    if (!RegExp(r'^\d{6}$').hasMatch(yymmdd)) return null;
    final yy = int.parse(yymmdd.substring(0, 2));
    final mm = int.parse(yymmdd.substring(2, 4));
    final dd = int.parse(yymmdd.substring(4, 6));
    if (mm < 1 || mm > 12 || dd < 1 || dd > 31) return null;
    final thisYear = (now ?? DateTime.now()).year % 100;
    // Birth dates are in the past; expiry dates are this century.
    final year = past ? (yy > thisYear ? 1900 + yy : 2000 + yy) : 2000 + yy;
    return DateTime(year, mm, dd);
  }

  static (String, String) _names(String field) {
    final parts = field.split('<<');
    String words(String s) =>
        s.replaceAll('<', ' ').replaceAll(RegExp(' +'), ' ').trim();
    final surname = words(parts.first);
    final given = parts.length > 1 ? words(parts.sublist(1).join(' ')) : '';
    return (surname, given);
  }

  /// Passports (TD3, two lines of 44) and TD2 cards (two lines of 36).
  static Mrz? _two(String? a, String? b, int length, DateTime? now) {
    if (a == null || b == null) return null;
    if (!RegExp('^[PIACV]').hasMatch(a)) return null;
    final number = b.substring(0, 9);
    final birth = _digits(b.substring(13, 19));
    final expiry = _digits(b.substring(21, 27));
    // The number that passed its check: as read, or with look-alike
    // letters read as digits.
    final String checked;
    if (_checks(number, b[9])) {
      checked = number;
    } else if (_checks(_digits(number), _digits(b[9]))) {
      checked = _digits(number);
    } else {
      return null;
    }
    if (!_checks(birth, _digits(b[19])) || !_checks(expiry, _digits(b[27]))) {
      return null;
    }
    final birthDate = _date(birth, past: true, now: now);
    final expiryDate = _date(expiry, past: false, now: now);
    if (birthDate == null || expiryDate == null) return null;
    final (surname, given) = _names(a.substring(5));
    return Mrz(
      documentCode: a.substring(0, 2).replaceAll('<', ''),
      issuingState: a.substring(2, 5).replaceAll('<', ''),
      documentNumber: checked.replaceAll('<', ''),
      surname: surname,
      givenNames: given,
      nationality: b.substring(10, 13).replaceAll('<', ''),
      birthDate: birthDate,
      expiryDate: expiryDate,
      sex: b[20],
    );
  }

  /// ID cards (TD1, three lines of 30).
  static Mrz? _td1(String? a, String? b, String? c, DateTime? now) {
    if (a == null || b == null || c == null) return null;
    if (!RegExp('^[IAC]').hasMatch(a)) return null;
    final number = a.substring(5, 14);
    final birth = _digits(b.substring(0, 6));
    final expiry = _digits(b.substring(8, 14));
    // The number that passed its check: as read, or with look-alike
    // letters read as digits.
    final String checked;
    if (_checks(number, a[14])) {
      checked = number;
    } else if (_checks(_digits(number), _digits(a[14]))) {
      checked = _digits(number);
    } else {
      return null;
    }
    if (!_checks(birth, _digits(b[6])) || !_checks(expiry, _digits(b[14]))) {
      return null;
    }
    final birthDate = _date(birth, past: true, now: now);
    final expiryDate = _date(expiry, past: false, now: now);
    if (birthDate == null || expiryDate == null) return null;
    final (surname, given) = _names(c);
    return Mrz(
      documentCode: a.substring(0, 2).replaceAll('<', ''),
      issuingState: a.substring(2, 5).replaceAll('<', ''),
      documentNumber: checked.replaceAll('<', ''),
      surname: surname,
      givenNames: given,
      nationality: b.substring(15, 18).replaceAll('<', ''),
      birthDate: birthDate,
      expiryDate: expiryDate,
      sex: b[7],
    );
  }
}

/// Israeli ID numbers (teudat zehut): nine digits, the last a check digit.
abstract final class IsraeliId {
  static bool valid(String number) {
    final d = number.replaceAll(RegExp(r'\D'), '');
    if (d.isEmpty || d.length > 9) return false;
    final padded = d.padLeft(9, '0');
    if (padded == '000000000') return false;
    var sum = 0;
    for (var i = 0; i < 9; i++) {
      var n = (padded.codeUnitAt(i) - 48) * (i.isEven ? 1 : 2);
      if (n > 9) n -= 9;
      sum += n;
    }
    return sum % 10 == 0;
  }
}

/// What a scan says about an item: the values text recognition found that
/// fit its fields. Only values that check out are offered (a card number
/// that passes the Luhn check, a passport zone whose check digits match),
/// and the person ticks what to fill.
abstract final class ScanReading {
  static Map<WalletField, String> of(
    String text,
    ItemType type, {
    DateTime? now,
  }) {
    switch (type) {
      case ItemType.payment:
        return _card(text, now ?? DateTime.now());
      case ItemType.identity:
        return _identity(text, now);
      case ItemType.insurance:
      case ItemType.loyalty:
      case ItemType.pass:
      case ItemType.custom:
        return const {};
    }
  }

  static Map<WalletField, String> _card(String text, DateTime now) {
    final out = <WalletField, String>{};
    for (final m in RegExp(r'\d[\d \-]{10,24}\d').allMatches(text)) {
      final digits = CardNumber.digits(m[0]!);
      if (digits.length >= 13 &&
          digits.length <= 19 &&
          CardNumber.passesLuhn(digits)) {
        out[WalletField.cardNumber] = digits;
        break;
      }
    }
    // Cards often print "member since" too: the latest month is the expiry.
    CardExpiry? best;
    for (final m in RegExp(
      r'(?<!\d)(0[1-9]|1[0-2])\s?[/\-]\s?(20\d{2}|\d{2})(?!\d)',
    ).allMatches(text)) {
      final e = CardExpiry.parse('${m[1]}/${m[2]}');
      if (e == null) continue;
      if (best == null || e.lastDay.isAfter(best.lastDay)) best = e;
    }
    if (best != null && best.year >= now.year - 1) {
      out[WalletField.cardExpiry] = best.text;
    }
    return out;
  }

  static Map<WalletField, String> _identity(String text, DateTime? now) {
    final mrz = Mrz.find(text, now: now);
    if (mrz != null) {
      return {
        WalletField.documentKind: mrz.isPassport ? 'passport' : 'id_card',
        WalletField.documentNumber: mrz.documentNumber,
        if (mrz.fullName.isNotEmpty) WalletField.fullName: mrz.fullName,
        WalletField.birthDate: formatDate(mrz.birthDate),
        WalletField.expiryDate: formatDate(mrz.expiryDate),
        if (mrz.issuingState.isNotEmpty) WalletField.country: mrz.issuingState,
      };
    }
    for (final m in RegExp(r'(?<!\d)\d{9}(?!\d)').allMatches(text)) {
      if (IsraeliId.valid(m[0]!)) {
        return {WalletField.documentNumber: m[0]!};
      }
    }
    return const {};
  }
}
