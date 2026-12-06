import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zero_trust_core/zero_trust_core.dart' show ZtBackup;
import 'package:zerotrust_wallet/model/item_code.dart';
import 'package:zerotrust_wallet/model/wallet_import.dart';
import 'package:zerotrust_wallet/model/wallet_item.dart';
import 'package:zerotrust_wallet/ui/settings_page.dart';

import 'support/app.dart';

Uint8List _bytes(String s) => Uint8List.fromList(utf8.encode(s));

Uint8List _zip(Map<String, List<int>> files, {String? password}) {
  final a = Archive();
  for (final e in files.entries) {
    a.addFile(ArchiveFile.bytes(e.key, e.value));
  }
  return Uint8List.fromList(ZipEncoder(password: password).encodeBytes(a));
}

/// A Proton Pass export (unencrypted JSON): a card, a login and a card in
/// the trash.
final proton = jsonEncode({
  'version': '1.21.0',
  'userId': 'u',
  'encrypted': false,
  'vaults': {
    'share1': {
      'name': 'Personal',
      'items': [
        {
          'itemId': 'a',
          'state': 1,
          'pinned': true,
          'data': {
            'metadata': {'name': 'Max card', 'note': 'Travel'},
            'type': 'creditCard',
            'content': {
              'cardholderName': 'Dana Levi',
              'cardType': 0,
              'number': '5555 5555 5555 4444',
              'verificationNumber': '321',
              'expirationDate': '2029-08',
              'pin': '1234',
            },
          },
        },
        {
          'itemId': 'b',
          'state': 1,
          'data': {
            'metadata': {'name': 'Email'},
            'type': 'login',
            'content': {'username': 'dana', 'password': 'secret'},
          },
        },
        {
          'itemId': 'c',
          'state': 2,
          'data': {
            'metadata': {'name': 'Old card'},
            'type': 'creditCard',
            'content': {'number': '4111111111111111'},
          },
        },
      ],
    },
  },
});

/// A Bitwarden export (unencrypted JSON): two cards and a login.
final bitwarden = jsonEncode({
  'encrypted': false,
  'folders': [],
  'items': [
    {
      'type': 3,
      'name': 'Everyday Visa',
      'notes': null,
      'favorite': false,
      'card': {
        'cardholderName': 'Dana Levi',
        'brand': 'Visa',
        'number': '4111111111111111',
        'expMonth': '8',
        'expYear': '2029',
        'code': '123',
      },
    },
    {
      'type': 3,
      'name': 'Isracard',
      'card': {
        'cardholderName': null,
        'brand': 'Other',
        'number': '12345674',
        'expMonth': '12',
        'expYear': '27',
        'code': '',
      },
    },
    {
      'type': 1,
      'name': 'Bank',
      'login': {'username': 'dana', 'password': 'secret'},
    },
  ],
});

/// A Catima export (version 2): groups, cards, and which card is in which
/// group. The note holds a comma, a quote and a line break.
const catima =
    '2\r\n'
    '\r\n'
    '_id\r\n'
    'Food\r\n'
    '\r\n'
    '_id,store,note,validfrom,expiry,balance,balancetype,cardid,barcodeid,'
    'barcodetype,barcodeencoding,headercolor,starstatus,lastused,archive\r\n'
    '1,Super-Pharm,"Ask for ""points"", then\nthe receipt",,1830297600000,'
    '120.50,ILS,778899,,CODE_128,ISO_8859_1,-16777216,1,0,0\r\n'
    '2,Shufersal,,,,0,,7290000000008,,EAN_13,ISO_8859_1,-1,0,0,0\r\n'
    '\r\n'
    'cardId,groupId\r\n'
    '1,Food\r\n'
    '2,Food\r\n';

String _newId() => 'x';

