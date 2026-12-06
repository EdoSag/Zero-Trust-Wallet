import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:zero_trust_core/zero_trust_core.dart' show ZtAttachmentRef;
import 'package:zerotrust_wallet/model/item_code.dart';
import 'package:zerotrust_wallet/model/wallet_item.dart';
import 'package:zerotrust_wallet/ui/edit_item_page.dart';
import 'package:zerotrust_wallet/ui/item_page.dart';
import 'package:zerotrust_wallet/ui/trash_page.dart';

import 'support/app.dart';

/// A page behind a button, so it can be left like a real one.
Widget opener(Widget page) => Builder(
  builder: (context) => Scaffold(
    body: Center(
      child: TextButton(
        key: const Key('open'),
        onPressed: () => Navigator.of(
          context,
        ).push(MaterialPageRoute<void>(builder: (_) => page)),
        child: const Text('open'),
      ),
    ),
  ),
);

/// A small photo, as a camera would hand it over.
Uint8List photo() {
  final image = img.Image(width: 300, height: 200);
  img.fill(image, color: img.ColorRgb8(30, 60, 200));
  return img.encodeJpg(image);
}

/// Lets real work (pictures decoded and cropped in an isolate) finish.
Future<void> settle(WidgetTester tester) async {
  for (var i = 0; i < 12; i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 40)),
    );
    await tester.pump();
  }
  await tester.pumpAndSettle();
}

ItemScan scanOf(String id, {ScanSide side = ScanSide.front}) => ItemScan(
  ref: ZtAttachmentRef(
    id: id.padLeft(32, '0'),
    key: Uint8List(32),
    size: 3,
    mimeType: 'image/jpeg',
  ),
  side: side,
);

