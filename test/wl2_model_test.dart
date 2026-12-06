import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:zerotrust_wallet/app/wallet_settings.dart';
import 'package:zerotrust_wallet/data/code_picture.dart';
import 'package:zerotrust_wallet/model/item_code.dart';
import 'package:zerotrust_wallet/model/pkpass.dart';
import 'package:zerotrust_wallet/model/reminder_plan.dart';
import 'package:zerotrust_wallet/model/wallet_item.dart';

import 'support/passes.dart';

void main() {
  group('reminders', () {
    final now = DateTime(2026, 12, 6, 12);
    WalletItem doc(String id, String expiry, {bool remind = true}) =>
        WalletItem(
          id: id,
          type: ItemType.identity,
          fields: {'expiryDate': expiry},
          remind: remind,
        );

    test('the days before each expiry, at nine, soonest first', () {
      final plan = ReminderPlan.plan(
        [
          doc('a', '2027-06-01'),
          doc('b', '2026-12-20'),
          const WalletItem(
            id: 'card',
            type: ItemType.payment,
            fields: {'cardExpiry': '01/27'},
          ),
        ],
        days: const [90, 30, 7],
        now: now,
      );
      expect(
        [for (final r in plan) '${r.itemId} ${r.daysBefore}'],
        [
          // b: 90 and 30 days before are past; 7 days before is 13 Dec.
          'b 7',
          // The card works to 31 January: 2 Nov is past.
          'card 30',
          'card 7',
          'a 90',
          'a 30',
          'a 7',
        ],
      );
      expect(plan.first.at, DateTime(2026, 12, 13, 9));
      expect(plan.first.expires, DateTime(2026, 12, 20));
      expect(plan[1].at, DateTime(2027, 1, 1, 9));
    });

    test('not for the trash, switched-off items or items with no date', () {
      final plan = ReminderPlan.plan(
        [
          doc('off', '2027-06-01', remind: false),
          doc('trash', '2027-06-01').copyWith(trashedAt: () => now),
          const WalletItem(id: 'none', type: ItemType.loyalty),
        ],
        days: const [30],
        now: now,
      );
      expect(plan, isEmpty);
    });

    test('ids are stable, different per day, and at most the cap', () {
      expect(
        ReminderPlan.notificationId('a', 30),
        ReminderPlan.notificationId('a', 30),
      );
      expect(
        ReminderPlan.notificationId('a', 30),
        isNot(ReminderPlan.notificationId('a', 7)),
      );
      expect(ReminderPlan.notificationId('a', 30), greaterThanOrEqualTo(0));
      final many = [for (var i = 0; i < 40; i++) doc('$i', '2028-01-01')];
      expect(
        ReminderPlan.plan(many, days: const [90, 30, 7], now: now),
        hasLength(ReminderPlan.max),
      );
    });

    test('settings keep the days in order; empty means none', () {
      expect(WalletSettings.parseDays(null), [90, 30, 7]);
      expect(WalletSettings.parseDays('7,90,x,30,30'), [90, 30, 7]);
      expect(WalletSettings.parseDays(''), isEmpty);
    });

    test('an item that should not remind keeps that in its JSON', () {
      final item = doc('a', '2027-01-01', remind: false);
      expect(item.toJson()['noRemind'], true);
      expect(WalletItem.fromJson('a', item.toJson()).remind, isFalse);
      expect(WalletItem.fromJson('a', doc('a', '2027').toJson()).remind, true);
    });
  });

  test('day and time fields', () {
    expect(parseDateTime('2027-03-01T14:05'), DateTime(2027, 3, 1, 14, 5));
    expect(parseDateTime('2027-03-01'), DateTime(2027, 3, 1));
    expect(parseDateTime('2027-03-01T25:00'), isNull);
    expect(parseDateTime('next Tuesday'), isNull);
    expect(formatDateTime(DateTime(2027, 3, 1, 9, 5)), '2027-03-01T09:05');
    const pass = WalletItem(
      id: 'p',
      type: ItemType.pass,
      fields: {'when': '2027-03-01T14:05'},
    );
    expect(pass.happensAt, DateTime(2027, 3, 1, 14, 5));
  });

  group('.pkpass', () {
    test('a boarding pass: route, time, seat, booking and code', () {
      final item = PkPass.read(
        pkpass(
          boardingPass,
          strings: {
            'en': {'seat_label': 'SEAT'},
            'he': {'seat_label': 'מושב'},
          },
        ),
        id: 'new',
        now: DateTime(2026, 12, 6),
      )!;
      expect(item.id, 'new');
      expect(item.type, ItemType.pass);
      expect(item.title, 'Example Air');
      expect(item.field(WalletField.passKind), 'boarding_pass');
      expect(item.field(WalletField.place), 'TLV → LHR');
      expect(
        item.field(WalletField.when),
        formatDateTime(DateTime.utc(2027, 3, 1, 10, 30).toLocal()),
      );
      expect(item.field(WalletField.seat), '12A');
      expect(item.field(WalletField.reference), 'ABC123');
      expect(item.code!.format, CodeFormat.aztec);
      expect(item.code!.value, startsWith('M1LEVI/DANA'));
      // The rest are kept as fields; long terms are left out.
      expect(
        [for (final c in item.custom) '${c.label}: ${c.value}'],
        ['GATE: B7', 'PASSENGER: Dana Levi', 'FLIGHT: XX 315'],
      );
      expect(item.note, 'Boarding pass');
    });

    test('labels in the reader\'s language', () {
      final item = PkPass.read(
        pkpass(
          {
            ...boardingPass,
            'boardingPass': {
              'auxiliaryFields': [
                {'key': 'a', 'label': 'seat_label', 'value': '3C'},
                {'key': 'b', 'label': 'meal', 'value': 'Veg'},
              ],
            },
          },
          strings: {
            'en': {'seat_label': 'SEAT', 'meal': 'Meal'},
            'he': {'seat_label': 'מושב', 'meal': 'ארוחה'},
          },
        ),
        id: 'x',
        language: 'he',
      )!;
      expect(item.field(WalletField.seat), '3C');
      expect(item.custom.single.label, 'ארוחה');
    });

    test('a store card becomes a membership card', () {
      final item = PkPass.read(pkpass(storeCard), id: 'c')!;
      expect(item.type, ItemType.loyalty);
      expect(item.field(WalletField.shop), 'Super-Pharm');
      expect(item.field(WalletField.memberNumber), '778899001');
      expect(item.field(WalletField.memberName), 'Dana Levi');
      expect(
        item.field(WalletField.expiryDate),
        formatDate(DateTime.parse('2028-06-30T23:59:00+03:00').toLocal()),
      );
      expect(
        item.code,
        const ItemCode(value: '778899001', format: CodeFormat.code128),
      );
      expect(item.custom.single.value, '1250');
    });

    test('anything else is not a pass', () {
      expect(PkPass.read(Uint8List.fromList([1, 2, 3]), id: 'x'), isNull);
      expect(PkPass.read(pkpass({'formatVersion': 1}), id: 'x'), isNull);
    });

    test('translation files', () {
      expect(
        PkPass.parseStrings('"a" = "b";\n/* c */\n"say \\"hi\\"" = "x\\ny";'),
        {'a': 'b', 'say "hi"': 'x\ny'},
      );
    });
  });

  test('the widget\'s picture: black bars on white, with a margin', () {
    for (final code in const [
      ItemCode(value: '5901234123457', format: CodeFormat.ean13),
      ItemCode(value: 'hello', format: CodeFormat.qr),
    ]) {
      final png = img.decodePng(codePicture(code))!;
      expect(png.width, greaterThan(500));
      final corner = png.getPixel(5, 5);
      expect(corner.r, 255);
      var black = 0;
      for (var x = 0; x < png.width; x += 3) {
        if (png.getPixel(x, png.height ~/ 2).r == 0) black++;
      }
      expect(black, greaterThan(10), reason: code.format.name);
    }
  });
}
