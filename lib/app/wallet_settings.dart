import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:zero_trust_core/zero_trust_core.dart';

/// The Wallet's own settings, kept on this phone only.
class WalletSettings {
  const WalletSettings({this.clipboardSeconds = 60});

  /// Seconds until a copied detail is cleared from the clipboard; 0 never.
  final int clipboardSeconds;

  Duration? get clipboardClearAfter =>
      clipboardSeconds > 0 ? Duration(seconds: clipboardSeconds) : null;

  static const clipboardChoices = [30, 60, 120, 0];
}

class WalletSettingsController extends Notifier<WalletSettings> {
  static const _clipboardKey = 'wallet_clipboard_seconds';

  bool _changed = false;

  @override
  WalletSettings build() {
    _load();
    return const WalletSettings();
  }

  Future<void> _load() async {
    final String? clipboard;
    try {
      clipboard = await ref
          .read(ztPreferencesStoreProvider)
          .read(_clipboardKey);
    } on Object {
      return; // Unreadable: keep the defaults.
    }
    if (_changed) return;
    state = WalletSettings(
      clipboardSeconds: int.tryParse(clipboard ?? '') ?? 60,
    );
  }

  Future<void> setClipboardSeconds(int seconds) async {
    _changed = true;
    state = WalletSettings(clipboardSeconds: seconds);
    await ref.read(ztPreferencesStoreProvider).write(_clipboardKey, '$seconds');
  }
}

final walletSettingsProvider =
    NotifierProvider<WalletSettingsController, WalletSettings>(
      WalletSettingsController.new,
    );
