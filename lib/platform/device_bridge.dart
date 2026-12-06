import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// The phone-side jobs done in Kotlin (`MainActivity`): the private
/// clipboard, full brightness for a barcode, and drawing a PDF's pages.
abstract class DeviceBridge {
  /// Copies [text] marked as private (Android hides it from the clipboard
  /// preview) and clears it after [clearAfter]; null leaves it.
  Future<void> copyPrivately(String text, {Duration? clearAfter});

  /// Turns this screen's brightness all the way up (for a till's scanner),
  /// or back to what the phone had.
  Future<void> setFullBrightness(bool full);

  /// The pages of [pdf] as JPEG pictures, at most [maxPages]. Drawn on the
  /// phone by Android's own PDF renderer; empty when it cannot be opened
  /// (a password-protected file, say).
  Future<List<Uint8List>> renderPdf(Uint8List pdf, {int maxPages = 20});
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

  @override
  Future<void> setFullBrightness(bool full) async {
    try {
      await _channel.invokeMethod<void>('setBrightness', {'full': full});
    } on MissingPluginException {
      // Not on Android: the screen stays as it is.
    }
  }

  @override
  Future<List<Uint8List>> renderPdf(Uint8List pdf, {int maxPages = 20}) async {
    try {
      final pages = await _channel.invokeListMethod<Uint8List>('renderPdf', {
        'bytes': pdf,
        'maxPages': maxPages,
      });
      return pages ?? const [];
    } on PlatformException {
      return const [];
    } on MissingPluginException {
      return const [];
    }
  }
}

final deviceBridgeProvider = Provider<DeviceBridge>(
  (ref) => const MethodChannelDeviceBridge(),
);
