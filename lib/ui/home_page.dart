import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../app/wallet_chores.dart';
import '../data/card_codes.dart';
import '../data/wallet_family.dart';
import '../data/wallet_store.dart';
import '../l10n/l10n.dart';
import '../model/family_share.dart';
import '../model/wallet_item.dart';
import 'common.dart';
import 'edit_item_page.dart';
import 'item_page.dart';
import 'pass_import.dart';
import 'settings_page.dart';

/// The wallet: every card and document, grouped by type, with search and
/// folders.
class HomePage extends ConsumerStatefulWidget {
  const HomePage({super.key});

  /// Screens this wide (tablets, unfolded phones) show the list and the
  /// open item side by side.
  static const twoPaneWidth = 840.0;

  /// How wide the list is beside an open item.
  static const listWidth = 400.0;

  @override
  ConsumerState<HomePage> createState() => _HomePageState();
}

class _HomePageState extends ConsumerState<HomePage> {
  final _search = TextEditingController();
  String _query = '';

  /// The folder picked above the list; null shows everything.
  String? _folderId;

  /// On a tablet, what shows beside the list: an item's id, or
  /// `family:<key>` for one from the family. Null shows a hint.
  String? _selected;

  /// Opens [item]: beside the list on a tablet, as its own page on a phone.
  void _open(BuildContext context, WalletItem item, FamilyItem? family) {
    if (MediaQuery.sizeOf(context).width >= HomePage.twoPaneWidth) {
      setState(
        () => _selected = family == null ? item.id : 'family:${family.key}',
      );
      return;
    }
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => family == null
            ? ItemPage(itemId: item.id)
            : ItemPage.family(family),
      ),
    );
  }

  /// What shows beside the list on a tablet.
  Widget _detail(List<WalletItem> items, List<FamilyItem> family) {
    final selected = _selected;
    void close() => setState(() => _selected = null);
    if (selected != null && selected.startsWith('family:')) {
      final key = selected.substring('family:'.length);
      final f = family.where((f) => f.key == key).firstOrNull;
      if (f != null) {
        return ItemPage.family(f, key: ValueKey(selected), onClosed: close);
      }
    } else if (selected != null && items.any((i) => i.id == selected)) {
      return ItemPage(
        key: ValueKey(selected),
        itemId: selected,
        onClosed: close,
      );
    }
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Text(
          context.l10n.tabletPickItem,
          key: const Key('detail-hint'),
          textAlign: TextAlign.center,
          style: TextStyle(color: Theme.of(context).colorScheme.outline),
        ),
      ),
    );
  }

  @override
  void initState() {
    super.initState();
    _emptyOldTrash();
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  /// Deletes what has been in the trash for a month, and the security
  /// codes of deleted cards.
  Future<void> _emptyOldTrash() async {
    try {
      final repo = ref.read(walletRepositoryProvider);
      final codes = ref.read(cardCodesProvider);
      for (final item in await repo.oldTrash()) {
        await repo.deleteForever(item);
        await codes.remove(item.id);
      }
    } on Object {
      // Next time.
    }
  }

  Future<void> _add() async {
    final type = await pickItemType(context, offerPass: true);
    if (type == null || !mounted) return;
    if (type == pickPass) {
      await importPass(context, ref, folderId: _folderId);
      return;
    }
    if (type is! ItemType) return;
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => EditItemPage(type: type, folderId: _folderId),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final items = ref.watch(itemsProvider);
    final folders = ref.watch(foldersProvider).value ?? const <WalletFolder>[];
    final today = ref.watch(todayProvider);
    final family = ref.watch(familyItemsProvider).value ?? const <FamilyItem>[];
    final foldersById = {for (final f in folders) f.id: f};
    final wide = MediaQuery.sizeOf(context).width >= HomePage.twoPaneWidth;
    if (_folderId != null && !folders.any((f) => f.id == _folderId)) {
      _folderId = null;
    }
    return WalletChores(
      child: Scaffold(
        appBar: AppBar(
          title: Text(l.appTitle),
          actions: [
            IconButton(
              key: const Key('open-settings'),
              tooltip: l.settings,
              icon: const Icon(Icons.settings_outlined),
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const WalletSettingsPage(),
                ),
              ),
            ),
          ],
        ),
        floatingActionButton: FloatingActionButton.extended(
          key: const Key('add-item'),
          onPressed: _add,
          icon: const Icon(Icons.add),
          label: Text(l.add),
        ),
        // On a tablet the button sits over the list, not the open item.
        floatingActionButtonLocation: wide
            ? FloatingActionButtonLocation.startFloat
            : null,
        body: _layout(
          wide,
          items.value ?? const <WalletItem>[],
          family,
          items.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (e, _) => Center(child: Text(l.couldNotOpen)),
            data: (all) {
              if (all.isEmpty && family.isEmpty) return _Empty();
              final query = _query.trim().toLowerCase();
              final shown = [
                for (final i in all)
                  if ((_folderId == null || i.folderId == _folderId) &&
                      i.matches(query))
                    i,
              ];
              // Other members' items: under everything, not in a folder.
              final fromFamily =
                  <FamilyItem>[
                    if (_folderId == null)
                      for (final f in family)
                        if (f.item.matches(query)) f,
                  ]..sort(
                    (a, b) => itemName(context, a.item).toLowerCase().compareTo(
                      itemName(context, b.item).toLowerCase(),
                    ),
                  );
              return CustomScrollView(
                slivers: [
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
                      child: SearchBar(
                        key: const Key('search'),
                        controller: _search,
                        hintText: l.searchHint,
                        leading: const Icon(Icons.search),
                        elevation: const WidgetStatePropertyAll(0),
                        onChanged: (v) => setState(() => _query = v),
                        trailing: [
                          if (_query.isNotEmpty)
                            IconButton(
                              tooltip: l.clearSearch,
                              icon: const Icon(Icons.close),
                              onPressed: () => setState(() {
                                _search.clear();
                                _query = '';
                              }),
                            ),
                        ],
                      ),
                    ),
                  ),
                  if (folders.isNotEmpty)
                    SliverToBoxAdapter(
                      child: SizedBox(
                        height: 48,
                        child: ListView(
                          key: const Key('folder-chips'),
                          scrollDirection: Axis.horizontal,
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          children: [
                            _chip(l.allItems, null),
                            for (final f in folders) _chip(f.name, f.id),
                          ],
                        ),
                      ),
                    ),
                  if (shown.isEmpty && fromFamily.isEmpty)
                    SliverFillRemaining(
                      hasScrollBody: false,
                      child: Center(
                        child: Padding(
                          padding: const EdgeInsets.all(24),
                          child: Text(
                            l.nothingFound,
                            textAlign: TextAlign.center,
                          ),
                        ),
                      ),
                    ),
                  for (final type in ItemType.values)
                    ..._section(context, type, shown, today, foldersById),
                  if (fromFamily.isNotEmpty) ...[
                    _heading(context, l.familySection, 'section-family'),
                    SliverList.list(
                      children: [
                        for (final f in fromFamily)
                          ItemTile(
                            item: f.item,
                            today: today,
                            family: f,
                            selected: wide && _selected == 'family:${f.key}',
                            onOpen: () => _open(context, f.item, f),
                          ),
                      ],
                    ),
                  ],
                  // Room for the add button over the last item.
                  const SliverToBoxAdapter(child: SizedBox(height: 88)),
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  /// The list alone on a phone; on a tablet the list, then the open item.
  Widget _layout(
    bool wide,
    List<WalletItem> items,
    List<FamilyItem> family,
    Widget list,
  ) {
    if (!wide) return list;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(width: HomePage.listWidth, child: list),
        const VerticalDivider(width: 1),
        Expanded(
          child: KeyedSubtree(
            key: const Key('detail-pane'),
            child: _detail(items, family),
          ),
        ),
      ],
    );
  }

  Widget _chip(String label, String? id) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
    child: ChoiceChip(
      key: Key('folder-${id ?? 'all'}'),
      label: Text(label),
      selected: _folderId == id,
      onSelected: (_) => setState(() => _folderId = id),
    ),
  );

  Widget _heading(BuildContext context, String text, String key) =>
      SliverToBoxAdapter(
        child: Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(16, 16, 16, 4),
          child: Text(
            text,
            key: Key(key),
            style: Theme.of(context).textTheme.titleSmall?.copyWith(
              color: Theme.of(context).colorScheme.primary,
            ),
          ),
        ),
      );

  List<Widget> _section(
    BuildContext context,
    ItemType type,
    List<WalletItem> shown,
    DateTime today,
    Map<String, WalletFolder> folders,
  ) {
    final items = [
      for (final i in shown)
        if (i.type == type) i,
    ];
    if (items.isEmpty) return const [];
    return [
      _heading(
        context,
        typeSection(context.l10n, type),
        'section-${type.name}',
      ),
      SliverList.list(
        children: [
          for (final item in items)
            ItemTile(
              item: item,
              today: today,
              shared: FamilyShare.circleOf(item, folders) != null,
              selected:
                  MediaQuery.sizeOf(context).width >= HomePage.twoPaneWidth &&
                  _selected == item.id,
              onOpen: () => _open(context, item, null),
            ),
        ],
      ),
    ];
  }
}

