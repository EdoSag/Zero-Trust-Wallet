import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/card_codes.dart';
import '../data/wallet_store.dart';
import '../l10n/l10n.dart';
import '../model/wallet_item.dart';
import 'common.dart';

/// Cards and documents moved to the trash: put back, or deleted for good.
/// Each is deleted on its own after 30 days.
class TrashPage extends ConsumerWidget {
  const TrashPage({super.key});

  Future<void> _delete(
    BuildContext context,
    WidgetRef ref,
    WalletItem item,
  ) async {
    final l = context.l10n;
    final ok = await confirm(
      context,
      title: l.deleteForeverTitle(itemName(context, item)),
      body: l.deleteForeverBody,
      action: l.deleteForever,
      destructive: true,
    );
    if (!ok) return;
    await ref.read(walletRepositoryProvider).deleteForever(item);
    // The security code on this phone goes with the card.
    await ref.read(cardCodesProvider).remove(item.id);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final trashed = ref.watch(trashedItemsProvider);
    final now = DateTime.now();
    final keeps = WalletRepository.trashKeeps.inDays;
    return Scaffold(
      appBar: AppBar(title: Text(l.trash)),
      body: trashed.isEmpty
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(32),
                child: Text(l.trashEmpty, textAlign: TextAlign.center),
              ),
            )
          : ListView(
              children: [
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Text(l.trashHint),
                ),
                for (final item in trashed)
                  ListTile(
                    key: Key('trashed-${item.id}'),
                    leading: TypeBadge(item.type),
                    title: Text(
                      itemName(context, item),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    subtitle: Text(
                      l.daysLeft(
                        (keeps - now.difference(item.trashedAt!).inDays).clamp(
                          0,
                          keeps,
                        ),
                      ),
                    ),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          key: Key('restore-${item.id}'),
                          tooltip: l.restore,
                          icon: const Icon(Icons.restore_from_trash_outlined),
                          onPressed: () =>
                              ref.read(walletRepositoryProvider).restore(item),
                        ),
                        IconButton(
                          key: Key('delete-${item.id}'),
                          tooltip: l.deleteForever,
                          icon: const Icon(Icons.delete_forever_outlined),
                          onPressed: () => _delete(context, ref, item),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
    );
  }
}
