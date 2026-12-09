import 'dart:ui';

import 'package:flutter/widgets.dart' show Matrix4;
import 'package:flutter_test/flutter_test.dart';
import 'package:qr_code_scanner_plus/qr_code_scanner_plus.dart' as scanner;
import 'package:zero_trust_core/zero_trust_core.dart' show ZtAttachmentRef;
import 'package:zerotrust_wallet/data/scan_image.dart';
import 'package:zerotrust_wallet/model/item_code.dart';
import 'package:zerotrust_wallet/model/scan_reading.dart';
import 'package:zerotrust_wallet/model/wallet_item.dart';
import 'package:zerotrust_wallet/ui/code_pages.dart';
import 'package:zerotrust_wallet/ui/crop_page.dart';
import 'package:flutter/foundation.dart';

void main() {
  final now = DateTime(2026, 12, 6);

  group('passport zone', () {
    // The specimen in ICAO 9303 part 4.
    const td3 =
        'P<UTOERIKSSON<<ANNA<MARIA<<<<<<<<<<<<<<<<<<<\n'
        'L898902C36UTO7408122F1204159ZE184226B<<<<<10';

    test('reads a passport', () {
      final mrz = Mrz.find('PASSPORT\nsome text\n$td3\n', now: now)!;
      expect(mrz.isPassport, isTrue);
      expect(mrz.documentNumber, 'L898902C3');
      expect(mrz.surname, 'ERIKSSON');
      expect(mrz.givenNames, 'ANNA MARIA');
      expect(mrz.fullName, 'Anna Maria Eriksson');
      expect(mrz.issuingState, 'UTO');
      expect(mrz.birthDate, DateTime(1974, 8, 12));
      expect(mrz.expiryDate, DateTime(2012, 4, 15));
      expect(mrz.sex, 'F');
    });

    test('forgives what text recognition usually gets wrong', () {
      // Spaces inside, a dropped filler at the end, an O for a 0 in a date.
      const noisy =
          'P<UTOERIKSSON<<ANNA<MARIA<<<<<<<<<<<<<<<<<<\n'
          'L898902C36 UTO74O8122F1204159ZE184226B<<<<<10';
      final mrz = Mrz.find(noisy, now: now)!;
      expect(mrz.documentNumber, 'L898902C3');
      expect(mrz.birthDate, DateTime(1974, 8, 12));
    });

    test('a number read with a look-alike letter is given as it checks', () {
      // 123456780 with an O for the last 0: the check digit 8 fits only the
      // digits, so the digits are what the form gets.
      const misread =
          'P<UTOERIKSSON<<ANNA<MARIA<<<<<<<<<<<<<<<<<<<\n'
          '12345678O8UTO7408122F1204159ZE184226B<<<<<10';
      expect(Mrz.find(misread, now: now)!.documentNumber, '123456780');
      // A number with real letters is kept as read when it checks.
      const letters =
          'P<UTOERIKSSON<<ANNA<MARIA<<<<<<<<<<<<<<<<<<<\n'
          'L898902C36UTO7408122F1204159ZE184226B<<<<<10';
      expect(Mrz.find(letters, now: now)!.documentNumber, 'L898902C3');
    });

    test('a wrong check digit is not offered', () {
      const wrong =
          'P<UTOERIKSSON<<ANNA<MARIA<<<<<<<<<<<<<<<<<<<\n'
          'L898902C36UTO7408122F1204158ZE184226B<<<<<10';
      expect(Mrz.find(wrong, now: now), isNull);
      expect(Mrz.find('nothing here at all', now: now), isNull);
    });

    test('reads an ID card (three lines)', () {
      const td1 =
          'I<UTOD231458907<<<<<<<<<<<<<<<\n'
          '7408122F1204159UTO<<<<<<<<<<<6\n'
          'ERIKSSON<<ANNA<MARIA<<<<<<<<<<';
      final mrz = Mrz.find(td1, now: now)!;
      expect(mrz.isPassport, isFalse);
      expect(mrz.documentNumber, 'D23145890');
      expect(mrz.fullName, 'Anna Maria Eriksson');
      expect(mrz.expiryDate, DateTime(2012, 4, 15));
    });

    test('check digits, and birth years before 2000 and after', () {
      expect(Mrz.checkDigit('L898902C3'), 6);
      expect(Mrz.checkDigit('100101'), 5);
      // Born 2010 (the zone has two-digit years).
      const young =
          'P<UTOERIKSSON<<ANNA<<<<<<<<<<<<<<<<<<<<<<<<<\n'
          'L898902C36UTO1001015F1204159<<<<<<<<<<<<<<00';
      expect(Mrz.find(young, now: now)!.birthDate, DateTime(2010, 1, 1));
    });
  });

  test('Israeli ID numbers', () {
    expect(IsraeliId.valid('000000018'), isTrue);
    expect(IsraeliId.valid('123456782'), isTrue);
    expect(IsraeliId.valid('123456789'), isFalse);
    expect(IsraeliId.valid('000000000'), isFalse);
  });

  group('what a scan fills in', () {
    test('a payment card: number that passes the check, latest month', () {
      const text =
          'LEUMI\n4111 1111 1111 1111\nMEMBER SINCE 05/15\nVALID THRU 08/29\n'
          'DANA LEVI\n1234 5678 9012 3456';
      final found = ScanReading.of(text, ItemType.payment, now: now);
      expect(found[WalletField.cardNumber], '4111111111111111');
      expect(found[WalletField.cardExpiry], '08/29');
    });

    test('a number that fails the check is not offered', () {
      final found = ScanReading.of(
        '1234 5678 9012 3456',
        ItemType.payment,
        now: now,
      );
      expect(found, isEmpty);
    });

    test('a passport fills kind, number, name, dates and country', () {
      final found = ScanReading.of(
        'P<UTOERIKSSON<<ANNA<MARIA<<<<<<<<<<<<<<<<<<<\n'
        'L898902C36UTO7408122F1204159ZE184226B<<<<<10',
        ItemType.identity,
        now: now,
      );
      expect(found, {
        WalletField.documentKind: 'passport',
        WalletField.documentNumber: 'L898902C3',
        WalletField.fullName: 'Anna Maria Eriksson',
        WalletField.birthDate: '1974-08-12',
        WalletField.expiryDate: '2012-04-15',
        WalletField.country: 'UTO',
      });
    });

    test('an Israeli ID card fills its number', () {
      final found = ScanReading.of(
        'מדינת ישראל\nתעודת זהות\n123456782\n',
        ItemType.identity,
        now: now,
      );
      expect(found, {WalletField.documentNumber: '123456782'});
    });

    test('other types are not read', () {
      expect(ScanReading.of('4111 1111 1111 1111', ItemType.loyalty), isEmpty);
    });
  });

  group('item JSON', () {
    test('scans and code go with the item', () {
      final item = WalletItem(
        id: 'a',
        type: ItemType.loyalty,
        scans: [
          ItemScan(
            ref: ZtAttachmentRef(
              id: '0' * 32,
              key: Uint8List(32),
              size: 10,
              mimeType: 'image/jpeg',
            ),
            side: ScanSide.front,
          ),
        ],
        code: const ItemCode(value: '7290000123456', format: CodeFormat.ean13),
      );
      final back = WalletItem.fromJson('a', item.toJson());
      expect(back.scans, item.scans);
      expect(back.scans.single.side, ScanSide.front);
      expect(back.scans.single.ref.size, 10);
      expect(back.code, item.code);
    });

    test('items from before scans load, and broken parts are skipped', () {
      final item = WalletItem.fromJson('a', {
        'type': 'loyalty',
        'scans': [
          {'nonsense': true},
        ],
        'code': {'v': 'x', 'f': 'nope'},
      });
      expect(item.scans, isEmpty);
      expect(item.code, isNull);
      expect(WalletItem.fromJson('b', {'type': 'pass'}).scans, isEmpty);
    });

    test('which types carry a code, and which scans stay covered', () {
      bool code(ItemType t) => WalletItem(id: '', type: t).canHaveCode;
      bool secret(ItemType t) => WalletItem(id: '', type: t).scansAreSecret;
      expect(code(ItemType.loyalty), isTrue);
      expect(code(ItemType.pass), isTrue);
      expect(code(ItemType.payment), isFalse);
      expect(secret(ItemType.payment), isTrue);
      expect(secret(ItemType.identity), isTrue);
      expect(secret(ItemType.loyalty), isFalse);
    });
  });

  group('codes', () {
    test('formats check their values', () {
      expect(CodeFormat.ean13.accepts('5901234123457'), isTrue);
      expect(CodeFormat.ean13.accepts('123'), isFalse);
      expect(CodeFormat.qr.accepts('anything at all'), isTrue);
      expect(CodeFormat.code128.accepts(''), isFalse);
    });

    test('the camera\'s formats map to drawable ones', () {
      expect(
        codeFormatOf(scanner.BarcodeFormat.ean13, '5901234123457'),
        CodeFormat.ean13,
      );
      expect(codeFormatOf(scanner.BarcodeFormat.qrcode, 'x'), CodeFormat.qr);
      // GS1 DataBar is not drawn: Code 128 holds the same number.
      expect(
        codeFormatOf(scanner.BarcodeFormat.rss14, '0123456789'),
        CodeFormat.code128,
      );
      expect(
        codeFormatOf(scanner.BarcodeFormat.maxicode, 'a' * 80),
        CodeFormat.qr,
      );
    });
  });

  group('crop', () {
    const image = Size(2000, 1000);
    const viewport = Size(400, 400);

    test('the frame keeps the shape and fits with a margin', () {
      final card = cropFrame(viewport, CropShape.card.aspect);
      expect(card.width, 352);
      expect(card.width / card.height, closeTo(1.586, 0.001));
      expect(card.center, const Offset(200, 200));
      final page = cropFrame(const Size(400, 300), CropShape.page.aspect);
      expect(page.height, 252);
      expect(page.width / page.height, closeTo(0.707, 0.001));
    });

    test('unzoomed: the frame over the photo, cut to the photo', () {
      // The photo is drawn 400 x 200 from y = 100 (a fifth of its size).
      final rect = cropPixelsFor(
        imageSize: image,
        viewport: viewport,
        frame: const Rect.fromLTWH(100, 150, 200, 100),
        transform: Matrix4.identity(),
      );
      expect(rect, const CropPixels(500, 250, 1000, 500));
      final over = cropPixelsFor(
        imageSize: image,
        viewport: viewport,
        frame: cropFrame(viewport, CropShape.card.aspect),
        transform: Matrix4.identity(),
      );
      expect(over, const CropPixels(120, 0, 1760, 1000));
    });

    test('zoomed in and moved: the frame covers less of the photo', () {
      // Twice as big, moved 100 left and 100 up.
      final transform = Matrix4.identity()
        ..translateByDouble(-100, -100, 0, 1)
        ..scaleByDouble(2, 2, 1, 1);
      final rect = cropPixelsFor(
        imageSize: image,
        viewport: viewport,
        frame: const Rect.fromLTWH(100, 200, 200, 100),
        transform: transform,
      );
      // Viewport (100,200) is (100,150) before the zoom: pixel (500, 250).
      expect(rect, const CropPixels(500, 250, 500, 250));
    });

    test('a frame off the photo keeps the whole photo', () {
      final rect = cropPixelsFor(
        imageSize: image,
        viewport: viewport,
        frame: const Rect.fromLTWH(0, 0, 50, 50),
        transform: Matrix4.identity(),
      );
      expect(rect, const CropPixels(0, 0, 2000, 1000));
    });
  });
}