void main() {
  setUp(() => WidgetController.hitTestWarningShouldBeFatal = true);

  testWidgets('a card photo: cropped, kept encrypted, its number offered', (
    tester,
  ) async {
    phone(tester);
    await tester.pumpWidget(
      app(opener(const EditItemPage(type: ItemType.payment))),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('open')));
    await tester.pumpAndSettle();

    // The scans sit under the title, before the fields.
    final title = tester.getRect(find.byKey(const Key('field-title')));
    final scans = tester.getRect(find.byKey(const Key('scans-section')));
    expect(scans.top, greaterThan(title.bottom));
    expect(
      scans.bottom,
      lessThan(tester.getRect(find.byKey(const Key('field-cardholder'))).top),
    );
    // Cards carry no barcode.
    expect(find.byKey(const Key('add-code')), findsNothing);

    pictures.next = photo();
    textReader.text = 'LEUMI\n4111 1111 1111 1111\nVALID THRU 08/29\n';
    await tester.tap(find.byKey(const Key('add-scan')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('scan-camera')));
    await settle(tester);

    // The crop screen, in the card's shape.
    expect(find.byKey(const Key('crop-shape')), findsOneWidget);
    await tester.tap(find.byKey(const Key('crop-done')));
    await settle(tester);

    // What was read, to tick.
    expect(find.text('Found on the scan'), findsOneWidget);
    expect(find.byKey(const Key('found-cardNumber')), findsOneWidget);
    expect(find.byKey(const Key('found-cardExpiry')), findsOneWidget);
    await tester.tap(find.byKey(const Key('found-cardExpiry')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('found-fill')));
    await tester.pumpAndSettle();

    expect(
      tester
          .widget<TextField>(
            find.descendant(
              of: find.byKey(const Key('field-cardNumber')),
              matching: find.byType(TextField),
            ),
          )
          .controller!
          .text,
      '4111111111111111',
    );
    expect(find.byKey(const Key('scan-0')), findsOneWidget);
    expect(find.text('Front'), findsOneWidget);
    expect(scanStore.files, hasLength(1));

    await tester.tap(find.byKey(const Key('save-item')));
    await tester.pumpAndSettle();
    final saved = repo.items.single;
    expect(saved.scans.single.side, ScanSide.front);
    expect(saved.scans.single.ref.mimeType, 'image/jpeg');
    // The unticked expiry was left empty.
    expect(saved.field(WalletField.cardExpiry), '');
    expect(saved.field(WalletField.cardNumber), '4111111111111111');
    // The kept picture is a JPEG with no EXIF, and the photo was cropped.
    final kept = img.decodeJpg(scanStore.files.values.single)!;
    expect(kept.width, lessThan(300));
    expect(kept.exif.isEmpty, isTrue);
  });

  testWidgets('leaving the form without saving drops its new scans', (
    tester,
  ) async {
    phone(tester);
    await tester.pumpWidget(
      app(opener(const EditItemPage(type: ItemType.custom))),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('open')));
    await tester.pumpAndSettle();

    // A PDF, picked as a file: kept as it is, no cropping.
    files.next = ('policy.pdf', Uint8List.fromList('%PDF-1.7 x'.codeUnits));
    await tester.tap(find.byKey(const Key('add-scan')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('scan-file')));
    await settle(tester);
    expect(find.byKey(const Key('crop-shape')), findsNothing);
    expect(find.text('Page 1'), findsOneWidget);
    expect(scanStore.files, hasLength(1));

    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(repo.items, isEmpty);
    expect(scanStore.files, isEmpty);
  });

  testWidgets('leaving while a save is still running keeps its scans', (
    tester,
  ) async {
    phone(tester);
    await tester.pumpWidget(
      app(opener(const EditItemPage(type: ItemType.custom))),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('open')));
    await tester.pumpAndSettle();
    files.next = ('policy.pdf', Uint8List.fromList('%PDF-1.7 x'.codeUnits));
    await tester.tap(find.byKey(const Key('add-scan')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('scan-file')));
    await settle(tester);
    expect(scanStore.files, hasLength(1));

    // A slow save, and the person goes back before it finishes.
    final hold = repo.holdSaves = Completer<void>();
    await tester.tap(find.byKey(const Key('save-item')));
    await tester.pump();
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(scanStore.files, hasLength(1));
    hold.complete();
    await tester.pumpAndSettle();
    // Saved with its scan, and the scan's file is still there.
    expect(repo.items.single.scans, hasLength(1));
    expect(scanStore.files, hasLength(1));
    expect(scanStore.deleted, isEmpty);
  });

  testWidgets('removing a scan deletes its file once saved', (tester) async {
    phone(tester);
    final item = club.copyWith(scans: [scanOf('1'), scanOf('2')]);
    await tester.pumpWidget(
      app(
        opener(EditItemPage(type: item.type, item: item)),
        items: [item],
      ),
    );
    scanStore.files[scanOf('1').ref.id] = photo();
    scanStore.files[scanOf('2').ref.id] = photo();
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('open')));
    await settle(tester);

    await tester.tap(
      find.descendant(
        of: find.byKey(const Key('scan-0')),
        matching: find.byIcon(Icons.close),
      ),
    );
    await tester.pumpAndSettle();
    // Not yet: leaving now would keep it.
    expect(scanStore.deleted, isEmpty);
    await tester.tap(find.byKey(const Key('save-item')));
    await tester.pumpAndSettle();
    expect(repo.item('club').scans, [scanOf('2')]);
    expect(scanStore.deleted, [scanOf('1').ref.id]);
  });

  testWidgets('a loyalty card: typed barcode fills the member number', (
    tester,
  ) async {
    phone(tester);
    await tester.pumpWidget(
      app(opener(const EditItemPage(type: ItemType.loyalty))),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('open')));
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.byKey(const Key('add-code')));
    await tester.tap(find.byKey(const Key('add-code')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('code-type')));
    await tester.pumpAndSettle();

    // EAN-13 needs 12 or 13 digits.
    await tester.enterText(find.byKey(const Key('code-value-field')), '123');
    await tester.tap(find.byKey(const Key('code-format-field')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('EAN-13').last);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('code-ok')));
    await tester.pumpAndSettle();
    expect(find.textContaining("can't be a EAN-13 code"), findsOneWidget);

    await tester.enterText(
      find.byKey(const Key('code-value-field')),
      '5901234123457',
    );
    await tester.tap(find.byKey(const Key('code-ok')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('code-section')), findsOneWidget);
    // The code's buttons fit the screen.
    final remove = tester.getRect(find.byKey(const Key('remove-code')));
    expect(remove.right, lessThanOrEqualTo(360));

    await tester.enterText(find.byKey(const Key('field-shop')), 'Super-Pharm');
    await tester.tap(find.byKey(const Key('save-item')));
    await tester.pumpAndSettle();
    final saved = repo.items.single;
    expect(
      saved.code,
      const ItemCode(value: '5901234123457', format: CodeFormat.ean13),
    );
    expect(saved.field(WalletField.memberNumber), '5901234123457');
  });

  testWidgets('the item page: code full screen at full brightness', (
    tester,
  ) async {
    phone(tester);
    final item = club.copyWith(
      code: () =>
          const ItemCode(value: '5901234123457', format: CodeFormat.ean13),
    );
    await tester.pumpWidget(
      app(opener(const ItemPage(itemId: 'club')), items: [item]),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('open')));
    await tester.pumpAndSettle();

    final code = tester.getRect(find.byKey(const Key('item-code')));
    expect(code.left, greaterThanOrEqualTo(0));
    expect(code.right, lessThanOrEqualTo(360));
    // Above the details.
    expect(
      code.bottom,
      lessThanOrEqualTo(tester.getRect(find.byKey(const Key('row-shop'))).top),
    );
    await tester.tap(find.byKey(const Key('item-code')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('full-code')), findsOneWidget);
    expect(bridge.brightness, [true]);
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(bridge.brightness, [true, false]);
  });

  testWidgets('scans of a card stay covered until the owner confirms', (
    tester,
  ) async {
    phone(tester);
    final item = visa.copyWith(
      scans: [
        scanOf('1'),
        scanOf('2', side: ScanSide.back),
      ],
    );
    await tester.pumpWidget(
      app(opener(const ItemPage(itemId: 'visa')), items: [item]),
    );
    scanStore.files[scanOf('1').ref.id] = photo();
    scanStore.files[scanOf('2').ref.id] = photo();
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('open')));
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(
      find.byKey(const Key('item-scans')),
      100,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Front'), findsOneWidget);
    expect(find.text('Back'), findsOneWidget);
    // A lock, not the picture.
    expect(find.byIcon(Icons.lock_outline), findsNWidgets(2));
    expect(find.byType(Image), findsNothing);

    await tester.ensureVisible(find.byKey(const Key('item-scan-1')));
    await tester.pumpAndSettle();
    reveal.answer = false;
    await tester.tap(find.byKey(const Key('item-scan-1')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('scan-image')), findsNothing);

    reveal.answer = true;
    await tester.tap(find.byKey(const Key('item-scan-1')));
    await settle(tester);
    expect(find.byKey(const Key('scan-image')), findsOneWidget);
    expect(find.textContaining('(2/2)'), findsOneWidget);

    await tester.tap(find.byKey(const Key('scan-save-copy')));
    await settle(tester);
    expect(files.saved.single, endsWith('2.jpg'));
  });

  testWidgets('editing an ID with only scans asks first too', (tester) async {
    phone(tester);
    // No secret field filled in, but a scan of the document.
    final item = passport.copyWith(fields: const {}, scans: [scanOf('1')]);
    await tester.pumpWidget(
      app(opener(const ItemPage(itemId: 'passport')), items: [item]),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('open')));
    await tester.pumpAndSettle();
    reveal.answer = false;
    await tester.tap(find.byKey(const Key('edit-item')));
    await tester.pumpAndSettle();
    expect(reveal.asked, 1);
    expect(find.byKey(const Key('save-item')), findsNothing);
    reveal.answer = true;
    await tester.tap(find.byKey(const Key('edit-item')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('save-item')), findsOneWidget);
  });

  testWidgets('deleting for good takes the scans with it', (tester) async {
    phone(tester);
    final item = club.copyWith(
      scans: [scanOf('1')],
      trashedAt: () => testToday,
    );
    await tester.pumpWidget(app(const TrashPage(), items: [item]));
    scanStore.files[scanOf('1').ref.id] = photo();
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Delete for good'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete for good').last);
    await tester.pumpAndSettle();
    expect(repo.items, isEmpty);
    expect(scanStore.files, isEmpty);
  });
}
