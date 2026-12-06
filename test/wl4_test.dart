import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zerotrust_wallet/model/card_fill.dart';
import 'package:zerotrust_wallet/model/wallet_item.dart';
import 'package:zerotrust_wallet/ui/home_page.dart';
import 'package:zerotrust_wallet/ui/pick_page.dart';

import 'support/app.dart';

void main() {
  group('card details for checkout fields', () {
    test('each detail as forms want it', () {
      expect(CardFill.detail(visa, 'number'), '4111111111111111');
      expect(CardFill.detail(visa, 'expiry'), '08/29');
      expect(CardFill.detail(visa, 'expiryMonth'), '08');
      expect(CardFill.detail(visa, 'expiryYear'), '29');
      expect(CardFill.detail(visa, 'name'), 'Dana Levi');
      expect(CardFill.detail(visa, 'cvv'), isNull);
      expect(CardFill.detail(visa, 'cvv', cvv: '123'), '123');
      expect(CardFill.detail(visa, 'pin'), isNull);
      // A spaced number and a long year are tidied.
      final spaced = visa.copyWith(
        fields: {
          ...visa.fields,
          'cardNumber': '4111 1111 1111 1111',
          'cardExpiry': '8/2029',
        },
      );
      expect(CardFill.detail(spaced, 'number'), '4111111111111111');
      expect(CardFill.detail(spaced, 'expiry'), '08/29');
    });

    test('everything for "Fill card"; the code only when on this phone', () {
      expect(CardFill.allOf(visa), {
        'NUMBER': '4111111111111111',
        'EXPIRY_MONTH': '08',
        'EXPIRY_YEAR': '2029',
        'NAME': 'Dana Levi',
      });
      expect(CardFill.allOf(visa, cvv: '123')['CVV'], '123');
    });

    test('what the Android side asks for', () {
      expect(PickRequest.fromChannel(null), isNull);
      expect(PickRequest.fromChannel(<String, String>{})!.forCard, isFalse);
      final card = PickRequest.fromChannel({'card': 'cvv'})!;
      expect(card.forCard, isTrue);
      expect(card.cardField, 'cvv');
      expect(PickRequest.fromChannel({'card': 'all'})!.fillAll, isTrue);
    });
  });

  group('the pick screen', () {
    setUp(() => WidgetController.hitTestWarningShouldBeFatal = true);

    testWidgets('the card chip: only payment cards, one detail, after asking', (
      tester,
    ) async {
      phone(tester);
      final w = app(
        const HomePage(),
        items: [visa, passport, club],
        cvv: {'visa': '123'},
      );
      bridge.pick = const PickRequest(cardField: 'cvv');
      await tester.pumpWidget(w);
      await tester.pumpAndSettle();
      expect(find.byType(PickPage), findsOneWidget);
      expect(find.text('Insert into ZT Keyboard'), findsOneWidget);
      expect(
        find.text(
          'Pick a card. Only this goes to the keyboard: Security code (CVV).',
        ),
        findsOneWidget,
      );
      expect(find.byKey(const Key('pick-visa')), findsOneWidget);
      expect(find.byKey(const Key('pick-passport')), findsNothing);
      final hint = tester.getRect(find.byKey(const Key('pick-hint')));
      final card = tester.getRect(find.byKey(const Key('pick-visa')));
      expect(card.top, greaterThanOrEqualTo(hint.bottom));

      reveal.answer = false;
      await tester.tap(find.byKey(const Key('pick-visa')));
      await tester.pumpAndSettle();
      expect(bridge.picked, isEmpty);

      reveal.answer = true;
      await tester.tap(find.byKey(const Key('pick-visa')));
      await tester.pumpAndSettle();
      expect(bridge.picked.single, ('123', null));
      expect(find.byType(PickPage), findsNothing);
    });

    testWidgets('a card without that detail says so and waits', (tester) async {
      phone(tester);
      final w = app(const HomePage(), items: [visa]);
      bridge.pick = const PickRequest(cardField: 'cvv');
      await tester.pumpWidget(w);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('pick-visa')));
      await tester.pumpAndSettle();
      expect(bridge.picked, isEmpty);
      expect(
        find.text("That card doesn't have this detail saved."),
        findsOneWidget,
      );
      expect(find.byType(PickPage), findsOneWidget);
    });

    testWidgets('"Fill card" in ZT Browser: every detail at once', (
      tester,
    ) async {
      phone(tester);
      final w = app(const HomePage(), items: [visa], cvv: {'visa': '123'});
      bridge.pick = const PickRequest(cardField: 'all');
      await tester.pumpWidget(w);
      await tester.pumpAndSettle();
      expect(find.text('Fill a card in ZT Browser'), findsOneWidget);
      await tester.tap(find.byKey(const Key('pick-visa')));
      await tester.pumpAndSettle();
      expect(reveal.asked, 1);
      final (text, card) = bridge.picked.single;
      expect(text, '4111111111111111');
      expect(card, {
        'NUMBER': '4111111111111111',
        'EXPIRY_MONTH': '08',
        'EXPIRY_YEAR': '2029',
        'NAME': 'Dana Levi',
        'CVV': '123',
      });
    });

    testWidgets('the insert key: any item, then one of its details', (
      tester,
    ) async {
      phone(tester);
      final w = app(const HomePage(), items: [visa, club]);
      bridge.pick = const PickRequest();
      await tester.pumpWidget(w);
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('pick-club')), findsOneWidget);
      await tester.tap(find.byKey(const Key('pick-club')));
      await tester.pumpAndSettle();
      // Not secret: no question.
      await tester.tap(find.byKey(const Key('pick-field-memberNumber')));
      await tester.pumpAndSettle();
      expect(reveal.asked, 0);
      expect(bridge.picked.single, ('778899', null));
      expect(find.byType(PickPage), findsNothing);
    });

    testWidgets('a secret detail asks first; closing answers nothing', (
      tester,
    ) async {
      phone(tester);
      final w = app(const HomePage(), items: [visa]);
      bridge.pick = const PickRequest();
      await tester.pumpWidget(w);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('pick-visa')));
      await tester.pumpAndSettle();
      // Masked here, never shown in full.
      expect(find.textContaining('4111111111111111'), findsNothing);
      reveal.answer = false;
      await tester.tap(find.byKey(const Key('pick-field-cardNumber')));
      await tester.pumpAndSettle();
      expect(reveal.asked, 1);
      expect(bridge.picked, isEmpty);
      await tester.pageBack();
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('pick-close')));
      await tester.pumpAndSettle();
      expect(bridge.picked.single, (null, null));
    });

    testWidgets('a normal start opens no pick screen', (tester) async {
      phone(tester);
      await tester.pumpWidget(app(const HomePage(), items: [visa]));
      await tester.pumpAndSettle();
      expect(find.byType(PickPage), findsNothing);
      expect(find.byKey(const Key('item-visa')), findsOneWidget);
      expect(WalletField.cardNumber.secret, isTrue);
    });
  });
}
