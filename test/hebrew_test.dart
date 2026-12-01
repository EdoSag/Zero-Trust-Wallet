import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zero_trust_core/zero_trust_core.dart';
import 'package:zerotrust_wallet/model/wallet_item.dart';
import 'package:zerotrust_wallet/ui/edit_item_page.dart';
import 'package:zerotrust_wallet/ui/home_page.dart';
import 'package:zerotrust_wallet/ui/item_page.dart';

import 'support/app.dart';

void main() {
  test('every English text has a Hebrew one', () {
    Map<String, Object?> read(String name) =>
        jsonDecode(File('lib/l10n/$name').readAsStringSync())
            as Map<String, Object?>;
    final en = read('app_en.arb').keys.where((k) => !k.startsWith('@'));
    final he = read('app_he.arb').keys.where((k) => !k.startsWith('@'));
    expect(he.toSet(), en.toSet());
  });

  testWidgets('Hebrew: right to left, add button on the left', (tester) async {
    phone(tester);
    await tester.pumpWidget(
      app(
        const HomePage(),
        items: const [visa, passport, club],
        locale: ZtLanguages.hebrew,
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('כרטיסי אשראי'), findsOneWidget);
    final add = tester.getRect(find.byKey(const Key('add-item')));
    expect(add.center.dx, lessThan(180));
    expect(add.left, greaterThanOrEqualTo(0));
    // The type badge starts the row on the right.
    final row = tester.getRect(find.byKey(const Key('item-visa')));
    final name = tester.getRect(find.text('Everyday Visa'));
    expect(name.right, lessThan(row.right));
    expect(name.center.dx, greaterThan(row.center.dx - 40));
    // The masked number still reads left to right.
    expect(
      tester.widget<Text>(find.byKey(const Key('subtitle-visa'))).data,
      'Visa •••• 1111',
    );
    expect(find.text('פג בעוד 19 ימים'), findsOneWidget);

    // The add sheet fits a small phone.
    await tester.tap(find.byKey(const Key('add-item')));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byKey(const Key('add-custom')));
    expect(tester.takeException(), isNull);
  });

  for (final type in ItemType.values) {
    testWidgets('Hebrew: the ${type.name} form fits a small phone', (
      tester,
    ) async {
      phone(tester);
      await tester.pumpWidget(
        app(EditItemPage(type: type), locale: ZtLanguages.hebrew),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      final save = tester.getRect(find.byKey(const Key('save-item')));
      // Save sits at the left end of the bar in Hebrew.
      expect(save.left, greaterThanOrEqualTo(0));
      expect(save.center.dx, lessThan(180));
      final title = tester.getRect(find.byKey(const Key('field-title')));
      expect(title.left, greaterThanOrEqualTo(16));
      expect(title.right, lessThanOrEqualTo(344));
    });
  }

  testWidgets(
    'Hebrew: the card page, buttons on the left, face left to right',
    (tester) async {
      phone(tester);
      await tester.pumpWidget(
        app(
          const ItemPage(itemId: 'visa'),
          items: [visa],
          cvv: {'visa': '123'},
          locale: ZtLanguages.hebrew,
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      final row = tester.getRect(find.byKey(const Key('row-cardNumber')));
      final copy = tester.getRect(find.byKey(const Key('copy-cardNumber')));
      expect(copy.center.dx, lessThan(row.center.dx));
      // On the card itself the number is at the left, as printed.
      final face = tester.getRect(find.byKey(const Key('card-face')));
      final number = tester.getRect(find.byKey(const Key('card-face-number')));
      expect(number.left - face.left, lessThan(40));
      expect(find.text('קוד אבטחה (CVV)'), findsOneWidget);
    },
  );
}
