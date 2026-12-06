import 'dart:convert';

import 'package:zero_trust_core/zero_trust_core.dart'
    show LocalItem, ZtFamilySpace, ZtFamilySummary;

import 'wallet_item.dart';

/// WL3: cards and documents shown in a ZT Family circle (S-10). Only items
/// whose owner chose a circle, directly or through their folder, are
/// copied there; everyone in the circle then sees them, read-only, in
/// their own ZT Wallet and in ZT Family's hub ("Family documents").
///
/// The copy is `wallet/item/<user>/<item id>` (kind `wallet.item`): the
/// item's own JSON without its scans (attachments are per account), its
/// folder, pin, trash and reminder choice, plus the common
/// [ZtFamilySummary] (title, `at` = a pass's time, `due` = the expiry
/// date). A payment
/// card's security code is never in an item, so it is never shared. This
/// account's phones refresh the copy; items switched off, moved out of a
/// shared folder, trashed or deleted are removed. Other members' copies
/// are never touched.
abstract final class FamilyShare {
  static const app = 'wallet';
  static const kind = 'wallet.item';

  static String itemId(String user, String id) =>
      ZtFamilySpace.itemId(app, 'item', '$user/$id');

  /// Whether a circle item is one [user] wrote.
  static bool isMine(String itemId, String user) =>
      itemId.startsWith('$app/item/$user/');

  /// The writer's user id in a circle item's id, or null.
  static String? ownerOf(String itemId) {
    final rest = itemId.startsWith('$app/item/')
        ? itemId.substring('$app/item/'.length)
        : null;
    final slash = rest?.indexOf('/') ?? -1;
    return slash > 0 ? rest!.substring(0, slash) : null;
  }

  /// The circle [item] is shown in: its own choice, else its folder's.
  static String? circleOf(WalletItem item, Map<String, WalletFolder> folders) {
    if (item.trashed) return null;
    return item.familyCircle ?? folders[item.folderId]?.familyCircle;
  }

  /// The JSON a circle gets for [item]: no scans, nothing about how this
  /// account files it.
  static Map<String, Object?> copyOf(WalletItem item, String title) {
    final json = item
        .copyWith(
          scans: const [],
          folderId: () => null,
          pinned: false,
          trashedAt: () => null,
          remind: true,
          familyCircle: () => null,
        )
        .toJson();
    return ZtFamilySummary(
      title: title,
      kind: kind,
      at: item.happensAt,
      due: item.expiresOn,
    ).addTo({...json, 'kind': kind});
  }

  /// What circle [circleId] should hold of [user]'s [items].
  static Map<String, Map<String, Object?>> itemsFor(
    String circleId,
    String user,
    List<WalletItem> items,
    List<WalletFolder> folders,
    String Function(WalletItem) titleOf,
  ) {
    final byId = {for (final f in folders) f.id: f};
    return {
      for (final i in items)
        if (circleOf(i, byId) == circleId)
          itemId(user, i.id): copyOf(i, titleOf(i)),
    };
  }

  /// What to save and delete in one circle: [want] against what it holds.
  static ({Map<String, Map<String, Object?>> save, Set<String> delete}) diff({
    required Iterable<LocalItem> existing,
    required Map<String, Map<String, Object?>> want,
    required String user,
  }) {
    final have = <String, LocalItem>{
      for (final i in existing)
        if (!i.deleted && ZtFamilySpace.belongsTo(i.itemId, app)) i.itemId: i,
    };
    return (
      save: {
        for (final e in want.entries)
          if (jsonEncode(have[e.key]?.json) != jsonEncode(e.value))
            e.key: e.value,
      },
      delete: {
        for (final i in have.values)
          if (!want.containsKey(i.itemId) && isMine(i.itemId, user)) i.itemId,
      },
    );
  }

  /// Another member's item from a circle's [json], or null when it isn't
  /// one.
  static WalletItem? readCopy(String itemId, Map<String, Object?>? json) {
    if (json == null || json['kind'] != kind) return null;
    final owner = ownerOf(itemId);
    if (owner == null) return null;
    final id = itemId.substring('$app/item/$owner/'.length);
    final item = WalletItem.fromJson(id, json);
    // Whatever was sent, a copy carries no scans and is never in a trash.
    return item.copyWith(scans: const [], trashedAt: () => null);
  }
}

/// A card or document another member shows in a circle.
class FamilyItem {
  const FamilyItem({
    required this.item,
    required this.circleId,
    required this.circleName,
    required this.ownerName,
  });

  final WalletItem item;
  final String circleId;
  final String circleName;
  final String ownerName;

  /// Unique across circles and owners.
  String get key => '$circleId/${item.id}';
}

/// A ZT Family circle this account is in.
typedef FamilyCircle = ({String id, String name});
