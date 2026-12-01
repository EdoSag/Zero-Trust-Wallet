import 'package:flutter_test/flutter_test.dart';
import 'package:zerotrust_wallet/model/card_number.dart';
import 'package:zerotrust_wallet/model/wallet_item.dart';

import 'support/app.dart';

void main() {
  group('card numbers', () {
    test('brands from the first digits', () {
      expect(CardBrand.of('4111 1111 1111 1111'), CardBrand.visa);
      expect(CardBrand.of('5555555555554444'), CardBrand.mastercard);
      expect(CardBrand.of('2223003122003222'), CardBrand.mastercard);
      expect(CardBrand.of('378282246310005'), CardBrand.amex);
      expect(CardBrand.of('6011111111111117'), CardBrand.discover);
      expect(CardBrand.of('3530111333300000'), CardBrand.jcb);
      expect(CardBrand.of('12345678'), CardBrand.isracard);
      expect(CardBrand.of(''), CardBrand.unknown);
    });

    test('Luhn check warns about typos only', () {
      expect(CardNumber.passesLuhn('4111111111111111'), isTrue);
      expect(CardNumber.looksMistyped('4111111111111112'), isTrue);
      expect(CardNumber.looksMistyped('4111 1111 1111 1111'), isFalse);
      // Isracard's short numbers have no check digit.
      expect(CardNumber.looksMistyped('12345678'), isFalse);
    });

    test('masked shows only the last four', () {
      expect(CardNumber.masked('4111-1111-1111-1234'), '•••• 1234');
      expect(CardNumber.masked(''), '');
      expect(CardNumber.grouped('4111111111111111'), '4111 1111 1111 1111');
      expect(CardNumber.grouped('378282246310005'), '3782 822463 10005');
    });

    test('expiry formats', () {
      expect(CardExpiry.parse('08/29')!.text, '08/29');
      expect(CardExpiry.parse('8/2029')!.text, '08/29');
      expect(CardExpiry.parse('0829')!.text, '08/29');
      expect(CardExpiry.parse('13/29'), isNull);
      expect(CardExpiry.parse('soon'), isNull);
      expect(CardExpiry.parse('02/28')!.lastDay, DateTime(2028, 2, 29));
    });
  });

  group('items', () {
    test('JSON round trip keeps every field', () {
      final item = visa.copyWith(
        custom: const [
          CustomField(label: 'PIN hint', value: 'x', secret: true),
        ],
        note: 'For travel',
        folderId: () => 'f1',
        pinned: true,
      );
      final back = WalletItem.fromJson(item.id, item.toJson());
      expect(back.toJson(), item.toJson());
      expect(back.custom.single.secret, isTrue);
      expect(back.folderId, 'f1');
    });

    test('a security code is never part of the synced item', () {
      final json = visa.toJson().toString().toLowerCase();
      expect(json, isNot(contains('cvv')));
      expect(json, isNot(contains('security')));
      expect(WalletField.values.map((f) => f.name), isNot(contains('cvv')));
    });

    test('search skips secret values', () {
      expect(visa.matches('leumi'), isTrue);
      expect(visa.matches('dana'), isTrue);
      expect(visa.matches('1111'), isFalse);
      expect(passport.matches('3001'), isFalse);
      expect(club.matches('7788'), isTrue);
    });

    test('expiry status', () {
      expect(visa.expiryAt(testToday), ExpiryStatus.valid);
      expect(passport.expiryAt(testToday), ExpiryStatus.soon);
      expect(passport.expiryAt(DateTime(2026, 12, 21)), ExpiryStatus.expired);
      expect(club.expiryAt(testToday), ExpiryStatus.none);
      // A card works to the end of its month.
      final card = visa.copyWith(
        fields: {...visa.fields, 'cardExpiry': '12/26'},
      );
      expect(card.expiryAt(DateTime(2026, 12, 31)), ExpiryStatus.soon);
      expect(card.expiryAt(DateTime(2027, 1, 1)), ExpiryStatus.expired);
    });

    test('items with hidden values', () {
      expect(visa.hasSecrets, isTrue);
      expect(passport.hasSecrets, isTrue);
      expect(club.hasSecrets, isFalse);
      expect(
        club
            .copyWith(
              custom: const [
                CustomField(label: 'PIN', value: '1', secret: true),
              ],
            )
            .hasSecrets,
        isTrue,
      );
    });

    test('unknown types read as Other', () {
      final item = WalletItem.fromJson('x', {'type': 'spaceship'});
      expect(item.type, ItemType.custom);
    });

    test('each type is synced under its kind', () {
      expect(ItemType.payment.syncKind, 'card');
      expect(ItemType.identity.syncKind, 'document');
      expect(ItemType.insurance.syncKind, 'document');
      expect(ItemType.custom.syncKind, 'document');
      expect(ItemType.loyalty.syncKind, 'pass');
      expect(ItemType.pass.syncKind, 'pass');
    });
  });
}
