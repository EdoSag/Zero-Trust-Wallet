import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zero_trust_core/zero_trust_core.dart';
import 'package:zerotrust_wallet/data/wallet_family.dart';
import 'package:zerotrust_wallet/model/family_share.dart';
import 'package:zerotrust_wallet/model/wallet_item.dart';
import 'package:zerotrust_wallet/ui/folders_page.dart';
import 'package:zerotrust_wallet/ui/home_page.dart';
import 'package:zerotrust_wallet/ui/item_page.dart';
import 'package:zt_sharing_ui/zt_sharing_ui.dart';

import 'support/app.dart';

const levi = (id: 'c1', name: 'Levi family');
const grandparents = (id: 'c2', name: '');

final scanned = passport.copyWith(
  scans: [
    ItemScan(
      ref: ZtAttachmentRef(
        id: '1'.padLeft(32, '0'),
        key: Uint8List(32),
        size: 3,
        mimeType: 'image/jpeg',
      ),
      side: ScanSide.page,
    ),
  ],
  folderId: () => 'docs',
  pinned: true,
  remind: false,
);

/// Yossi's insurance card, as the circle shows it to Dana.
final yossiCard = FamilyItem(
  item: const WalletItem(
    id: 'ins',
    type: ItemType.insurance,
    fields: {
      'insurer': 'Maccabi',
      'policyNumber': '55501234',
      'phone': '*3555',
    },
  ),
  circleId: 'c1',
  circleName: 'Levi family',
  ownerName: 'Yossi',
);

final yossiVisa = FamilyItem(
  item: visa,
  circleId: 'c1',
  circleName: 'Levi family',
  ownerName: 'Yossi',
);

LocalItem row(String id, Map<String, Object?>? json, {bool deleted = false}) =>
    LocalItem(
      itemId: id,
      updatedAt: DateTime.utc(2026),
      json: json,
      deleted: deleted,
    );

