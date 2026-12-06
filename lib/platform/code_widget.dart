import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';

import '../data/code_picture.dart';
import '../model/item_code.dart';
import 'device_bridge.dart';

/// What the membership card widget shows. The picture and the card's name
/// are written to the app's own files (unencrypted, since the launcher
/// draws them while the wallet is locked), only while "Show details on the
/// home screen" is on, and removed when it is turned off, the card goes,
/// or the account signs out. Overridden in tests.
abstract class CodeWidgetStore {
  Future<void> show({required String title, required ItemCode code});
  Future<void> clear();
}

class FileCodeWidgetStore implements CodeWidgetStore {
  FileCodeWidgetStore(this._ref);
  final Ref _ref;

  /// What was written last, so an unchanged card is not drawn again.
  String? _last;

  Future<Directory> _dir() async =>
      Directory('${(await getApplicationSupportDirectory()).path}/home_widget');

  @override
  Future<void> show({required String title, required ItemCode code}) async {
    final key = '$title\n${code.format.name}\n${code.value}';
    if (key == _last) return;
    final dir = await _dir();
    await dir.create(recursive: true);
    final png = await compute(codePicture, code);
    await File('${dir.path}/code.png').writeAsBytes(png, flush: true);
    await File('${dir.path}/title.txt').writeAsString(title, flush: true);
    _last = key;
    await _ref.read(deviceBridgeProvider).refreshWidget();
  }

  @override
  Future<void> clear() async {
    _last = null;
    final dir = await _dir();
    if (await dir.exists()) await dir.delete(recursive: true);
    await _ref.read(deviceBridgeProvider).refreshWidget();
  }
}

final codeWidgetStoreProvider = Provider<CodeWidgetStore>(
  (ref) => FileCodeWidgetStore(ref),
);
