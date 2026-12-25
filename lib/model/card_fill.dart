import 'card_number.dart';
import 'wallet_item.dart';

/// A payment card's details as checkout forms want them.
abstract final class CardFill {
  static const all = 'all';
  static const fields = {
    'number',
    'expiry',
    'expiryMonth',
    'expiryYear',
    'cvv',
    'name',
  };

  /// One detail of [card] for a field that asks for [field]: digits only
  /// for the number, `MM/YY` for the expiry, `MM` and `YY` for separate
  /// boxes. [cvv] is the security code when it is kept on this phone.
  /// Null when the card has no such detail.
  static String? detail(WalletItem card, String field, {String? cvv}) {
    final expiry = CardExpiry.parse(card.field(WalletField.cardExpiry));
    final value = switch (field) {
      'number' => CardNumber.digits(card.field(WalletField.cardNumber)),
      'expiry' => expiry?.text,
      'expiryMonth' => expiry?.month.toString().padLeft(2, '0'),
      'expiryYear' =>
        expiry == null ? null : (expiry.year % 100).toString().padLeft(2, '0'),
      'cvv' => cvv,
      'name' => card.field(WalletField.cardholder).trim(),
      _ => null,
    };
    return value == null || value.isEmpty ? null : value;
  }

  /// Every detail for "Fill card", by the keys ZT Browser reads
  /// (`bz.zerotrust.extra.CARD_<key>`). The year has four digits there; the
  /// browser shortens it when a form wants two.
  static Map<String, String> allOf(WalletItem card, {String? cvv}) {
    final expiry = CardExpiry.parse(card.field(WalletField.cardExpiry));
    return {
      'NUMBER': CardNumber.digits(card.field(WalletField.cardNumber)),
      if (expiry != null) ...{
        'EXPIRY_MONTH': expiry.month.toString().padLeft(2, '0'),
        'EXPIRY_YEAR': expiry.year.toString(),
      },
      if (card.field(WalletField.cardholder).trim().isNotEmpty)
        'NAME': card.field(WalletField.cardholder).trim(),
      if (cvv != null && cvv.isNotEmpty) 'CVV': cvv,
    }..removeWhere((_, v) => v.isEmpty);
  }
}
