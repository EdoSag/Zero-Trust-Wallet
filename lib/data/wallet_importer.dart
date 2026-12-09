import 'dart:isolate';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../model/wallet_import.dart';
import '../model/wallet_item.dart';
import 'card_codes.dart';
import 'scan_store.dart';
import 'wallet_store.dart';

/// How saving an import went.
class ImportSaved {
  const ImportSaved({required this.added, required this.skipped});

  final int added;

  /// Cards the Wallet already had (same card number, or same shop and
  /// member number), left as they are.
  final int skipped;
}

/// Saves what [WalletImport] found: each card encrypted and synced like
/// one typed in, its security code on this phone only, Catima's pictures as
/// scans and its groups as folders (an existing folder with the same name
/// is used).
class WalletImporter {
  WalletImporter(this._ref);
  final Ref _ref;

  Future<ImportSaved> save(
    ImportResult result, {
    void Function(int done, int total)? progress,
  }) async {
    final repo = _ref.read(walletRepositoryProvider);
    final codes = _ref.read(cardCodesProvider);
    final scans = _ref.read(scanStoreProvider);
    final have = {
      for (final i in await repo.allItems())
        if (!i.trashed) ImportedItem.sameKey(i),
    };
    final folders = {
      for (final f in await repo.allFolders())
        f.name.trim().toLowerCase(): f.id,
    };
    var added = 0, skipped = 0, done = 0;
    for (final imported in result.items) {
      done++;
      if (!have.add(imported.sameAs)) {
        skipped++;
        continue;
      }
      var item = imported.item;
      final folder = imported.folder?.trim() ?? '';
      if (folder.isNotEmpty) {
        final id = folders[folder.toLowerCase()] ??= (await repo.addFolder(
          folder,
        )).id;
        item = item.copyWith(folderId: () => id);
      }
      if (imported.images.isNotEmpty) {
        item = item.copyWith(
          scans: [
            for (final image in imported.images)
              await scans.add(
                image.bytes,
                mimeType: 'image/png',
                side: image.side,
              ),
          ],
        );
      }
      await repo.save(item);
      final cvv = imported.cvv;
      if (cvv != null && item.type == ItemType.payment) {
        await codes.write(item.id, cvv);
      }
      added++;
      progress?.call(done, result.items.length);
      // A big export never holds the screen still.
      if (done % 10 == 0) await Future<void>.delayed(Duration.zero);
    }
    return ImportSaved(added: added, skipped: skipped);
  }
}

final walletImporterProvider = Provider<WalletImporter>(
  (ref) => WalletImporter(ref),
);

/// Reads an export ([WalletImport.read]) away from the screen's thread, so
/// a big Catima export with pictures never freezes the app. Tests read it
/// right away.
typedef ImportReader =
    Future<ImportResult> Function(
      String name,
      Uint8List bytes, {
      String? password,
      required String balanceLabel,
      required String validFromLabel,
    });

final importReaderProvider = Provider<ImportReader>(
  (ref) =>
      (
        name,
        bytes, {
        password,
        required balanceLabel,
        required validFromLabel,
      }) => Isolate.run(
        () => WalletImport.read(
          name,
          bytes,
          newId: WalletRepository.newId,
          password: password,
          balanceLabel: balanceLabel,
          validFromLabel: validFromLabel,
        ),
      ),
);
