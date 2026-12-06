import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zero_trust_core/zero_trust_core.dart';
import 'package:zerotrust_wallet/ui/home_page.dart';
import 'package:zerotrust_wallet/ui/item_page.dart';

import 'support/app.dart';

/// A tablet held sideways.
void tablet(WidgetTester tester) {
  tester.view.physicalSize = const Size(1280 * 2, 800 * 2);
  tester.view.devicePixelRatio = 2;
  addTearDown(tester.view.reset);
}

void main() {
  setUp(() => WidgetController.hitTestWarningShouldBeFatal = true);

  testWidgets('a tablet shows the list and the open item side by side', (
    tester,
  ) async {
    tablet(tester);
    await tester.pumpWidget(app(const HomePage(), items: [visa, club]));
    await tester.pumpAndSettle();
    // Nothing open yet: a hint beside the list.
    expect(find.byKey(const Key('detail-hint')), findsOneWidget);
    final list = tester.getRect(find.byKey(const Key('item-visa')));
    final pane = tester.getRect(find.byKey(const Key('detail-pane')));
    expect(list.right, lessThanOrEqualTo(pane.left));
    expect(list.width, lessThanOrEqualTo(HomePage.listWidth));
    expect(pane.right, 1280);

    await tester.tap(find.byKey(const Key('item-club')));
    await tester.pumpAndSettle();
    // Opened beside the list, not as a page over it.
    expect(find.byKey(const Key('item-visa')), findsOneWidget);
    final page = find.byType(ItemPage);
    expect(page, findsOneWidget);
    expect(tester.getRect(page).left, greaterThanOrEqualTo(pane.left));
    expect(
      tester.widget<ListTile>(find.byKey(const Key('item-club'))).selected,
      isTrue,
    );
    // The add button sits over the list, not the open item.
    final add = tester.getRect(find.byKey(const Key('add-item')));
    expect(add.right, lessThanOrEqualTo(pane.left));

    // Another item replaces it.
    await tester.tap(find.byKey(const Key('item-visa')));
    await tester.pumpAndSettle();
    expect(tester.widget<ItemPage>(find.byType(ItemPage)).itemId, 'visa');

    // Moving it to the trash leaves the list and shows the hint again.
    await tester.tap(find.byKey(const Key('item-menu')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('menu-trash')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Move to trash').last);
    await tester.pumpAndSettle();
    expect(repo.item('visa').trashed, isTrue);
    expect(find.byType(HomePage), findsOneWidget);
    expect(find.byType(ItemPage), findsNothing);
    expect(find.byKey(const Key('detail-hint')), findsOneWidget);
  });

  testWidgets('in Hebrew the list is on the right', (tester) async {
    tablet(tester);
    await tester.pumpWidget(
      app(const HomePage(), items: [visa], locale: ZtLanguages.hebrew),
    );
    await tester.pumpAndSettle();
    final list = tester.getRect(find.byKey(const Key('item-visa')));
    final pane = tester.getRect(find.byKey(const Key('detail-pane')));
    expect(list.left, greaterThanOrEqualTo(pane.right));
    expect(list.right, 1280);
    expect(
      find.text('אפשר לבחור כרטיס או מסמך כדי לראות אותו כאן.'),
      findsOneWidget,
    );
  });

  testWidgets('a phone still opens an item as its own page', (tester) async {
    phone(tester);
    await tester.pumpWidget(app(const HomePage(), items: [visa]));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('detail-pane')), findsNothing);
    await tester.tap(find.byKey(const Key('item-visa')));
    await tester.pumpAndSettle();
    expect(find.byType(ItemPage), findsOneWidget);
    expect(find.byKey(const Key('item-visa')), findsNothing);
  });
}
