import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// The phone-side jobs done in Kotlin (`MainActivity`): the private
/// clipboard.
abstract class DeviceBridge {
  /// Copies [text] marked as private (Android hides it from the clipboard
  /// preview) and clears it after [clearAfter]; null leaves it.
  Future<void> copyPrivately(String text, {Duration? clearAfter});
}

class MethodChannelDeviceBridge implements DeviceBridge {
  const MethodChannelDeviceBridge();

  static const _channel = MethodChannel('zt_wallet/device');

  @override
  Future<void> copyPrivately(String text, {Duration? clearAfter}) async {
    try {
      await _channel.invokeMethod<void>('copyPrivately', {
        'text': text,
        'clearAfterMs': clearAfter?.inMilliseconds,
      });
    } on MissingPluginException {
      await Clipboard.setData(ClipboardData(text: text));
    }
  }
}

final deviceBridgeProvider = Provider<DeviceBridge>(
  (ref) => const MethodChannelDeviceBridge(),
);
