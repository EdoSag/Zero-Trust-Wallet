import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zerotrust_wallet/app/wallet_settings.dart';
import 'package:zerotrust_wallet/model/item_code.dart';
import 'package:zerotrust_wallet/model/wallet_item.dart';
import 'package:zerotrust_wallet/ui/home_page.dart';
import 'package:zerotrust_wallet/ui/item_page.dart';
import 'package:zerotrust_wallet/ui/settings_page.dart';
import 'package:zt_reminders/zt_reminders.dart';

import 'support/app.dart';
import 'support/passes.dart';

/// A passport that runs out far ahead, so every reminder is still to come.
const farPassport = WalletItem(
  id: 'far',
  type: ItemType.identity,
  fields: {'documentKind': 'passport', 'expiryDate': '2099-06-01'},
);

final clubWithCode = club.copyWith(
  code: () => const ItemCode(value: '778899', format: CodeFormat.code128),
);

WalletSettingsController settingsOf(WidgetTester tester) =>
    ProviderScope.containerOf(
      tester.element(find.byType(MaterialApp)),
    ).read(walletSettingsProvider.notifier);

/// What the phone holds, in the order it was set.
List<ZtScheduledReminder> get scheduled => reminders.scheduled.values.toList();

void main() {
  setUp(() => WidgetController.hitTestWarningShouldBeFatal = true);

  testWidgets('reminders: set for every item, without names by default', (
    tester,
  ) async {
    phone(tester);
    await tester.pumpWidget(app(const HomePage(), items: [farPassport, club]));
    await tester.pumpAndSettle();

    expect(scheduled, hasLength(3));
    final first = scheduled.first;
    expect(first.title, 'ZT Wallet');
    expect(first.body, 'Something in your wallet expires in 90 days.');
    final at = DateTime(2099, 3, 3, 9);
    // The payload is kept as before the move: `<item id>|<when, ms>`.
    expect(
      ztReminderPayload(first.payload),
      'far|${at.millisecondsSinceEpoch}',
    );
    expect(first.when!.isAtSameMomentAs(at), isTrue);
    // The Wallet's own channel, as before.
    expect(first.channel.id, 'expiry_reminders');
    expect(first.channel.visibility, NotificationVisibility.private);
    // Asked once, when there was something to remind of.
    expect(reminders.permissionAsks, 1);

    await settingsOf(tester).setNamesInReminders(true);
    await tester.pumpAndSettle();
    expect(scheduled.first.title, 'Passport');
    expect(scheduled.last.body, 'Expires in 7 days, on Jun 1, 2099.');

    await settingsOf(tester).setReminderDays([1]);
    await tester.pumpAndSettle();
    expect(scheduled.single.body, 'Expires tomorrow, Jun 1, 2099.');

    // The item can opt out.
    await repo.save(farPassport.copyWith(remind: false));
    await tester.pumpAndSettle();
    expect(scheduled, isEmpty);

    await repo.save(farPassport);
    await settingsOf(tester).setReminders(false);
    await tester.pumpAndSettle();
    expect(scheduled, isEmpty);
    expect(reminders.permissionAsks, 1);
  });

  testWidgets('a tapped reminder opens its item', (tester) async {
    phone(tester);
    await tester.pumpWidget(app(const HomePage(), items: [farPassport]));
    await tester.pumpAndSettle();
    // A reminder set before the move, with the old payload.
    reminders.tap(const ZtReminderTap(payload: 'far|4083721200000'));
    await tester.pumpAndSettle();
    expect(find.byType(ItemPage), findsOneWidget);
    expect(find.text('Passport'), findsWidgets);
  });

  testWidgets('a pass opened with the app: filled in, saved on Save', (
    tester,
  ) async {
    phone(tester);
    await tester.pumpWidget(app(const HomePage()));
    bridge.incoming = pkpass(boardingPass);
    await tester.pumpAndSettle();

    // The form, filled in, nothing saved yet.
    expect(find.text('Add Ticket or pass'), findsOneWidget);
    expect(repo.items, isEmpty);
    expect(find.text('TLV → LHR'), findsOneWidget);
    await tester.tap(find.byKey(const Key('save-item')));
    await tester.pumpAndSettle();
    final saved = repo.items.single;
    expect(saved.field(WalletField.seat), '12A');
    expect(saved.code!.format, CodeFormat.aztec);
    expect(saved.happensAt, DateTime.utc(2027, 3, 1, 10, 30).toLocal());
  });

  testWidgets('a pass picked from the add menu; a wrong file says so', (
    tester,
  ) async {
    phone(tester);
    await tester.pumpWidget(app(const HomePage()));
    await tester.pumpAndSettle();

    files.next = ('notes.txt', pkpass({'nothing': true}));
    await tester.tap(find.byKey(const Key('add-item')));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byKey(const Key('add-pkpass')));
    await tester.tap(find.byKey(const Key('add-pkpass')));
    await tester.pumpAndSettle();
    expect(
      find.text("That file isn't a pass that can be read."),
      findsOneWidget,
    );

    files.next = ('club.pkpass', pkpass(storeCard));
    await tester.tap(find.byKey(const Key('add-item')));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byKey(const Key('add-pkpass')));
    await tester.tap(find.byKey(const Key('add-pkpass')));
    await tester.pumpAndSettle();
    expect(find.text('Add Membership card'), findsOneWidget);
    expect(find.byKey(const Key('code-section')), findsOneWidget);
  });

  testWidgets('add to calendar: expiry all day, a pass at its time', (
    tester,
  ) async {
    phone(tester);
    const flight = WalletItem(
      id: 'flight',
      type: ItemType.pass,
      title: 'Flight to London',
      fields: {'when': '2027-03-01T10:30', 'place': 'TLV → LHR'},
    );
    await tester.pumpWidget(
      app(const ItemPage(itemId: 'far'), items: [farPassport]),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('item-menu')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('menu-calendar')));
    await tester.pumpAndSettle();
    expect(bridge.calendar.single, {
      'title': 'Passport expires',
      'start': DateTime(2099, 6, 1),
      'end': DateTime(2099, 6, 2),
      'allDay': true,
      'location': null,
    });

    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(
      app(const ItemPage(itemId: 'flight'), items: [flight]),
    );
    await tester.pumpAndSettle();
    // Shown in the reader's language, not as stored.
    expect(find.text('Mar 1, 2027, 10:30 AM'), findsOneWidget);
    bridge.calendarTakes = false;
    await tester.tap(find.byKey(const Key('item-menu')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('menu-calendar')));
    await tester.pumpAndSettle();
    expect(bridge.calendar.single['start'], DateTime(2027, 3, 1, 10, 30));
    expect(bridge.calendar.single['end'], DateTime(2027, 3, 1, 12, 30));
    expect(bridge.calendar.single['location'], 'TLV → LHR');
    expect(
      find.text('No calendar app on this phone took the event.'),
      findsOneWidget,
    );
  });

  testWidgets('the widget: shows a card only after saying how it is kept', (
    tester,
  ) async {
    phone(tester);
    await tester.pumpWidget(
      app(const HomePage(), items: [clubWithCode, farPassport]),
    );
    await tester.pumpAndSettle();
    expect(codeWidget.shown, isNull);
    await tester.tap(find.byKey(const Key('item-club')));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('item-menu')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('menu-widget')));
    await tester.pumpAndSettle();
    expect(find.text('Show this card on the home screen?'), findsOneWidget);
    await tester.tap(find.text('Show on the home screen').last);
    await tester.pumpAndSettle();
    expect(codeWidget.shown, (
      'Super-Pharm',
      const ItemCode(value: '778899', format: CodeFormat.code128),
    ));

    // The barcode changes: so does the widget.
    await repo.save(
      clubWithCode.copyWith(
        code: () => const ItemCode(value: '111', format: CodeFormat.code128),
      ),
    );
    await tester.pumpAndSettle();
    expect(codeWidget.shown!.$2.value, '111');

    // Taken off: the picture is removed.
    await tester.tap(find.byKey(const Key('item-menu')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Remove from the home screen'));
    await tester.pumpAndSettle();
    expect(codeWidget.shown, isNull);

    // The switch off removes it too.
    await settingsOf(tester).setWidgetItem('club');
    await tester.pumpAndSettle();
    expect(codeWidget.shown, isNotNull);
    await settingsOf(tester).setWidgetDetails(false);
    await tester.pumpAndSettle();
    expect(codeWidget.shown, isNull);
  });

  testWidgets('settings: reminder days and names', (tester) async {
    phone(tester);
    await tester.pumpWidget(
      app(Scaffold(body: ListView(children: const [WalletSettingsRows()]))),
    );
    await tester.pumpAndSettle();
    expect(find.text('90, 30 and 7 days before'), findsNWidgets(2));
    final reminders = tester.getRect(
      find.byKey(const Key('setting-reminders')),
    );
    final days = tester.getRect(find.byKey(const Key('setting-reminder-days')));
    expect(days.top, greaterThanOrEqualTo(reminders.bottom));
    expect(days.right, lessThanOrEqualTo(360));

    await tester.tap(find.byKey(const Key('setting-reminder-days')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('days-90')));
    await tester.tap(find.byKey(const Key('days-1')));
    await tester.tap(find.byKey(const Key('days-save')));
    await tester.pumpAndSettle();
    expect(find.text('30, 7 and 1 days before'), findsNWidgets(2));

    await tester.tap(find.byKey(const Key('setting-reminders')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('setting-reminder-days')), findsNothing);
    expect(find.text('Off'), findsOneWidget);
    // The widget switch is off until turned on.
    expect(
      tester
          .widget<SwitchListTile>(find.byKey(const Key('setting-widget')))
          .value,
      isFalse,
    );
  });
}
