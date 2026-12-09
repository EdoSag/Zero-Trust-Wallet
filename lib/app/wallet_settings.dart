import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:zero_trust_core/zero_trust_core.dart';

/// The Wallet's own settings, kept on this phone only.
class WalletSettings {
  const WalletSettings({
    this.clipboardSeconds = 60,
    this.reminders = true,
    this.reminderDays = defaultReminderDays,
    this.namesInReminders = false,
    this.widgetDetails = false,
    this.widgetItemId,
  });

  /// Seconds until a copied detail is cleared from the clipboard; 0 never.
  final int clipboardSeconds;

  /// Whether to remind before cards and documents run out.
  final bool reminders;

  /// How many days before the expiry date to remind, largest first.
  final List<int> reminderDays;

  /// Whether a reminder names the item ("Passport expires in 30 days").
  /// Off: "Something in your wallet expires in 30 days", so the lock
  /// screen does not tell what the person carries.
  final bool namesInReminders;

  /// Whether the home screen widget may show the chosen card's barcode.
  /// Off by default; on, the picture is stored unencrypted for the
  /// launcher.
  final bool widgetDetails;

  /// The membership card the widget shows, or null.
  final String? widgetItemId;

  Duration? get clipboardClearAfter =>
      clipboardSeconds > 0 ? Duration(seconds: clipboardSeconds) : null;

  static const clipboardChoices = [30, 60, 120, 0];
  static const defaultReminderDays = [90, 30, 7];
  static const reminderDayChoices = [90, 60, 30, 14, 7, 1];

  WalletSettings copyWith({
    int? clipboardSeconds,
    bool? reminders,
    List<int>? reminderDays,
    bool? namesInReminders,
    bool? widgetDetails,
    String? Function()? widgetItemId,
  }) => WalletSettings(
    clipboardSeconds: clipboardSeconds ?? this.clipboardSeconds,
    reminders: reminders ?? this.reminders,
    reminderDays: reminderDays ?? this.reminderDays,
    namesInReminders: namesInReminders ?? this.namesInReminders,
    widgetDetails: widgetDetails ?? this.widgetDetails,
    widgetItemId: widgetItemId != null ? widgetItemId() : this.widgetItemId,
  );

  /// `90,30,7` as kept in preferences; unknown or empty gives the default.
  static List<int> parseDays(String? text) {
    if (text == null) return defaultReminderDays;
    if (text.isEmpty) return const [];
    final days = [
      for (final p in text.split(','))
        if (int.tryParse(p.trim()) case final d? when d > 0 && d <= 365) d,
    ]..sort((a, b) => b.compareTo(a));
    return days.toSet().toList();
  }
}

class WalletSettingsController extends Notifier<WalletSettings> {
  static const _clipboardKey = 'wallet_clipboard_seconds';
  static const _remindersKey = 'wallet_reminders';
  static const _daysKey = 'wallet_reminder_days';
  static const _namesKey = 'wallet_reminder_names';
  static const _widgetKey = 'wallet_widget_details';
  static const _widgetItemKey = 'wallet_widget_item';

  bool _changed = false;

  @override
  WalletSettings build() {
    _load();
    return const WalletSettings();
  }

  Future<void> _load() async {
    final store = ref.read(ztPreferencesStoreProvider);
    final Map<String, String?> values;
    try {
      values = {
        for (final k in [
          _clipboardKey,
          _remindersKey,
          _daysKey,
          _namesKey,
          _widgetKey,
          _widgetItemKey,
        ])
          k: await store.read(k),
      };
    } on Object {
      return; // Unreadable: keep the defaults.
    }
    if (_changed) return;
    final item = values[_widgetItemKey];
    state = WalletSettings(
      clipboardSeconds: int.tryParse(values[_clipboardKey] ?? '') ?? 60,
      reminders: values[_remindersKey] != 'false',
      reminderDays: WalletSettings.parseDays(values[_daysKey]),
      namesInReminders: values[_namesKey] == 'true',
      widgetDetails: values[_widgetKey] == 'true',
      widgetItemId: item == null || item.isEmpty ? null : item,
    );
  }

  Future<void> _set(WalletSettings next, String key, String value) async {
    _changed = true;
    state = next;
    await ref.read(ztPreferencesStoreProvider).write(key, value);
  }

  Future<void> setClipboardSeconds(int seconds) => _set(
    state.copyWith(clipboardSeconds: seconds),
    _clipboardKey,
    '$seconds',
  );

  Future<void> setReminders(bool on) =>
      _set(state.copyWith(reminders: on), _remindersKey, '$on');

  Future<void> setReminderDays(List<int> days) {
    final sorted = days.toSet().toList()..sort((a, b) => b.compareTo(a));
    return _set(
      state.copyWith(reminderDays: sorted),
      _daysKey,
      sorted.join(','),
    );
  }

  Future<void> setNamesInReminders(bool on) =>
      _set(state.copyWith(namesInReminders: on), _namesKey, '$on');

  Future<void> setWidgetDetails(bool on) =>
      _set(state.copyWith(widgetDetails: on), _widgetKey, '$on');

  Future<void> setWidgetItem(String? id) =>
      _set(state.copyWith(widgetItemId: () => id), _widgetItemKey, id ?? '');
}

final walletSettingsProvider =
    NotifierProvider<WalletSettingsController, WalletSettings>(
      WalletSettingsController.new,
    );