/// One item in the list: its badge, name, a safe summary (never a full
/// number) and its expiry. A [family] item says whose it is and opens
/// read-only; a [shared] one carries the family icon.
class ItemTile extends StatelessWidget {
  const ItemTile({
    super.key,
    required this.item,
    required this.today,
    this.shared = false,
    this.family,
    this.selected = false,
    this.onOpen,
  });

  final WalletItem item;
  final DateTime today;
  final bool shared;
  final FamilyItem? family;

  /// Open beside the list (tablets).
  final bool selected;

  /// Opens it; without one the item opens as its own page.
  final VoidCallback? onOpen;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final family = this.family;
    final summary = itemSubtitle(context, item);
    final subtitle = family == null
        ? summary
        : [
            l.familyFrom(
              family.ownerName.isEmpty ? l.familySomeone : family.ownerName,
            ),
            if (summary.isNotEmpty) summary,
          ].join(' · ');
    final outline = Theme.of(context).colorScheme.outline;
    return ListTile(
      key: Key(family == null ? 'item-${item.id}' : 'family-${family.key}'),
      leading: TypeBadge(item.type),
      title: Row(
        children: [
          Flexible(
            child: Text(
              itemName(context, item),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          if (item.pinned && family == null) ...[
            const SizedBox(width: 6),
            Icon(Icons.push_pin, size: 14, color: outline),
          ],
          if (shared) ...[
            const SizedBox(width: 6),
            Icon(
              Icons.family_restroom_outlined,
              key: Key('shared-${item.id}'),
              size: 14,
              color: outline,
              semanticLabel: l.familySharedIcon,
            ),
          ],
        ],
      ),
      subtitle: subtitle.isEmpty
          ? null
          : Text(
              subtitle,
              key: Key(
                family == null
                    ? 'subtitle-${item.id}'
                    : 'subtitle-${family.key}',
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
      trailing: ExpiryBadge(item: item, today: today),
      selected: selected,
      onTap:
          onOpen ??
          () => Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => family == null
                  ? ItemPage(itemId: item.id)
                  : ItemPage.family(family),
            ),
          ),
    );
  }
}

class _Empty extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final theme = Theme.of(context);
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(32, 32, 32, 120),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.account_balance_wallet_outlined,
              size: 64,
              color: theme.colorScheme.primary,
            ),
            const SizedBox(height: 16),
            Text(
              l.emptyTitle,
              style: theme.textTheme.titleLarge,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              l.emptyBody,
              key: const Key('empty-body'),
              style: theme.textTheme.bodyMedium,
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}

