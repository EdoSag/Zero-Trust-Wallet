import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';
import 'package:zero_trust_core/zero_trust_core.dart';

import '../model/wallet_item.dart';
import 'scan_store.dart';

/// Wallet items are items of the Wallet app, sealed with its own key
/// (`app = 'wallet'`), under three kinds: `card` (payment cards),
/// `document` (IDs, insurance, anything else) and `pass` (loyalty cards,
/// tickets). Folders are kind `folder`. No database change.
ZtCollection<WalletItem> _items(String kind) => ZtCollection<WalletItem>(
  kind: kind,
  fromJson: (id, json, _) => WalletItem.fromJson(id, json),
  toJson: (item) => item.toJson(),
  idOf: (item) => item.id,
);

final cardsCollection = _items('card');
final documentsCollection = _items('document');
final passesCollection = _items('pass');

/// The collection an item of [type] is kept in.
ZtCollection<WalletItem> collectionFor(ItemType type) =>
    switch (type.syncKind) {
      'card' => cardsCollection,
      'pass' => passesCollection,
      _ => documentsCollection,
    };

final foldersCollection = ZtCollection<WalletFolder>(
  kind: 'folder',
  fromJson: (id, json, _) => WalletFolder.fromJson(id, json),
  toJson: (f) => f.toJson(),
  idOf: (f) => f.id,
);

Stream<List<T>> _watch<T>(Ref ref, ZtCollection<T> c) async* {
  final store = await ref.watch(ztLocalStoreProvider.future);
  if (store is ZtLocalStore) {
    yield* c.watch(store);
  } else {
    yield await c.list(store);
  }
}

/// Pinned first, then by title.
int compareItems(WalletItem a, WalletItem b) {
  if (a.pinned != b.pinned) return a.pinned ? -1 : 1;
  final byTitle = a.displayTitle.toLowerCase().compareTo(
    b.displayTitle.toLowerCase(),
  );
  if (byTitle != 0) return byTitle;
  return a.id.compareTo(b.id);
}

int compareFolders(WalletFolder a, WalletFolder b) {
  final byOrder = a.order.compareTo(b.order);
  return byOrder != 0
      ? byOrder
      : a.name.toLowerCase().compareTo(b.name.toLowerCase());
}

/// The three item kinds as one list, updated when any of them changes.
Stream<List<WalletItem>> _watchAllItems(Ref ref) {
  final controller = StreamController<List<WalletItem>>();
  final latest = <String, List<WalletItem>>{};
  final subs = <StreamSubscription<List<WalletItem>>>[];
  for (final c in [cardsCollection, documentsCollection, passesCollection]) {
    subs.add(
      _watch(ref, c).listen((list) {
        latest[c.kind!] = list;
        // Wait for all three before the first list, so the screen does not
        // show "empty" for a moment.
        if (latest.length == 3) {
          controller.add(
            [for (final l in latest.values) ...l]..sort(compareItems),
          );
        }
      }, onError: controller.addError),
    );
  }
  controller.onCancel = () async {
    for (final s in subs) {
      await s.cancel();
    }
  };
  return controller.stream;
}

/// Every item, the trash included, in list order.
final allItemsProvider = StreamProvider<List<WalletItem>>(_watchAllItems);

/// The items shown in the wallet (not in the trash).
final itemsProvider = Provider<AsyncValue<List<WalletItem>>>(
  (ref) => ref
      .watch(allItemsProvider)
      .whenData(
        (l) => [
          for (final i in l)
            if (!i.trashed) i,
        ],
      ),
);

final trashedItemsProvider = Provider<List<WalletItem>>(
  (ref) => [
    for (final i in ref.watch(allItemsProvider).value ?? const <WalletItem>[])
      if (i.trashed) i,
  ],
);

final foldersProvider = StreamProvider<List<WalletFolder>>(
  (ref) =>
      _watch(ref, foldersCollection).map((l) => [...l]..sort(compareFolders)),
);

