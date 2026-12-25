import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:zero_trust_core/zero_trust_core.dart';
import 'package:zt_sharing_ui/zt_sharing_ui.dart';

import '../model/family_share.dart';
import '../model/wallet_item.dart';

// The ZT Family circles (S-10) through the suite's shared reader and
// publisher (zt_sharing_ui): empty while the vault is locked, without
// opening the family spaces, and read again after every write made here.

/// The ZT Family circles this account is in (S-10), by name. Empty until
/// the person joins one in ZT Family, and while locked.
final familyCirclesProvider = FutureProvider<List<FamilyCircle>>((ref) async {
  return [
    for (final c in await ref.watch(ztFamilyCirclesProvider.future))
      (id: c.spaceId, name: c.name),
  ];
});

/// What other members show in the circles, read-only.
final familyItemsProvider = FutureProvider<List<FamilyItem>>((ref) async {
  final circles = await ref.watch(ztFamilyCirclesProvider.future);
  // Writers' names from each circle's roster, which still knows a member
  // who has left.
  final spaces = {
    for (final e in ref.read(ztFamilySpacesProvider).entries)
      if (e.space case final space?) e.info.id: space,
  };
  final out = <FamilyItem>[];
  for (final c in circles) {
    for (final row in c.itemsOf(FamilyShare.app)) {
      final owner = FamilyShare.ownerOf(row.itemId);
      if (owner == null || owner == c.myUserId) continue;
      final item = FamilyShare.readCopy(row.itemId, row.json);
      if (item == null) continue;
      out.add(
        FamilyItem(
          item: item,
          circleId: c.spaceId,
          circleName: c.name,
          ownerName:
              spaces[c.spaceId]?.roster[owner]?.name ??
              c.memberNames[owner] ??
              '',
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

/// What every circle should hold of this account's [items]: the shared
/// publisher saves what changed and removes this account's copies that are
/// no longer wanted (its default rule: `wallet/item/<this user>/…` only);
/// other members' copies are never touched.
ZtFamilyPublication walletPublication(
  List<WalletItem> items,
  List<WalletFolder> folders,
  String Function(WalletItem) titleOf,
) => ZtFamilyPublication(
  app: FamilyShare.app,
  want: (circle) => FamilyShare.itemsFor(
    circle.spaceId,
    circle.myUserId,
    items,
    folders,
    titleOf,
  ),
);

final familySyncProvider = Provider<FamilySync>((ref) {
  return (items, folders, titleOf) async {
    // Only on phones: tests and desktops have no circles.
    if (kIsWeb ||
        !(defaultTargetPlatform == TargetPlatform.android ||
            defaultTargetPlatform == TargetPlatform.iOS)) {
      return;
    }
    await ref
        .read(ztFamilyPublisherProvider)
        .publish(walletPublication(items, folders, titleOf));
  };
});
