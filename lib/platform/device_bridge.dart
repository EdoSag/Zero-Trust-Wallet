import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../model/card_fill.dart';

/// The phone-side jobs done in Kotlin (`MainActivity`): the private
/// clipboard, full brightness for a barcode, drawing a PDF's pages, calendar
/// events, passes opened with the app, and the home screen widget.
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

  /// Opens the phone's calendar app with a new event filled in, for the
  /// person to save there. False when no calendar app takes it.
  Future<bool> addToCalendar({
    required String title,
    required DateTime start,
    required DateTime end,
    bool allDay = false,
    String? location,
  });

  /// A file opened or shared with the Wallet (a `.pkpass`), once; null
  /// when there is none.
  Future<Uint8List?> takeIncomingFile();

  /// Tells the home screen widget to draw itself again (its picture was
  /// written or removed).
  Future<void> refreshWidget();

  /// What ZT Keyboard or ZT Browser opened the app to pick (WL4), or null
  /// for a normal start. The caller's signature was checked already.
  Future<PickRequest?> pickRequest();

  /// Answers the pick with [text] (null: nothing picked) and, for "Fill
  /// card", the [card] details; the app's screen then closes.
  Future<void> finishPick(String? text, {Map<String, String>? card});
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

  @override
  Future<bool> addToCalendar({
    required String title,
    required DateTime start,
    required DateTime end,
    bool allDay = false,
    String? location,
  }) async {
    try {
      return await _channel.invokeMethod<bool>('addToCalendar', {
            'title': title,
            // All-day events are midnight UTC on Android's calendar.
            'beginMs': allDay
                ? DateTime.utc(
                    start.year,
                    start.month,
                    start.day,
                  ).millisecondsSinceEpoch
                : start.millisecondsSinceEpoch,
            'endMs': allDay
                ? DateTime.utc(
                    end.year,
                    end.month,
                    end.day,
                  ).millisecondsSinceEpoch
                : end.millisecondsSinceEpoch,
            'allDay': allDay,
            'location': location,
          }) ??
          false;
    } on PlatformException {
      return false;
    } on MissingPluginException {
      return false;
    }
  }

  @override
  Future<Uint8List?> takeIncomingFile() async {
    try {
      return await _channel.invokeMethod<Uint8List>('takeIncomingFile');
    } on PlatformException {
      return null;
    } on MissingPluginException {
      return null;
    }
  }

  @override
  Future<void> refreshWidget() async {
    try {
      await _channel.invokeMethod<void>('refreshWidget');
    } on MissingPluginException {
      // No widgets here.
    }
  }

  @override
  Future<PickRequest?> pickRequest() async {
    try {
      return PickRequest.fromChannel(
        await _channel.invokeMethod<Object?>('pickRequest'),
      );
    } on PlatformException {
      return null;
    } on MissingPluginException {
      return null;
    }
  }

  @override
  Future<void> finishPick(String? text, {Map<String, String>? card}) async {
    try {
      await _channel.invokeMethod<void>('finishPick', {
        'text': text,
        'card': card,
      });
    } on MissingPluginException {
      // Not on Android.
    }
  }
}

final deviceBridgeProvider = Provider<DeviceBridge>(
  (ref) => const MethodChannelDeviceBridge(),
);