void main() {
  group('reading exports', () {
    test('Proton Pass: cards only, not the trash, code kept apart', () {
      final r = WalletImport.read(
        'data.json',
        _bytes(proton),
        newId: _newId,
        now: testToday,
      );
      expect(r.source, ImportSource.protonPass);
      expect(r.items, hasLength(1));
      expect(r.leftOut, 2);
      final card = r.items.single;
      expect(card.item.type, ItemType.payment);
      expect(card.item.title, 'Max card');
      expect(card.item.note, 'Travel');
      expect(card.item.pinned, isTrue);
      expect(card.item.createdAt, testToday);
      expect(card.item.fields, {
        'cardholder': 'Dana Levi',
        'cardNumber': '5555555555554444',
        'cardExpiry': '08/29',
      });
      // The code is never in the item (which syncs); the PIN not at all.
      expect(card.cvv, '321');
      expect(jsonEncode(card.item.toJson()), isNot(contains('321')));
      expect(jsonEncode(card.item.toJson()), isNot(contains('1234')));
    });

    test('Proton Pass: its zip, and the older MMYYYY expiry', () {
      final older = proton.replaceAll('"2029-08"', '"082029"');
      final r = WalletImport.read(
        'Proton Pass.zip',
        _zip({'Proton Pass/data.json': utf8.encode(older)}),
        newId: _newId,
      );
      expect(r.items.single.item.field(WalletField.cardExpiry), '08/29');
    });

    test('Bitwarden: cards only; a brand is not kept as the issuer', () {
      final r = WalletImport.read(
        'bitwarden_export.json',
        _bytes(bitwarden),
        newId: _newId,
      );
      expect(r.source, ImportSource.bitwarden);
      expect(r.paymentCards, 2);
      expect(r.leftOut, 1);
      final visa = r.items.first;
      expect(visa.item.fields, {
        'cardholder': 'Dana Levi',
        'cardNumber': '4111111111111111',
        'cardExpiry': '08/29',
      });
      expect(visa.cvv, '123');
      final isracard = r.items.last;
      expect(isracard.item.fields['cardExpiry'], '12/27');
      expect(isracard.item.fields['issuer'], 'Other');
      expect(isracard.cvv, isNull);
    });

    test('encrypted exports are refused with a reason', () {
      for (final json in [
        '{"encrypted": true, "items": []}',
        '{"encrypted": true, "vaults": {}}',
        '-----BEGIN PGP MESSAGE-----\nabc',
      ]) {
        expect(
          () => WalletImport.read('e.json', _bytes(json), newId: _newId),
          throwsA(
            isA<ImportFailed>().having(
              (e) => e.problem,
              'problem',
              ImportProblem.encryptedExport,
            ),
          ),
        );
      }
    });

    test('a file with no cards, and a file of another kind', () {
      expect(
        () => WalletImport.read(
          'b.json',
          _bytes('{"encrypted": false, "items": [{"type": 1}]}'),
          newId: _newId,
        ),
        throwsA(
          isA<ImportFailed>().having(
            (e) => e.problem,
            'problem',
            ImportProblem.nothingToImport,
          ),
        ),
      );
      for (final other in ['name,phone\nDana,050', '{"a": 1}', '[]']) {
        expect(
          () => WalletImport.read('x', _bytes(other), newId: _newId),
          throwsA(
            isA<ImportFailed>().having(
              (e) => e.problem,
              'problem',
              ImportProblem.unknown,
            ),
          ),
        );
      }
    });

    test('Catima: shop, number, code, expiry, balance, group, note', () {
      var n = 0;
      final r = WalletImport.read(
        'catima.csv',
        _bytes(catima),
        newId: () => 'c${n++}',
        balanceLabel: 'Balance',
        validFromLabel: 'Valid from',
      );
      expect(r.source, ImportSource.catima);
      expect(r.loyaltyCards, 2);
      final pharm = r.items.first;
      expect(pharm.item.title, 'Super-Pharm');
      expect(pharm.item.fields['shop'], 'Super-Pharm');
      expect(pharm.item.fields['memberNumber'], '778899');
      expect(pharm.item.fields['expiryDate'], '2028-01-01');
      expect(pharm.item.code?.format, CodeFormat.code128);
      expect(pharm.item.code?.value, '778899');
      expect(pharm.item.note, 'Ask for "points", then\nthe receipt');
      expect(pharm.item.pinned, isTrue);
      expect(pharm.item.custom.single.label, 'Balance');
      expect(pharm.item.custom.single.value, '120.50 ILS');
      expect(pharm.folder, 'Food');
      final shufersal = r.items.last;
      expect(shufersal.item.code?.format, CodeFormat.ean13);
      expect(shufersal.item.custom, isEmpty);
    });

    test('Catima zip: pictures become scans; a password is asked for', () {
      final png = Uint8List.fromList([0x89, 0x50, 0x4e, 0x47, 1, 2, 3]);
      final files = {
        'catima.csv': utf8.encode(catima),
        'card_1_front.png': png,
        'card_1_back.png': png,
        'card_1_icon.png': png,
      };
      final open = WalletImport.read('c.zip', _zip(files), newId: _newId);
      expect(
        [for (final i in open.items.first.images) i.side],
        [ScanSide.front, ScanSide.back],
      );
      expect(open.items.last.images, isEmpty);

      final locked = _zip(files, password: 'catima pw');
      ImportProblem? problem(String? password) {
        try {
          WalletImport.read('c.zip', locked, newId: _newId, password: password);
          return null;
        } on ImportFailed catch (e) {
          return e.problem;
        }
      }

      expect(problem(null), ImportProblem.needsPassword);
      expect(problem('wrong'), ImportProblem.wrongPassword);
      expect(problem('catima pw'), isNull);
    });

    test('the encrypted backup file covers the Wallet (codes stay out)', () {
      // Settings, Backup, "Back up everything" (core S-5) takes every
      // `wallet` item and its scans. Security codes are not items: they
      // live in this phone's sealed preferences, so no backup holds them.
      expect(ZtBackup.apps, contains('wallet'));
    });

    test('CSV: quotes, commas, line breaks and empty lines', () {
      expect(WalletImport.parseCsv('a,"b,c"\r\n\r\n"d""e","f\ng"\n'), [
        ['a', 'b,c'],
        [''],
        ['d"e', 'f\ng'],
      ]);
    });
  });

  group('the import screen', () {
    setUp(() => WidgetController.hitTestWarningShouldBeFatal = true);

    Future<void> openSettings(WidgetTester tester, Widget w) async {
      await tester.pumpWidget(w);
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.byKey(const Key('setting-import')));
      await tester.pumpAndSettle();
    }

    testWidgets('Bitwarden: what it found, then saved; twice adds nothing', (
      tester,
    ) async {
      phone(tester);
      final w = app(
        Scaffold(body: ListView(children: const [WalletSettingsRows()])),
      );
      await openSettings(tester, w);
      // The row sits between clearing the clipboard and folders.
      final clip = tester.getRect(find.byKey(const Key('setting-clipboard')));
      final row = tester.getRect(find.byKey(const Key('setting-import')));
      final folders = tester.getRect(find.byKey(const Key('setting-folders')));
      expect(row.top, greaterThanOrEqualTo(clip.bottom));
      expect(row.bottom, lessThanOrEqualTo(folders.top));
      expect(
        find.text('From Proton Pass, Bitwarden or Catima'),
        findsOneWidget,
      );

      files.next = ('bitwarden_export.json', _bytes(bitwarden));
      await tester.tap(find.byKey(const Key('setting-import')));
      await tester.pumpAndSettle();
      expect(find.text('Import from Bitwarden?'), findsOneWidget);
      expect(find.text('2 payment cards'), findsOneWidget);
      expect(
        find.text('One other entry (a login, note or identity) is not read.'),
        findsOneWidget,
      );
      expect(find.textContaining('kept on this phone only'), findsOneWidget);
      final dialog = tester.getRect(find.byKey(const Key('import-confirm')));
      final go = tester.getRect(find.byKey(const Key('import-go')));
      expect(dialog.contains(go.center), isTrue);
      expect(go.width, greaterThan(40));

      await tester.tap(find.byKey(const Key('import-go')));
      await tester.pumpAndSettle();
      expect(repo.items, hasLength(2));
      final saved = repo.items.firstWhere((i) => i.title == 'Everyday Visa');
      expect(saved.field(WalletField.cardNumber), '4111111111111111');
      expect(codes.codes[saved.id], '123');
      expect(find.text('2 cards imported.'), findsOneWidget);
      expect(find.byKey(const Key('import-working')), findsNothing);

      // Again: both are there already.
      await tester.tap(find.byKey(const Key('setting-import')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('import-go')));
      await tester.pumpAndSettle();
      expect(repo.items, hasLength(2));
      expect(
        find.text('No new cards: they were all in the Wallet already.'),
        findsOneWidget,
      );
    });

    testWidgets('Catima with a password: asked, retried, folders and scans', (
      tester,
    ) async {
      phone(tester);
      final w = app(
        Scaffold(body: ListView(children: const [WalletSettingsRows()])),
        folders: const [WalletFolder(id: 'f1', name: 'food', order: 1)],
      );
      await openSettings(tester, w);
      final png = Uint8List.fromList([0x89, 0x50, 0x4e, 0x47, 1]);
      files.next = (
        'catima.zip',
        _zip({
          'catima.csv': utf8.encode(catima),
          'card_1_front.png': png,
        }, password: 'pw'),
      );
      await tester.tap(find.byKey(const Key('setting-import')));
      await tester.pumpAndSettle();
      expect(find.text('Password for this export'), findsOneWidget);
      await tester.enterText(find.byKey(const Key('import-password')), 'no');
      await tester.tap(find.byKey(const Key('import-password-ok')));
      await tester.pumpAndSettle();
      expect(
        find.text("That password doesn't open this file. Try again."),
        findsOneWidget,
      );
      await tester.enterText(find.byKey(const Key('import-password')), 'pw');
      await tester.tap(find.byKey(const Key('import-password-ok')));
      await tester.pumpAndSettle();
      expect(find.text('Import from Catima?'), findsOneWidget);
      expect(find.text('2 loyalty cards'), findsOneWidget);
      // No payment cards, so nothing about security codes.
      expect(find.textContaining('kept on this phone only'), findsNothing);
      await tester.tap(find.byKey(const Key('import-go')));
      await tester.pumpAndSettle();
      expect(repo.items, hasLength(2));
      // "Food" went into the existing "food" folder, no new one.
      expect(repo.folders, hasLength(1));
      expect(repo.items.every((i) => i.folderId == 'f1'), isTrue);
      final pharm = repo.items.firstWhere((i) => i.title == 'Super-Pharm');
      expect(pharm.scans.single.side, ScanSide.front);
      expect(scanStore.files, hasLength(1));
    });

    testWidgets('an encrypted export says how to export again', (tester) async {
      phone(tester);
      await openSettings(
        tester,
        app(Scaffold(body: ListView(children: const [WalletSettingsRows()]))),
      );
      files.next = ('e.json', _bytes('{"encrypted": true, "items": []}'));
      await tester.tap(find.byKey(const Key('setting-import')));
      await tester.pumpAndSettle();
      expect(find.textContaining('This export is encrypted.'), findsOneWidget);
      expect(find.byKey(const Key('import-confirm')), findsNothing);
      expect(repo.items, isEmpty);
    });
  });
}
