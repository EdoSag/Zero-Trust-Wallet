import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zero_trust_core/zero_trust_core.dart' show ZtIntents;
import 'package:zerotrust_wallet/model/card_fill.dart';
import 'package:zerotrust_wallet/model/wallet_item.dart';
import 'package:zerotrust_wallet/ui/home_page.dart';
import 'package:zerotrust_wallet/ui/pick_page.dart';
import 'package:zt_keyboard_pick/zt_keyboard_pick.dart';

import 'support/app.dart';

/// A card request as ZT Keyboard's card chip or ZT Browser's "Fill card"
/// sends it (category CARD, extra CARD_FIELD).
ZtPickRequest cardRequest(String field) => ZtPickRequest(
  categories: const {ZtIntents.categoryCard},
  requestedCardField: field,
);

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
      // As zt_keyboard_pick's Android side reads the request.
      expect(ZtPickRequest.fromChannel(null), isNull);
      final insert = ZtPickRequest.fromChannel({
        'wantsItem': false,
        'categories': <String>[],
      })!;
      expect(insert.forCard, isFalse);
      expect(insert.cardField, isNull);
      final card = ZtPickRequest.fromChannel({
        'categories': [ZtIntents.categoryCard],
        'cardField': 'cvv',
      })!;
      expect(card.forCard, isTrue);
      expect(card.cardField, 'cvv');
      expect(cardRequest('all').fillAll, isTrue);
      // An unknown or missing detail is the card number, as before.
      expect(cardRequest('pin').cardField, 'number');
      expect(
        ZtPickRequest.fromChannel({
          'categories': [ZtIntents.categoryCard],
        })!.cardField,
        'number',
      );
      // A field without the card category asks for no card.
      expect(
        ZtPickRequest.fromChannel({'cardField': 'cvv'})!.cardField,
        isNull,
      );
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
      picks.pending = cardRequest('cvv');
      await tester.pumpWidget(w);
      await tester.pumpAndSettle();
      expect(find.byType(WalletPickPage), findsOneWidget);
      expect(find.text('Insert into ZT Keyboard'), findsOneWidget);
      expect(
        find.text(
          'Pick a card. Only this goes to the keyboard: Security code (CVV).',
        ),
        findsOneWidget,
      );
      expect(find.byKey(const Key('pick-visa')), findsOneWidget);
      expect(find.byKey(const Key('pick-passport')), findsNothing);
      final hint = tester.getRect(
        find.text(
          'Pick a card. Only this goes to the keyboard: Security code (CVV).',
        ),
      );
      final card = tester.getRect(find.byKey(const Key('pick-visa')));
      expect(card.top, greaterThanOrEqualTo(hint.bottom));

      reveal.answer = false;
      await tester.tap(find.byKey(const Key('pick-visa')));
      await tester.pumpAndSettle();
      expect(picks.answers, isEmpty);

      reveal.answer = true;
      await tester.tap(find.byKey(const Key('pick-visa')));
      await tester.pumpAndSettle();
      expect(picks.answers.single, const ZtPickAnswer('123'));
      expect(find.byType(WalletPickPage), findsNothing);
    });

    testWidgets('a card without that detail says so and waits', (tester) async {
      phone(tester);
      final w = app(const HomePage(), items: [visa]);
      picks.pending = cardRequest('cvv');
      await tester.pumpWidget(w);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('pick-visa')));
      await tester.pumpAndSettle();
      expect(picks.answers, isEmpty);
      expect(
        find.text("That card doesn't have this detail saved."),
        findsOneWidget,
      );
      expect(find.byType(WalletPickPage), findsOneWidget);
      // Going back answers nothing, and ends this pick.
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(picks.answers.single, isNull);
    });

    testWidgets('"Fill card" in ZT Browser: every detail at once', (
      tester,
    ) async {
      phone(tester);
      final w = app(const HomePage(), items: [visa], cvv: {'visa': '123'});
      picks.pending = cardRequest('all');
      await tester.pumpWidget(w);
      await tester.pumpAndSettle();
      expect(find.text('Fill a card in ZT Browser'), findsOneWidget);
      await tester.tap(find.byKey(const Key('pick-visa')));
      await tester.pumpAndSettle();
      expect(reveal.asked, 1);
      final answer = picks.answers.single!;
      expect(answer.text, '4111111111111111');
      // What goes to the Android side, which hands it to the browser as
      // bz.zerotrust.extra.TEXT and CARD_<key>.
      expect(answer.toChannel(), {
        'text': '4111111111111111',
        'card': {
          'NUMBER': '4111111111111111',
          'EXPIRY_MONTH': '08',
          'EXPIRY_YEAR': '2029',
          'NAME': 'Dana Levi',
          'CVV': '123',
        },
      });
      expect(answer.card, {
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
      picks.pending = const ZtPickRequest();
      await tester.pumpWidget(w);
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('pick-club')), findsOneWidget);
      await tester.tap(find.byKey(const Key('pick-club')));
      await tester.pumpAndSettle();
      // Not secret: no question.
      await tester.tap(find.byKey(const Key('pick-field-memberNumber')));
      await tester.pumpAndSettle();
      expect(reveal.asked, 0);
      expect(picks.answers.single, const ZtPickAnswer('778899'));
      expect(find.byType(WalletPickPage), findsNothing);
    });

    testWidgets('a secret detail asks first; closing answers nothing', (
      tester,
    ) async {
      phone(tester);
      final w = app(const HomePage(), items: [visa]);
      picks.pending = const ZtPickRequest();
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
      expect(picks.answers, isEmpty);
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(picks.answers, isEmpty);
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(picks.answers.single, isNull);
      expect(find.byType(WalletPickPage), findsNothing);
    });

    testWidgets('a normal start opens no pick screen', (tester) async {
      phone(tester);
      await tester.pumpWidget(app(const HomePage(), items: [visa]));
      await tester.pumpAndSettle();
      expect(find.byType(WalletPickPage), findsNothing);
      expect(find.byKey(const Key('item-visa')), findsOneWidget);
      expect(WalletField.cardNumber.secret, isTrue);
    });
  });
}
