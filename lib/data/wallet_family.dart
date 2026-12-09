import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:zero_trust_core/zero_trust_core.dart';

import '../model/family_share.dart';
import '../model/wallet_item.dart';

/// The ZT Family circles this account is in (S-10), by name. Empty until
/// the person joins one in ZT Family.
final familyCirclesProvider = FutureProvider<List<FamilyCircle>>((ref) async {
  final state = ref.watch(ztFamilySpacesProvider);
  final out = <FamilyCircle>[];
  for (final e in state.entries) {
    final space = e.space;
    if (space == null) continue;
    final item = await space.store.get('family.circle');
    final name = item == null || item.deleted
        ? ''
        : (item.json?['name'] as String? ?? '').trim();
    out.add((id: e.info.id, name: name));
  }
  return out;
});

/// What other members show in the circles, read-only.
final familyItemsProvider = FutureProvider<List<FamilyItem>>((ref) async {
  final state = ref.watch(ztFamilySpacesProvider);
  final out = <FamilyItem>[];
  for (final e in state.entries) {
    final space = e.space;
    if (space == null) continue;
    final me = space.codec.myUserId;
    final circle = await space.store.get('family.circle');
    final circleName = (circle?.json?['name'] as String? ?? '').trim();
    for (final row in await space.store.all()) {
      if (row.deleted ||
          !ZtFamilySpace.belongsTo(row.itemId, FamilyShare.app)) {
        continue;
      }
      final owner = FamilyShare.ownerOf(row.itemId);
      if (owner == null || owner == me) continue;
      final item = FamilyShare.readCopy(row.itemId, row.json);
      if (item == null) continue;
      out.add(
        FamilyItem(
          item: item,
          circleId: e.info.id,
          circleName: circleName,
          ownerName: space.roster[owner]?.name ?? '',
        ),
      );
    }
  }
  return out;
});

/// Brings every circle up to date with this account's [items]. A function,
/// so tests can watch what would be written.
typedef FamilySync =
    Future<void> Function(
      List<WalletItem> items,
      List<WalletFolder> folders,
      String Function(WalletItem) titleOf,
    );

final familySyncProvider = Provider<FamilySync>((ref) {
  return (items, folders, titleOf) async {
    // Only on phones: tests and desktops have no circles.
    if (kIsWeb ||
        !(defaultTargetPlatform == TargetPlatform.android ||
            defaultTargetPlatform == TargetPlatform.iOS)) {
      return;
    }
    final state = ref.read(ztFamilySpacesProvider);
    if (!state.ready) return;
    final circles = ref.read(ztFamilySpacesProvider.notifier);
    for (final entry in state.entries) {
      final space = entry.space;
      if (space == null) continue;
      final user = space.codec.myUserId;
      if (user.isEmpty) continue;
      final changes = FamilyShare.diff(
        existing: await space.store.all(),
        want: FamilyShare.itemsFor(
          entry.info.id,
          user,
          items,
          folders,
          titleOf,
        ),
        user: user,
      );
      for (final e in changes.save.entries) {
        await circles.save(entry.info.id, e.key, e.value);
      }
      for (final id in changes.delete) {
        await circles.delete(entry.info.id, id);
      }
    }
  };
});
