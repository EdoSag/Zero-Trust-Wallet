import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zerotrust_wallet/model/wallet_item.dart';
import 'package:zerotrust_wallet/ui/folders_page.dart';
import 'package:zerotrust_wallet/ui/home_page.dart';
import 'package:zerotrust_wallet/ui/item_page.dart';
import 'package:zerotrust_wallet/ui/settings_page.dart';
import 'package:zerotrust_wallet/ui/trash_page.dart';

import 'support/app.dart';

Text textOf(WidgetTester tester, String key) =>
    tester.widget<Text>(find.byKey(Key(key)));

void main() {
  testWidgets('empty: says what to add, and the add button is in reach', (
    tester,
  ) async {
    phone(tester);
    await tester.pumpWidget(app(const HomePage()));
    await tester.pumpAndSettle();
    expect(find.text('Your wallet is empty'), findsOneWidget);
    final add = tester.getRect(find.byKey(const Key('add-item')));
    expect(add.right, lessThanOrEqualTo(360));
    expect(add.center.dx, greaterThan(180));
    expect(add.bottom, lessThanOrEqualTo(740));
    expect(add.top, greaterThan(600));
    expect(
      tester.getRect(find.byKey(const Key('empty-body'))).bottom,
      lessThan(add.top),
    );
  });

  testWidgets('the list: sections in order, numbers masked, expiry shown', (
    tester,
  ) async {
    phone(tester);
    await tester.pumpWidget(
      app(const HomePage(), items: const [club, passport, visa]),
    );
    await tester.pumpAndSettle();

    final payment = tester.getRect(find.byKey(const Key('section-payment')));
    final identity = tester.getRect(find.byKey(const Key('section-identity')));
    final loyalty = tester.getRect(find.byKey(const Key('section-loyalty')));
    expect(payment.top, lessThan(identity.top));
    expect(identity.top, lessThan(loyalty.top));
    // The card sits under its own heading.
    final card = tester.getRect(find.byKey(const Key('item-visa')));
    expect(card.top, greaterThan(payment.bottom));
    expect(card.bottom, lessThanOrEqualTo(identity.top));

    // Only the last four digits, never the whole number.
    expect(textOf(tester, 'subtitle-visa').data, 'Visa •••• 1111');
    expect(find.textContaining('4111111111111111'), findsNothing);
    // The passport's ID number is not in the list either.
    expect(find.textContaining('30012345'), findsNothing);
    expect(textOf(tester, 'subtitle-passport').data, 'Passport · Dana Levi');
    // Passport runs out on 20 December: a badge at the row's end.
    final badge = find.text('Expires in 19 days');
    expect(badge, findsOneWidget);
    expect(
      tester.getRect(badge).center.dx,
      greaterThan(
        tester.getRect(find.byKey(const Key('item-passport'))).center.dx,
      ),
    );
  });

  testWidgets('search finds names but never secret numbers', (tester) async {
    phone(tester);
    await tester.pumpWidget(
      app(const HomePage(), items: const [club, passport, visa]),
    );
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('search')), 'super');
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('item-club')), findsOneWidget);
    expect(find.byKey(const Key('item-visa')), findsNothing);

    await tester.enterText(find.byKey(const Key('search')), '1111');
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('item-visa')), findsNothing);
    expect(find.textContaining('Nothing matches'), findsOneWidget);
  });

  testWidgets('a card number shows only after the owner confirms', (
    tester,
  ) async {
    phone(tester);
    await tester.pumpWidget(app(const ItemPage(itemId: 'visa'), items: [visa]));
    await tester.pumpAndSettle();

    // The card face first, then the rows under it.
    final face = tester.getRect(find.byKey(const Key('card-face')));
    expect(face.width, greaterThan(300));
    expect(
      tester.getRect(find.byKey(const Key('row-cardNumber'))).top,
      greaterThanOrEqualTo(face.bottom),
    );
    expect(textOf(tester, 'card-face-number').data, '•••• 1111');
    expect(textOf(tester, 'value-cardNumber').data, '•••• 1111');

    // Refused: stays hidden, nothing copied.
    reveal.answer = false;
    await tester.tap(find.byKey(const Key('reveal-cardNumber')));
    await tester.pumpAndSettle();
    expect(textOf(tester, 'value-cardNumber').data, '•••• 1111');
    await tester.tap(find.byKey(const Key('copy-cardNumber')));
    await tester.pumpAndSettle();
    expect(bridge.copied, isEmpty);

    // Confirmed: shown in groups, and copied as digits, to be cleared.
    reveal.answer = true;
    await tester.tap(find.byKey(const Key('reveal-cardNumber')));
    await tester.pumpAndSettle();
    expect(textOf(tester, 'value-cardNumber').data, '4111 1111 1111 1111');
    // The face never shows the whole number.
    expect(textOf(tester, 'card-face-number').data, '•••• 1111');
    await tester.tap(find.byKey(const Key('copy-cardNumber')));
    await tester.pumpAndSettle();
    expect(bridge.copied.single, (
      '4111111111111111',
      const Duration(seconds: 60),
    ));
    // One confirmation covers both.
    expect(reveal.asked, 3);

    // Hidden again by itself.
    await tester.pump(ItemPage.showFor);
    await tester.pumpAndSettle();
    expect(textOf(tester, 'value-cardNumber').data, '•••• 1111');
  });

  testWidgets('editing a card asks first, since the form shows the number', (
    tester,
  ) async {
    phone(tester);
    await tester.pumpWidget(app(const ItemPage(itemId: 'visa'), items: [visa]));
    await tester.pumpAndSettle();
    reveal.answer = false;
    await tester.tap(find.byKey(const Key('edit-item')));
    await tester.pumpAndSettle();
    expect(reveal.asked, 1);
    expect(find.byKey(const Key('field-cardNumber')), findsNothing);

    reveal.answer = true;
    await tester.tap(find.byKey(const Key('edit-item')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('field-cardNumber')), findsOneWidget);
  });

  testWidgets('editing an item with nothing hidden does not ask', (
    tester,
  ) async {
    phone(tester);
    await tester.pumpWidget(app(const ItemPage(itemId: 'club'), items: [club]));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('edit-item')));
    await tester.pumpAndSettle();
    expect(reveal.asked, 0);
    expect(find.byKey(const Key('field-memberNumber')), findsOneWidget);
  });

  testWidgets('the security code: shown from this phone, or says it is not', (
    tester,
  ) async {
    phone(tester);
    await tester.pumpWidget(
      app(
        const ItemPage(itemId: 'visa'),
        items: [visa],
        cvv: {'visa': '123'},
      ),
    );
    await tester.pumpAndSettle();
    expect(textOf(tester, 'value-cvv').data, '•••');
    await tester.tap(find.byKey(const Key('reveal-cvv')));
    await tester.pumpAndSettle();
    expect(textOf(tester, 'value-cvv').data, '123');
    // Right under the expiry.
    expect(
      tester.getRect(find.byKey(const Key('row-cvv'))).top,
      greaterThanOrEqualTo(
        tester.getRect(find.byKey(const Key('row-cardExpiry'))).bottom,
      ),
    );

    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(app(const ItemPage(itemId: 'visa'), items: [visa]));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('reveal-cvv')), findsNothing);
    expect(find.textContaining('Not on this phone'), findsOneWidget);
  });

  testWidgets('adding a card: number cleaned, code kept on this phone only', (
    tester,
  ) async {
    phone(tester);
    await tester.pumpWidget(app(const HomePage()));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('add-item')));
    await tester.pumpAndSettle();
    // Every type fits the sheet on a small phone.
    await tester.ensureVisible(find.byKey(const Key('add-custom')));
    await tester.tap(find.byKey(const Key('add-payment')));
    await tester.pumpAndSettle();

    await tester.enterText(find.byKey(const Key('field-title')), 'Travel');
    await tester.enterText(
      find.byKey(const Key('field-cardholder')),
      'Dana Levi',
    );
    await tester.enterText(
      find.byKey(const Key('field-cardNumber')),
      '4111 1111 1111 1112',
    );
    await tester.pumpAndSettle();
    expect(find.textContaining("doesn't look right"), findsOneWidget);
    await tester.enterText(
      find.byKey(const Key('field-cardNumber')),
      '4111 1111 1111 1111',
    );
    await tester.pumpAndSettle();
    expect(find.textContaining("doesn't look right"), findsNothing);

    // A wrong expiry stops the save.
    await tester.enterText(find.byKey(const Key('field-cardExpiry')), '14/29');
    await tester.tap(find.byKey(const Key('save-item')));
    await tester.pumpAndSettle();
    expect(find.text('Use month and year, like 08/27'), findsOneWidget);
    expect(repo.items, isEmpty);

    await tester.enterText(find.byKey(const Key('field-cardExpiry')), '8/2029');
    await tester.enterText(find.byKey(const Key('field-cvv')), '321');
    await tester.tap(find.byKey(const Key('save-item')));
    await tester.pumpAndSettle();

    final saved = repo.items.single;
    expect(saved.type, ItemType.payment);
    expect(saved.title, 'Travel');
    expect(saved.field(WalletField.cardNumber), '4111111111111111');
    expect(saved.field(WalletField.cardExpiry), '08/29');
    // The code is on this phone, and nowhere in the synced item.
    expect(codes.codes[saved.id], '321');
    expect(saved.toJson().toString(), isNot(contains('321')));
    // Back on the list.
    expect(find.byKey(Key('item-${saved.id}')), findsOneWidget);
  });

  testWidgets('a second try after the code could not be kept adds no copy', (
    tester,
  ) async {
    phone(tester);
    await tester.pumpWidget(app(const HomePage()));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('add-item')));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byKey(const Key('add-custom')));
    await tester.tap(find.byKey(const Key('add-payment')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('field-title')), 'Travel');
    await tester.enterText(
      find.byKey(const Key('field-cardNumber')),
      '4111 1111 1111 1111',
    );
    await tester.enterText(find.byKey(const Key('field-cvv')), '321');

    // The card is saved, the code is not: the form stays open.
    codes.failWrites = true;
    await tester.tap(find.byKey(const Key('save-item')));
    await tester.pumpAndSettle();
    expect(repo.items, hasLength(1));
    expect(codes.codes, isEmpty);
    expect(find.byKey(const Key('save-item')), findsOneWidget);

    codes.failWrites = false;
    await tester.tap(find.byKey(const Key('save-item')));
    await tester.pumpAndSettle();
    final saved = repo.items.single;
    expect(codes.codes[saved.id], '321');
    expect(find.byKey(Key('item-${saved.id}')), findsOneWidget);
  });

  testWidgets('custom fields: own labels, hidden values masked', (
    tester,
  ) async {
    phone(tester);
    await tester.pumpWidget(app(const HomePage()));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('add-item')));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byKey(const Key('add-custom')));
    await tester.tap(find.byKey(const Key('add-custom')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('field-title')), 'Gym locker');
    await tester.enterText(find.byKey(const Key('custom-label-0')), 'Code');
    await tester.enterText(find.byKey(const Key('custom-value-0')), '4321');
    await tester.tap(find.byKey(const Key('custom-secret-0')));
    await tester.pumpAndSettle();
    // The delete button sits beside the label, inside the screen.
    final label = tester.getRect(find.byKey(const Key('custom-label-0')));
    final remove = tester.getRect(find.byTooltip('Remove field'));
    expect(remove.left, greaterThanOrEqualTo(label.right));
    expect(remove.right, lessThanOrEqualTo(360));
    await tester.tap(find.byKey(const Key('save-item')));
    await tester.pumpAndSettle();
    final saved = repo.items.single;
    expect(saved.custom.single.secret, isTrue);

    await tester.tap(find.byKey(Key('item-${saved.id}')));
    await tester.pumpAndSettle();
    expect(textOf(tester, 'value-custom-0').data, '••••••••');
  });

  testWidgets('trash: put back, or delete for good with its code', (
    tester,
  ) async {
    phone(tester);
    await tester.pumpWidget(
      app(
        const ItemPage(itemId: 'visa'),
        items: [visa],
        cvv: {'visa': '123'},
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('item-menu')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('menu-trash')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Move to trash').last);
    await tester.pumpAndSettle();
    expect(repo.item('visa').trashed, isTrue);

    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(
      app(
        const TrashPage(),
        items: [visa.copyWith(trashedAt: () => DateTime.now())],
        cvv: {'visa': '123'},
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Deleted in 30 days'), findsOneWidget);
    await tester.tap(find.byKey(const Key('restore-visa')));
    await tester.pumpAndSettle();
    expect(repo.item('visa').trashed, isFalse);
    expect(find.byKey(const Key('trashed-visa')), findsNothing);

    await repo.trash(repo.item('visa'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('delete-visa')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete for good').last);
    await tester.pumpAndSettle();
    expect(repo.items, isEmpty);
    expect(codes.codes, isEmpty);
  });

  testWidgets('folders: make one, file a card, filter by it', (tester) async {
    phone(tester);
    await tester.pumpWidget(
      app(const FoldersPage(), items: const [visa, club]),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('add-folder')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('folder-name')), 'Travel');
    await tester.tap(find.byKey(const Key('folder-name-ok')));
    await tester.pumpAndSettle();
    final folder = repo.folders.single;
    expect(folder.name, 'Travel');
    // The same name again is refused.
    await tester.tap(find.byKey(const Key('add-folder')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('folder-name')), 'travel');
    await tester.tap(find.byKey(const Key('folder-name-ok')));
    await tester.pumpAndSettle();
    expect(
      find.text('There is already a folder with this name'),
      findsOneWidget,
    );
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();

    await repo.save(repo.item('visa').copyWith(folderId: () => folder.id));
    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(
      app(
        const HomePage(),
        items: [repo.item('visa'), club],
        folders: [folder],
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(Key('folder-${folder.id}')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('item-visa')), findsOneWidget);
    expect(find.byKey(const Key('item-club')), findsNothing);
    // The chips sit between the search bar and the list.
    final chips = tester.getRect(find.byKey(const Key('folder-chips')));
    expect(
      chips.top,
      greaterThanOrEqualTo(
        tester.getRect(find.byKey(const Key('search'))).bottom,
      ),
    );
    expect(
      tester.getRect(find.byKey(const Key('item-visa'))).top,
      greaterThanOrEqualTo(chips.bottom),
    );
  });

  testWidgets('settings rows: clipboard time, folders, trash', (tester) async {
    phone(tester);
    await tester.pumpWidget(
      app(Scaffold(body: ListView(children: const [WalletSettingsRows()]))),
    );
    await tester.pumpAndSettle();
    expect(find.text('After 60 seconds'), findsOneWidget);
    await tester.ensureVisible(find.byKey(const Key('setting-clipboard')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('setting-clipboard')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('clipboard-30')));
    await tester.pumpAndSettle();
    expect(find.text('After 30 seconds'), findsOneWidget);
    expect(find.text('The trash is empty'), findsOneWidget);
    final rows = [
      for (final k in ['setting-clipboard', 'setting-folders', 'setting-trash'])
        tester.getRect(find.byKey(Key(k))),
    ];
    expect(rows[0].bottom, lessThanOrEqualTo(rows[1].top));
    expect(rows[1].bottom, lessThanOrEqualTo(rows[2].top));
  });
}
