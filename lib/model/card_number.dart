/// The card networks the wallet recognises from a card's first digits, to
/// show the right name and colour. Worked out on the phone, never looked up.
enum CardBrand {
  visa('Visa'),
  mastercard('Mastercard'),
  amex('American Express'),
  diners('Diners Club'),
  discover('Discover'),
  jcb('JCB'),
  unionPay('UnionPay'),
  maestro('Maestro'),
  isracard('Isracard'),
  unknown('');

  const CardBrand(this.label);

  final String label;

  /// The brand of [number] (spaces and dashes allowed), from its first
  /// digits. Isracard's own cards are 8 or 9 digits and start with no
  /// network prefix.
  static CardBrand of(String number) {
    final d = CardNumber.digits(number);
    if (d.isEmpty) return unknown;
    int prefix(int n) => d.length >= n ? int.parse(d.substring(0, n)) : -1;
    if (d.startsWith('4')) return visa;
    final p2 = prefix(2), p3 = prefix(3), p4 = prefix(4), p6 = prefix(6);
    if (p2 == 34 || p2 == 37) return amex;
    if ((p2 >= 51 && p2 <= 55) || (p4 >= 2221 && p4 <= 2720)) {
      return mastercard;
    }
    if ((p3 >= 300 && p3 <= 305) || p2 == 36 || p2 == 38 || p2 == 39) {
      return diners;
    }
    if (p4 == 6011 || p2 == 65 || (p3 >= 644 && p3 <= 649)) return discover;
    if (p6 >= 622126 && p6 <= 622925) return discover;
    if (p4 >= 3528 && p4 <= 3589) return jcb;
    if (p2 == 62) return unionPay;
    if (p2 == 50 || (p2 >= 56 && p2 <= 58) || p2 == 63 || p2 == 67) {
      return maestro;
    }
    if (d.length == 8 || d.length == 9) return isracard;
    return unknown;
  }
}

/// Card number helpers: digits, Luhn check, masking and grouping.
abstract final class CardNumber {
  static String digits(String text) => text.replaceAll(RegExp(r'\D'), '');

  /// The Luhn check digit test every network card number passes. A failure
  /// is only a warning (a typo is likely), never a refusal.
  static bool passesLuhn(String number) {
    final d = digits(number);
    if (d.length < 12) return false;
    var sum = 0;
    for (var i = 0; i < d.length; i++) {
      var n = d.codeUnitAt(d.length - 1 - i) - 48;
      if (i.isOdd) {
        n *= 2;
        if (n > 9) n -= 9;
      }
      sum += n;
    }
    return sum % 10 == 0;
  }

  /// Whether to warn that [number] looks mistyped: long enough to be a
  /// network card number and failing the check digit. Isracard's own short
  /// numbers have no check digit to test.
  static bool looksMistyped(String number) {
    final d = digits(number);
    return d.length >= 12 && !passesLuhn(d);
  }

  /// The last four digits, or the whole number when it is shorter.
  static String last4(String number) {
    final d = digits(number);
    return d.length <= 4 ? d : d.substring(d.length - 4);
  }

  /// `•••• 4242`: what a list or a locked field shows.
  static String masked(String number) {
    final d = digits(number);
    if (d.isEmpty) return '';
    return '•••• ${last4(d)}';
  }

  /// Groups of four (American Express: 4-6-5), for reading the number out.
  static String grouped(String number) {
    final d = digits(number);
    if (CardBrand.of(d) == CardBrand.amex && d.length == 15) {
      return '${d.substring(0, 4)} ${d.substring(4, 10)} ${d.substring(10)}';
    }
    final out = StringBuffer();
    for (var i = 0; i < d.length; i++) {
      if (i > 0 && i % 4 == 0) out.write(' ');
      out.write(d[i]);
    }
    return out.toString();
  }
}

/// A card's "valid thru" month, `MM/YY`.
class CardExpiry {
  const CardExpiry(this.month, this.year);

  final int month;

  /// Four digits.
  final int year;

  /// `MM/YY`, `MM/YYYY`, `MMYY` or `M/YY`; null when it is not a month.
  static CardExpiry? parse(String text) {
    final t = text.trim();
    final m =
        RegExp(r'^(\d{1,2})\s*[/\-.]\s*(\d{2}|\d{4})$').firstMatch(t) ??
        RegExp(r'^(\d{2})(\d{2})$').firstMatch(t);
    if (m == null) return null;
    final month = int.parse(m[1]!);
    if (month < 1 || month > 12) return null;
    var year = int.parse(m[2]!);
    if (year < 100) year += 2000;
    return CardExpiry(month, year);
  }

  /// The card works until the end of its month.
  DateTime get lastDay => DateTime(year, month + 1, 0);

  /// `MM/YY`, as printed on cards.
  String get text =>
      '${month.toString().padLeft(2, '0')}/${(year % 100).toString().padLeft(2, '0')}';
}
