import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:zero_trust_core/zero_trust_core.dart';
import 'package:zt_keyboard_pick/zt_keyboard_pick.dart';
import 'package:zt_reminders/zt_reminders.dart';

import '../data/wallet_family.dart';
import '../data/wallet_store.dart';
import '../l10n/l10n.dart';
import '../model/reminder_plan.dart';
import '../model/wallet_item.dart';
import '../platform/code_widget.dart';
import '../platform/device_bridge.dart';
import '../platform/reminders.dart';
import '../ui/common.dart';
import '../ui/item_page.dart';
import '../ui/pass_import.dart';
import '../ui/pick_page.dart';
import 'wallet_settings.dart';

/// Work the unlocked wallet does around its screens: keeps the expiry
/// reminders and the home screen widget in step with the items, opens the
/// item of a tapped reminder, takes in a pass opened with the app, opens
/// the pick screen when ZT Keyboard or ZT Browser asks for a card, and
/// keeps the family circles' copies of shared items up to date (WL3).
class WalletChores extends ConsumerStatefulWidget {
  const WalletChores({super.key, required this.child});

  final Widget child;

  /// Set once the person has been asked to allow notifications.
  static const askedKey = 'wallet_notifications_asked';

  @override
  ConsumerState<WalletChores> createState() => _WalletChoresState();
}

class _WalletChoresState extends ConsumerState<WalletChores> {
  late final ZtReminders _reminders = ref.read(remindersProvider);
  late final CodeWidgetStore _widget = ref.read(codeWidgetStoreProvider);
  StreamSubscription<void>? _taps;
  AppLifecycleListener? _life;
  bool _syncQueued = false;
  String? _widgetShown;
  Timer? _familyTimer;

  /// Edits come in bursts (typing, a folder of many items): one write to
  /// the circles after they settle.
  static const familyDelay = Duration(seconds: 2);

  @override
  void initState() {
    super.initState();
    _taps = _reminders.tapped.listen((_) => _openTapped());
    _life = AppLifecycleListener(onResume: _onResume);
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      try {
        await _reminders.initialize();
      } on Object {
        // No notifications on this phone.
      }
      // Opened by ZT Keyboard or ZT Browser to pick a card detail (WL4).
      await _openPick();
      _onResume();
      _queueSync();
      _queueFamily();
    });
  }

  @override
  void dispose() {
    _familyTimer?.cancel();
    _taps?.cancel();
    _life?.dispose();
    super.dispose();
  }

  /// WL4: the pick page over the unlocked wallet, when ZT Keyboard or ZT
  /// Browser opened it to pick a card detail (the Android side already
  /// checked the caller is signed with our key); answered once, with what
  /// the person taps or nothing.
  Future<void> _openPick() async {
    if (await ZtKeyboardPick.instance.request() == null || !mounted) return;
    unawaited(takeWalletKeyboardPick(context));
  }

  void _onResume() {
    _openTapped();
    unawaited(_takeIncoming());
  }

  void _openTapped() {
    if (!mounted) return;
    final taps = _reminders.takeTaps();
    final ids = [for (final t in taps) ?itemOfTap(t)];
    if (ids.isEmpty) return;
    final items = ref.read(allItemsProvider).value;
    if (items == null) {
      // Not loaded yet: taken again when the items come.
      _reminders.putBack(taps);
      return;
    }
    final id = ids.last;
    if (!items.any((i) => i.id == id)) return;
    Navigator.of(
      context,
    ).push(MaterialPageRoute<void>(builder: (_) => ItemPage(itemId: id)));
  }

  Future<void> _takeIncoming() async {
    final bytes = await ref.read(deviceBridgeProvider).takeIncomingFile();
    if (bytes == null || !mounted) return;
    await importPass(context, ref, bytes: bytes);
  }

  void _queueSync() {
    if (_syncQueued) return;
    _syncQueued = true;
    scheduleMicrotask(() async {
      _syncQueued = false;
      if (!mounted) return;
      try {
        await _syncReminders();
        await _syncWidget();
      } on Object {
        // Next change tries again.
      }
    });
  }

  void _queueFamily() {
    _familyTimer?.cancel();
    _familyTimer = Timer(familyDelay, () async {
      if (!mounted) return;
      final items = ref.read(allItemsProvider).value;
      final folders = ref.read(foldersProvider).value;
      if (items == null || folders == null) return;
      final titles = {for (final i in items) i.id: itemName(context, i)};
      try {
        await ref
            .read(familySyncProvider)
            .call(items, folders, (i) => titles[i.id] ?? '');
      } on Object {
        // Offline or locked: the next change or circle sync tries again.
      }
    });
  }

  Future<void> _syncReminders() async {
    final items = ref.read(allItemsProvider).value;
    if (items == null || !mounted) return;
    final settings = ref.read(walletSettingsProvider);
    final l = context.l10n;
    if (!settings.reminders || settings.reminderDays.isEmpty) {
      await _reminders.cancelAll();
      return;
    }
    final now = DateTime.now();
    final byId = {for (final i in items) i.id: i};
    final plan = ReminderPlan.plan(
      items,
      days: settings.reminderDays,
      now: now,
    );
    final channel = expiryChannel(l.remindersChannel);
    final notes = [
      for (final r in plan)
        expiryReminder(
          id: r.id,
          at: r.at,
          title: settings.namesInReminders
              ? itemName(context, byId[r.itemId]!)
              : l.appTitle,
          body: settings.namesInReminders
              ? l.reminderNamed(r.daysBefore, showDate(context, r.expires))
              : l.reminderHidden(r.daysBefore),
          itemId: r.itemId,
          channel: channel,
        ),
    ];
    if (notes.isNotEmpty) await _askOnce();
    await _reminders.createChannels([channel]);
    await _reminders.sync(notes);
  }

  /// Asks to allow notifications the first time there is a reminder to
  /// set, not at the first launch.
  Future<void> _askOnce() async {
    final prefs = ref.read(ztPreferencesStoreProvider);
    if (await prefs.read(WalletChores.askedKey) == 'true') return;
    await prefs.write(WalletChores.askedKey, 'true');
    await _reminders.requestPermission();
  }

  Future<void> _syncWidget() async {
    final items = ref.read(allItemsProvider).value;
    if (items == null || !mounted) return;
    final settings = ref.read(walletSettingsProvider);
    final item = settings.widgetDetails && settings.widgetItemId != null
        ? items
              .where(
                (i) =>
                    i.id == settings.widgetItemId &&
                    !i.trashed &&
                    i.code != null &&
                    i.type == ItemType.loyalty,
              )
              .firstOrNull
        : null;
    final title = item == null ? null : itemName(context, item);
    final shown = item == null
        ? ''
        : '$title\n${item.code!.format.name}\n${item.code!.value}';
    if (shown == _widgetShown) return;
    _widgetShown = shown;
    if (item == null) {
      await _widget.clear();
    } else {
      await _widget.show(title: title!, code: item.code!);
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(allItemsProvider, (_, _) {
      _queueSync();
      _queueFamily();
      _openTapped();
    });
    ref.listen(foldersProvider, (_, _) => _queueFamily());
    // A circle joined, renamed or unlocked: bring it up to date.
    ref.listen(familyCirclesProvider, (_, _) => _queueFamily());
    ref.listen(walletSettingsProvider, (_, _) => _queueSync());
    return widget.child;
  }
}