void main() {
  group('what a circle gets', () {
    const docs = WalletFolder(id: 'docs', name: 'Documents');

    test('items shown directly or through their folder; not the trash', () {
      final want = FamilyShare.itemsFor(
        'c1',
        'me',
        [
          visa.copyWith(familyCircle: () => 'c1'),
          passport.copyWith(folderId: () => 'docs'),
          // Its own choice wins over the folder's.
          club.copyWith(folderId: () => 'docs', familyCircle: () => 'c2'),
          passport
              .copyWith(familyCircle: () => 'c1')
              .copyWith(trashedAt: () => DateTime(2026)),
        ],
        [docs.copyWith(familyCircle: () => 'c1')],
        (i) => i.title.isEmpty ? i.type.name : i.title,
      );
      expect(want.keys, {'wallet/item/me/visa', 'wallet/item/me/passport'});
      expect(FamilyShare.ownerOf('wallet/item/me/visa'), 'me');
      // The shared publisher's default rule for what this account may
      // remove: its own copies only.
      expect(ztFamilyWrittenBy('wallet/item/me/visa', 'me'), isTrue);
      expect(ztFamilyWrittenBy('wallet/item/mel/visa', 'me'), isFalse);
    });

    test('a copy: no scans, filing or reminder choice, with a summary', () {
      final copy = FamilyShare.copyOf(
        scanned.copyWith(familyCircle: () => 'c1'),
        'Passport',
      );
      expect(copy['kind'], 'wallet.item');
      expect(copy.containsKey('scans'), isFalse);
      expect(copy.containsKey('folder'), isFalse);
      expect(copy.containsKey('pinned'), isFalse);
      expect(copy.containsKey('noRemind'), isFalse);
      expect(copy.containsKey('family'), isFalse);
      expect(copy['fields'], passport.fields);
      final summary = ZtFamilySummary.of(copy)!;
      expect(summary.title, 'Passport');
      expect(summary.kind, 'wallet.item');
      expect(summary.due!.toLocal(), DateTime(2026, 12, 20));

      // And read back by another member, the same item.
      final back = FamilyShare.readCopy('wallet/item/me/passport', copy)!;
      expect(back.id, 'passport');
      expect(back.fields, passport.fields);
      expect(back.scans, isEmpty);
      expect(back.pinned, isFalse);
      // Even if a copy claimed scans, none are read.
      expect(
        FamilyShare.readCopy('wallet/item/me/p', {
          ...copy,
          'scans': scanned.toJson()['scans'],
        })!.scans,
        isEmpty,
      );
      expect(FamilyShare.readCopy('wallet/item/me/p', {'kind': 'x'}), isNull);
      expect(FamilyShare.readCopy('wallet/item/p', copy), isNull);
    });

    test('only changes are written; only this account\'s copies go', () {
      final same = FamilyShare.copyOf(visa, 'Visa');
      final circle = ZtFamilyCircle(
        spaceId: 'c1',
        myUserId: 'me',
        items: [
          row('wallet/item/me/visa', same),
          row('wallet/item/me/old', same),
          row('wallet/item/yossi/ins', same),
          row('tasks/item/me/t1', {'kind': 'tasks.item'}),
          row('family.circle', {'name': 'Levi family'}),
        ],
      );
      // What the shared publisher writes for the wallet's publication,
      // with its default rule for what goes.
      final changes = ztFamilyDiff(
        existing: circle.items,
        want: {
          'wallet/item/me/visa': same,
          'wallet/item/me/club': FamilyShare.copyOf(club, 'Club'),
        },
        app: FamilyShare.app,
        mayDelete: (i) => ztFamilyWrittenBy(i.itemId, circle.myUserId),
      );
      expect(changes.save.keys, ['wallet/item/me/club']);
      expect(changes.delete, {'wallet/item/me/old'});
    });

    test('the publication asks each circle for this account\'s items', () {
      final publication = walletPublication(
        [
          visa.copyWith(familyCircle: () => 'c1'),
          club.copyWith(familyCircle: () => 'c2'),
        ],
        const [],
        (i) => i.title,
      );
      expect(publication.app, 'wallet');
      expect(publication.mayDelete, isNull);
      expect(
        publication
            .want(const ZtFamilyCircle(spaceId: 'c1', myUserId: 'me'))
            .keys,
        ['wallet/item/me/visa'],
      );
      expect(
        publication
            .want(const ZtFamilyCircle(spaceId: 'c2', myUserId: 'you'))
            .keys,
        ['wallet/item/you/club'],
      );
    });
  });

  group('screens', () {
    setUp(() => WidgetController.hitTestWarningShouldBeFatal = true);

    testWidgets('show an item in a circle, after saying what is seen', (
      tester,
    ) async {
      phone(tester);
      await tester.pumpWidget(
        app(
          const ItemPage(itemId: 'visa'),
          items: [visa],
          circles: [levi, grandparents],
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('family-row')), findsNothing);

      await tester.tap(find.byKey(const Key('item-menu')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('menu-family')));
      await tester.pumpAndSettle();
      expect(
        find.textContaining('Scans and a card\'s security code stay with you'),
        findsOneWidget,
      );
      // A circle with no name yet still has one to pick.
      expect(find.text('Family circle'), findsOneWidget);
      final warning = tester.getRect(find.byKey(const Key('family-warning')));
      final choice = tester.getRect(find.byKey(const Key('family-c1')));
      expect(choice.top, greaterThanOrEqualTo(warning.bottom));
      await tester.tap(find.byKey(const Key('family-c1')));
      await tester.pumpAndSettle();

      expect(repo.item('visa').familyCircle, 'c1');
      expect(find.text('Shown in Levi family'), findsOneWidget);
      final shownRow = tester.getRect(find.byKey(const Key('family-row')));
      expect(shownRow.right, lessThanOrEqualTo(360));

      // Taken out again from the row.
      await tester.tap(find.byKey(const Key('family-row')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('family-off')));
      await tester.pumpAndSettle();
      expect(repo.item('visa').familyCircle, isNull);
      expect(find.byKey(const Key('family-row')), findsNothing);
    });

    testWidgets('no circle yet: says to join one in ZT Family', (tester) async {
      phone(tester);
      await tester.pumpWidget(
        app(const ItemPage(itemId: 'club'), items: [club]),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('item-menu')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('menu-family')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('family-none')), findsOneWidget);
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();
      expect(repo.item('club').familyCircle, isNull);
    });

    testWidgets('a folder shown in a circle shows what is in it', (
      tester,
    ) async {
      phone(tester);
      const docs = WalletFolder(id: 'docs', name: 'Documents');
      await tester.pumpWidget(
        app(
          const FoldersPage(),
          items: [passport.copyWith(folderId: () => 'docs')],
          folders: [docs],
          circles: [levi],
        ),
      );
      await tester.pumpAndSettle();
      final rowRect = tester.getRect(find.byKey(const Key('folder-row-docs')));
      final button = tester.getRect(
        find.byKey(const Key('folder-family-docs')),
      );
      expect(button.right, lessThanOrEqualTo(rowRect.right));
      expect(button.top, greaterThanOrEqualTo(rowRect.top));

      await tester.tap(find.byKey(const Key('folder-family-docs')));
      await tester.pumpAndSettle();
      expect(find.textContaining('every item in this folder'), findsOneWidget);
      await tester.tap(find.byKey(const Key('family-c1')));
      await tester.pumpAndSettle();
      expect(repo.folders.single.familyCircle, 'c1');
      expect(find.text('One item · Shown in Levi family'), findsOneWidget);

      // The item says how it is shown, and that its own choice is separate.
      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(
        app(
          const ItemPage(itemId: 'passport'),
          items: [passport.copyWith(folderId: () => 'docs')],
          folders: [docs.copyWith(familyCircle: () => 'c1')],
          circles: [levi],
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Shown in Levi family'), findsOneWidget);
      expect(find.text('Through the folder Documents'), findsOneWidget);
      await tester.tap(find.byKey(const Key('family-row')));
      await tester.pumpAndSettle();
      expect(
        find.text(
          'Everything in the folder Documents is shown in Levi family.',
        ),
        findsOneWidget,
      );
    });

    testWidgets('changes reach the circles once, after they settle', (
      tester,
    ) async {
      phone(tester);
      await tester.pumpWidget(
        app(const HomePage(), items: [visa, club], circles: [levi]),
      );
      await tester.pumpAndSettle();
      await tester.pump(const Duration(seconds: 3));
      expect(familySync.calls, hasLength(1));
      familySync.calls.clear();

      await repo.save(visa.copyWith(familyCircle: () => 'c1'));
      await tester.pump();
      await repo.save(club.copyWith(familyCircle: () => 'c1'));
      await tester.pump(const Duration(milliseconds: 500));
      expect(familySync.calls, isEmpty);
      await tester.pump(const Duration(seconds: 3));
      expect(familySync.calls, hasLength(1));
      expect(
        {
          for (final i in familySync.calls.single)
            if (i.circle != null) i.title,
        },
        {'Everyday Visa', 'Super-Pharm'},
      );
      await tester.pumpAndSettle();
      // Shared items carry the family icon in the list.
      expect(find.byKey(const Key('shared-visa')), findsOneWidget);
    });

    testWidgets('family items: their own section, read-only, no code', (
      tester,
    ) async {
      phone(tester);
      await tester.pumpWidget(
        app(
          const HomePage(),
          items: [club],
          familyItems: [yossiCard, yossiVisa],
        ),
      );
      await tester.pumpAndSettle();
      final heading = tester.getRect(find.byKey(const Key('section-family')));
      final own = tester.getRect(find.byKey(const Key('item-club')));
      expect(heading.top, greaterThanOrEqualTo(own.bottom));
      expect(find.text('From Yossi'), findsOneWidget);
      // A family copy of a card shows no more than an own one would.
      expect(find.textContaining('4111111111111111'), findsNothing);

      await tester.tap(find.byKey(const Key('family-c1/visa')));
      await tester.pumpAndSettle();
      expect(find.text('Shared by Yossi in Levi family'), findsOneWidget);
      expect(find.byKey(const Key('edit-item')), findsNothing);
      expect(find.byKey(const Key('item-menu')), findsNothing);
      expect(find.byKey(const Key('row-cvv')), findsNothing);
      // The number still asks for the fingerprint before it shows.
      expect(find.text('4111 1111 1111 1111'), findsNothing);
      await tester.tap(find.byKey(const Key('reveal-cardNumber')));
      await tester.pumpAndSettle();
      expect(reveal.asked, 1);
      expect(find.text('4111 1111 1111 1111'), findsOneWidget);
    });

    testWidgets('only family items: the list, not the empty wallet', (
      tester,
    ) async {
      phone(tester);
      await tester.pumpWidget(
        app(
          const HomePage(),
          familyItems: [yossiCard],
          locale: const Locale('he'),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('empty-body')), findsNothing);
      expect(find.text('מהמשפחה'), findsOneWidget);
      expect(find.text('מאת Yossi'), findsOneWidget);
    });
  });
}
