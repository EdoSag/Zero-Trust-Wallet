import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:zero_trust_core/zero_trust_core.dart';

import '../model/wallet_item.dart';

/// Where scans are kept: the core's encrypted attachments. Each file gets
/// its own random key, which is kept only in the item (itself encrypted),
/// and the sealed file is synced to the account's other phones. Overridden
/// in tests.
abstract class ScanStore {
  Future<ItemScan> add(
    Uint8List bytes, {
    required String mimeType,
    ScanSide side = ScanSide.page,
    String? name,
  });

  Future<Uint8List> read(ItemScan scan);

  Future<void> deleteAll(Iterable<ItemScan> scans);
}

class AttachmentScanStore implements ScanStore {
  AttachmentScanStore(this._ref);
  final Ref _ref;

  Future<ZtAttachments> get _attachments =>
      _ref.read(ztAttachmentsProvider.future);

  @override
  Future<ItemScan> add(
    Uint8List bytes, {
    required String mimeType,
    ScanSide side = ScanSide.page,
    String? name,
  }) async {
    final ref = await (await _attachments).put(
      bytes,
      mimeType: mimeType,
      name: name,
    );
    return ItemScan(ref: ref, side: side);
  }

  @override
  Future<Uint8List> read(ItemScan scan) async =>
      (await _attachments).read(scan.ref);

  @override
  Future<void> deleteAll(Iterable<ItemScan> scans) async {
    final list = scans.toList();
    if (list.isEmpty) return;
    await (await _attachments).deleteAll([for (final s in list) s.ref]);
  }
}

final scanStoreProvider = Provider<ScanStore>(
  (ref) => AttachmentScanStore(ref),
);

/// The bytes of a scan, kept while a screen shows it.
final scanBytesProvider = FutureProvider.autoDispose
    .family<Uint8List, ItemScan>(
      (ref, scan) => ref.read(scanStoreProvider).read(scan),
    );