/// The sheet that asks what to add.
/// What [pickItemType] gives for "Import a pass".
const pickPass = 'pkpass';

/// Asks what to add: one of the types, or ([offerPass]) a pass file, which
/// gives [pickPass].
Future<Object?> pickItemType(BuildContext context, {bool offerPass = false}) {
  final l = context.l10n;
  return showModalBottomSheet<Object>(
    context: context,
    // Six rows overflow a small phone without it.
    isScrollControlled: true,
    showDragHandle: true,
    builder: (ctx) => SafeArea(
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 8),
              child: Text(
                l.addWhat,
                style: Theme.of(ctx).textTheme.titleMedium,
              ),
            ),
            for (final type in ItemType.values)
              ListTile(
                key: Key('add-${type.name}'),
                leading: TypeBadge(type, size: 36),
                title: Text(typeName(l, type)),
                subtitle: Text(typeHint(l, type)),
                onTap: () => Navigator.pop(ctx, type),
              ),
            if (offerPass) ...[
              const Divider(),
              ListTile(
                key: const Key('add-pkpass'),
                leading: const Icon(Icons.file_open_outlined),
                title: Text(l.importPass),
                subtitle: Text(l.importPassHint),
                onTap: () => Navigator.pop(ctx, pickPass),
              ),
            ],
            const SizedBox(height: 8),
          ],
        ),
      ),
    ),
  );
}