/// Today, for expiry badges; a test sets its own.
///
/// The app can stay open, or wait in the background, past midnight, so the
/// value is read again when the day ends and whenever the app comes back.
final todayProvider = Provider<DateTime>((ref) {
  final now = DateTime.now();
  final nextDay = DateTime(now.year, now.month, now.day + 1);
  final timer = Timer(
    nextDay.difference(now) + const Duration(seconds: 1),
    ref.invalidateSelf,
  );
  final listener = AppLifecycleListener(
    onResume: () {
      final t = DateTime.now();
      if (t.year != now.year || t.month != now.month || t.day != now.day) {
        ref.invalidateSelf();
      }
    },
  );
  ref.onDispose(() {
    timer.cancel();
    listener.dispose();
  });
  return now;
});

final walletRepositoryProvider = Provider<WalletRepository>(
  (ref) => WalletRepository(ref),
);

/// Saves and deletes through the shared sync controller, so every change
/// is encrypted, stored locally and sent to the account's other devices.
class WalletRepository {
  WalletRepository(this._ref);
  final Ref _ref;

  /// How long an item stays in the trash before it is deleted for good.
  static const trashKeeps = Duration(days: 30);

  static const _uuid = Uuid();
  static String newId() => _uuid.v4();

  SyncController get _sync => _ref.read(ztSyncControllerProvider.notifier);
  Future<LocalItemStore> get _store => _ref.read(ztLocalStoreProvider.future);

  Future<List<WalletItem>> allItems() async {
    final store = await _store;
    return [
      ...await cardsCollection.list(store),
      ...await documentsCollection.list(store),
      ...await passesCollection.list(store),
    ];
  }

  Future<List<WalletFolder>> allFolders() async =>
      foldersCollection.list(await _store);

  Future<void> save(WalletItem item) async =>
      collectionFor(item.type).save(_sync, await _store, item);

  /// Deletes the item for good, with its scans. Its security code, kept on
  /// this phone only, goes with it (see `CardCodes`).
  Future<void> deleteForever(WalletItem item) async {
    await collectionFor(item.type).delete(_sync, item.id);
    if (item.scans.isNotEmpty) {
      try {
        await _ref.read(scanStoreProvider).deleteAll(item.scans);
      } on Object {
        // Kept for the next try: the files are sealed and their keys went
        // with the item, so nobody can open them.
      }
    }
  }

  Future<void> saveFolder(WalletFolder folder) async =>
      foldersCollection.save(_sync, await _store, folder);

  /// Makes a folder called [name], after the others.
  Future<WalletFolder> addFolder(String name) async {
    final folders = await allFolders();
    final folder = WalletFolder(
      id: newId(),
      name: name.trim(),
      order: folders.fold<int>(0, (m, f) => f.order > m ? f.order : m) + 1,
    );
    await saveFolder(folder);
    return folder;
  }

  /// Deletes the folder; its items stay, outside any folder.
  Future<void> deleteFolder(String id) async {
    for (final i in await allItems()) {
      if (i.folderId == id) await save(i.copyWith(folderId: () => null));
    }
    await removeFolder(id);
  }

  /// Removes the folder itself, nothing else. Use [deleteFolder].
  @protected
  Future<void> removeFolder(String id) => foldersCollection.delete(_sync, id);

  Future<void> trash(WalletItem item, {DateTime? now}) =>
      save(item.copyWith(trashedAt: () => now ?? DateTime.now()));

  Future<void> restore(WalletItem item) =>
      save(item.copyWith(trashedAt: () => null));

  /// The items that have been in the trash longer than [trashKeeps].
  Future<List<WalletItem>> oldTrash({DateTime? now}) async {
    final cutoff = (now ?? DateTime.now()).subtract(trashKeeps);
    return [
      for (final i in await allItems())
        if (i.trashedAt != null && i.trashedAt!.isBefore(cutoff)) i,
    ];
  }
}
