import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../app/wallet_settings.dart';
import '../data/card_codes.dart';
import '../data/wallet_family.dart';
import '../data/wallet_store.dart';
import '../l10n/l10n.dart';
import '../model/card_number.dart';
import '../model/family_share.dart';
import '../model/wallet_item.dart';
import '../platform/device_bridge.dart';
import 'code_pages.dart';
import 'common.dart';
import 'edit_item_page.dart';
import 'family_ui.dart';
import 'scan_pages.dart';

/// One card or document, read-only. Secret values (card number, security
/// code, ID and policy numbers) stay masked until the owner confirms with
/// the fingerprint or password, and hide again after [showFor].
///
/// [ItemPage.family] shows what another member shows in a family circle:
/// the same view, with nothing to change and no security code.
class ItemPage extends ConsumerStatefulWidget {
  const ItemPage({super.key, required this.itemId, this.onClosed})
    : family = null;

  ItemPage.family(FamilyItem this.family, {super.key, this.onClosed})
    : itemId = family.item.id;

  final String itemId;
  final FamilyItem? family;

  /// Shown beside the list on a tablet: called instead of going back when
  /// the item moves to the trash. Null on a phone, where it is a page.
  final VoidCallback? onClosed;

  /// How long a revealed secret stays on screen.
  static const showFor = Duration(seconds: 30);

  @override
  ConsumerState<ItemPage> createState() => _ItemPageState();
}

class _ItemPageState extends ConsumerState<ItemPage> {
  /// What is revealed now: field names, `cvv`, or `custom-<n>`.
  final _shown = <String>{};
  Timer? _hide;

  /// The security code once read from this phone, while it is shown.
  String? _cvv;
  bool? _hasCvv;

  @override
  void dispose() {
    _hide?.cancel();
    _cvv = null;
    super.dispose();
  }

  Future<void> _loadHasCvv(WalletItem item) async {
    if (_hasCvv != null || item.type != ItemType.payment) return;
    final has = await ref.read(cardCodesProvider).has(item.id);
    if (mounted) setState(() => _hasCvv = has);
  }

  void _hideAll() {
    _hide?.cancel();
    if (!mounted) return;
    setState(() {
      _shown.clear();
      _cvv = null;
    });
  }

  Future<void> _toggle(String key, {Future<void> Function()? load}) async {
    if (_shown.contains(key)) {
      setState(() {
        _shown.remove(key);
        if (key == 'cvv') _cvv = null;
      });
      return;
    }
    if (!await mayReveal(context, ref) || !mounted) return;
    await load?.call();
    if (!mounted) return;
    setState(() => _shown.add(key));
    _hide?.cancel();
    _hide = Timer(ItemPage.showFor, _hideAll);
  }

  Future<void> _copySecret(String value) async {
    if (!await mayReveal(context, ref) || !mounted) return;
    await copyDetail(context, ref, value);
  }

  Future<void> _copyCvv(WalletItem item) async {
    if (!await mayReveal(context, ref) || !mounted) return;
    final code = await ref.read(cardCodesProvider).read(item.id);
    if (code == null || !mounted) return;
    await copyDetail(context, ref, code);
  }

  Future<void> _call(String number) async {
    final uri = Uri(scheme: 'tel', path: number.replaceAll(' ', ''));
    await launchUrl(uri);
  }

  Future<void> _moveToFolder(WalletItem item) async {
    final l = context.l10n;
    final folders = await ref.read(walletRepositoryProvider).allFolders()
      ..sort(compareFolders);
    if (!mounted) return;
    final picked = await showDialog<String>(
      context: context,
      builder: (ctx) => SimpleDialog(
        title: Text(l.moveToFolder),
        children: [
          ListTile(
            leading: Icon(
              item.folderId == null
                  ? Icons.radio_button_checked
                  : Icons.radio_button_unchecked,
            ),
            title: Text(l.noFolder),
            onTap: () => Navigator.pop(ctx, ''),
          ),
          for (final f in folders)
            ListTile(
              leading: Icon(
                item.folderId == f.id
                    ? Icons.radio_button_checked
                    : Icons.radio_button_unchecked,
              ),
              title: Text(f.name),
              onTap: () => Navigator.pop(ctx, f.id),
            ),
          if (folders.isEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 8, 24, 8),
              child: Text(l.noFoldersYet),
            ),
        ],
      ),
    );
    if (picked == null) return;
    await ref
        .read(walletRepositoryProvider)
        .save(item.copyWith(folderId: () => picked.isEmpty ? null : picked));
  }

  /// Opens the scans at [index]. Scans of cards, IDs and policies show
  /// their numbers, so they ask first, like a hidden number does.
  Future<void> _openScan(WalletItem item, int index) async {
    if (item.scansAreSecret && !await mayReveal(context, ref)) return;
    if (!mounted) return;
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ScanViewerPage(
          scans: item.scans,
          title: itemName(context, item),
          initial: index,
        ),
      ),
    );
  }

  Widget _scans(BuildContext context, WalletItem item) {
    final l = context.l10n;
    return Padding(
      key: const Key('item-scans'),
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(l.scans, style: Theme.of(context).textTheme.titleSmall),
          const SizedBox(height: 8),
          SizedBox(
            height: ScanThumb.size.height + 24,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: item.scans.length,
              separatorBuilder: (_, _) => const SizedBox(width: 8),
              itemBuilder: (_, i) => ScanThumb(
                key: Key('item-scan-$i'),
                scan: item.scans[i],
                label: scanLabel(l, item.scans, i),
                covered: item.scansAreSecret,
                onTap: () => _openScan(item, i),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _code(BuildContext context, WalletItem item) {
    final code = item.code!;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
      child: Card.outlined(
        key: const Key('item-code'),
        margin: EdgeInsets.zero,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) =>
                  FullCodePage(code: code, title: itemName(context, item)),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              CodeView(code: code),
              Padding(
                padding: const EdgeInsets.all(8),
                child: Text(
                  context.l10n.codeTapToShow,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _addToCalendar(WalletItem item) async {
    final l = context.l10n;
    final bridge = ref.read(deviceBridgeProvider);
    final name = itemName(context, item);
    final bool ok;
    final at = item.happensAt;
    if (at != null) {
      final place = item.field(WalletField.place);
      ok = await bridge.addToCalendar(
        title: name,
        start: at,
        end: at.add(const Duration(hours: 2)),
        location: place.isEmpty ? null : place,
      );
    } else {
      final end = item.expiresOn!;
      ok = await bridge.addToCalendar(
        title: l.calendarExpires(name),
        start: end,
        end: end.add(const Duration(days: 1)),
        allDay: true,
      );
    }
    if (!ok && mounted) showSnack(context, l.noCalendarApp);
  }

  Future<void> _toggleWidget(WalletItem item, bool shown) async {
    final l = context.l10n;
    final settings = ref.read(walletSettingsProvider.notifier);
    if (shown) {
      await settings.setWidgetItem(null);
      return;
    }
    final ok = await confirm(
      context,
      title: l.widgetConfirmTitle,
      body: l.widgetConfirmBody,
      action: l.widgetShow,
    );
    if (!ok || !mounted) return;
    await settings.setWidgetDetails(true);
    await settings.setWidgetItem(item.id);
    if (mounted) showSnack(context, l.widgetShown);
  }

  Future<void> _trash(WalletItem item) async {
    final l = context.l10n;
    final ok = await confirm(
      context,
      title: l.trashQuestion(itemName(context, item)),
      body: l.trashBody,
      action: l.moveToTrash,
      destructive: true,
    );
    if (!ok || !mounted) return;
    await ref.read(walletRepositoryProvider).trash(item);
    if (!mounted) return;
    showSnack(context, l.movedToTrash);
    final closed = widget.onClosed;
    if (closed != null) {
      closed();
    } else {
      Navigator.of(context).pop();
    }
  }

  Future<void> _pickCircle(
    WalletItem item,
    List<FamilyCircle> circles,
    WalletFolder? folder,
  ) async {
    final l = context.l10n;
    final picked = await pickFamilyCircle(
      context,
      circles: circles,
      current: item.familyCircle,
      title: l.familyPickTitle,
      body: l.familyPickBody,
      note: folder?.familyCircle == null
          ? null
          : l.familyFolderNote(
              folder!.name,
              circleNameOf(l, circles, folder.familyCircle!),
            ),
    );
    if (picked == null || !mounted) return;
    final circle = picked.isEmpty ? null : picked;
    if (circle == item.familyCircle) return;
    await ref
        .read(walletRepositoryProvider)
        .save(item.copyWith(familyCircle: () => circle));
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final family = widget.family;
    final WalletItem? found;
    if (family != null) {
      // Kept up to date while open; gone when its owner stops showing it.
      final live = ref.watch(familyItemsProvider).value;
      found = live == null
          ? family.item
          : live.where((f) => f.key == family.key).firstOrNull?.item;
    } else {
      final all = ref.watch(allItemsProvider).value ?? const <WalletItem>[];
      found = all.where((i) => i.id == widget.itemId).firstOrNull;
    }
    if (found == null) {
      return Scaffold(
        appBar: AppBar(),
        body: Center(child: Text(l.gone)),
      );
    }
    final item = found;
    if (family != null) return _familyView(context, item, family);
    unawaited(_loadHasCvv(item));
    final circles =
        ref.watch(familyCirclesProvider).value ?? const <FamilyCircle>[];
    final folders = {
      for (final f
          in ref.watch(foldersProvider).value ?? const <WalletFolder>[])
        f.id: f,
    };
    final circle = FamilyShare.circleOf(item, folders);
    final folder = folders[item.folderId];
    final today = ref.watch(todayProvider);
    final settings = ref.watch(walletSettingsProvider);
    final onWidget = settings.widgetDetails && settings.widgetItemId == item.id;
    final canCalendar = item.happensAt != null || item.expiresOn != null;
    final canWidget = item.type == ItemType.loyalty && item.code != null;
    final rows = _detailRows(context, item, withCvv: true);
    return Scaffold(
      appBar: AppBar(
        title: Text(itemName(context, item)),
        actions: [
          IconButton(
            key: const Key('edit-item'),
            tooltip: l.edit,
            icon: const Icon(Icons.edit_outlined),
            onPressed: () async {
              // The form shows every value in full, so it asks first, like
              // showing or copying one does.
              if ((item.hasSecrets ||
                      (item.scansAreSecret && item.scans.isNotEmpty)) &&
                  !await mayReveal(context, ref)) {
                return;
              }
              if (!context.mounted) return;
              await Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => EditItemPage(type: item.type, item: item),
                ),
              );
              // A security code may have been added or removed there.
              if (mounted) setState(() => _hasCvv = null);
            },
          ),
          PopupMenuButton<String>(
            key: const Key('item-menu'),
            onSelected: (v) {
              switch (v) {
                case 'pin':
                  ref
                      .read(walletRepositoryProvider)
                      .save(item.copyWith(pinned: !item.pinned));
                case 'folder':
                  _moveToFolder(item);
                case 'calendar':
                  _addToCalendar(item);
                case 'widget':
                  _toggleWidget(item, onWidget);
                case 'family':
                  _pickCircle(item, circles, folder);
                case 'trash':
                  _trash(item);
              }
            },
            itemBuilder: (_) => [
              PopupMenuItem(
                value: 'pin',
                child: Text(item.pinned ? l.unpin : l.pin),
              ),
              PopupMenuItem(value: 'folder', child: Text(l.moveToFolder)),
              if (canCalendar)
                PopupMenuItem(
                  key: const Key('menu-calendar'),
                  value: 'calendar',
                  child: Text(l.addToCalendar),
                ),
              if (canWidget)
                PopupMenuItem(
                  key: const Key('menu-widget'),
                  value: 'widget',
                  child: Text(onWidget ? l.widgetRemove : l.widgetShow),
                ),
              PopupMenuItem(
                key: const Key('menu-family'),
                value: 'family',
                child: Text(l.familyShare),
              ),
              PopupMenuItem(
                key: const Key('menu-trash'),
                value: 'trash',
                child: Text(l.moveToTrash),
              ),
            ],
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 24),
        children: [
          if (item.type == ItemType.payment)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
              child: CardFace(item: item),
            ),
          if (item.code != null) _code(context, item),
          if (circle != null)
            ListTile(
              key: const Key('family-row'),
              leading: const Icon(Icons.family_restroom_outlined),
              title: Text(l.familyShownIn(circleNameOf(l, circles, circle))),
              subtitle: Text(
                item.familyCircle == null && folder != null
                    ? l.familyThroughFolder(folder.name)
                    : l.familyShownHint,
              ),
              onTap: () => _pickCircle(item, circles, folder),
            ),
          if (item.expiryAt(today) == ExpiryStatus.soon ||
              item.expiryAt(today) == ExpiryStatus.expired)
            Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(16, 8, 16, 0),
              child: Align(
                alignment: AlignmentDirectional.centerStart,
                child: ExpiryBadge(item: item, today: today),
              ),
            ),
          ...rows,
          if (item.scans.isNotEmpty) _scans(context, item),
          if (item.note.isNotEmpty)
            ListTile(title: Text(l.note), subtitle: SelectableText(item.note)),
          if (rows.isEmpty &&
              item.note.isEmpty &&
              item.scans.isEmpty &&
              item.code == null)
            Padding(
              padding: const EdgeInsets.all(24),
              child: Text(l.noDetails, textAlign: TextAlign.center),
            ),
        ],
      ),
    );
  }

  List<Widget> _detailRows(
    BuildContext context,
    WalletItem item, {
    required bool withCvv,
  }) {
    final rows = <Widget>[];
    for (final f in item.type.fields) {
      final raw = item.field(f);
      if (raw.isEmpty) continue;
      rows.add(_row(context, item, f));
      if (withCvv && f == WalletField.cardExpiry) rows.add(_cvvRow(item));
    }
    if (withCvv &&
        item.type == ItemType.payment &&
        item.field(WalletField.cardExpiry).isEmpty) {
      rows.add(_cvvRow(item));
    }
    for (var i = 0; i < item.custom.length; i++) {
      rows.add(_customRow(item.custom[i], i));
    }
    return rows;
  }

  /// Another member's item: read-only, who shows it, no security code
  /// (it never leaves its owner's phone).
  Widget _familyView(BuildContext context, WalletItem item, FamilyItem from) {
    final l = context.l10n;
    final today = ref.watch(todayProvider);
    final name = from.ownerName.isEmpty ? l.familySomeone : from.ownerName;
    final circle = from.circleName.isEmpty
        ? l.familyCircleUnnamed
        : from.circleName;
    return Scaffold(
      appBar: AppBar(title: Text(itemName(context, item))),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 24),
        children: [
          ListTile(
            key: const Key('family-from'),
            leading: const Icon(Icons.family_restroom_outlined),
            title: Text(l.familySharedBy(name, circle)),
            subtitle: Text(l.familyReadOnly(name)),
          ),
          if (item.type == ItemType.payment)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
              child: CardFace(item: item),
            ),
          if (item.code != null) _code(context, item),
          if (item.expiryAt(today) == ExpiryStatus.soon ||
              item.expiryAt(today) == ExpiryStatus.expired)
            Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(16, 8, 16, 0),
              child: Align(
                alignment: AlignmentDirectional.centerStart,
                child: ExpiryBadge(item: item, today: today),
              ),
            ),
          ..._detailRows(context, item, withCvv: false),
          if (item.note.isNotEmpty)
            ListTile(title: Text(l.note), subtitle: SelectableText(item.note)),
        ],
      ),
    );
  }

  Widget _row(BuildContext context, WalletItem item, WalletField f) {
    final l = context.l10n;
    final value = showValue(context, item, f);
    final raw = item.field(f);
    if (!f.secret) {
      return ListTile(
        key: Key('row-${f.name}'),
        title: Text(fieldLabel(l, f)),
        subtitle: Text(value, key: Key('value-${f.name}')),
        trailing: f.input == FieldInput.phone
            ? IconButton(
                tooltip: l.call,
                icon: const Icon(Icons.call_outlined),
                onPressed: () => _call(raw),
              )
            : IconButton(
                tooltip: l.copy,
                icon: const Icon(Icons.copy_outlined),
                onPressed: () => copyDetail(context, ref, raw),
              ),
      );
    }
    final shown = _shown.contains(f.name);
    final masked = f == WalletField.cardNumber
        ? CardNumber.masked(raw)
        : '••••••••';
    final copyValue = f == WalletField.cardNumber
        ? CardNumber.digits(raw)
        : raw;
    return _SecretRow(
      id: f.name,
      label: fieldLabel(l, f),
      text: shown ? value : masked,
      shown: shown,
      onToggle: () => _toggle(f.name),
      onCopy: () => _copySecret(copyValue),
    );
  }

  Widget _cvvRow(WalletItem item) {
    final l = context.l10n;
    if (_hasCvv != true) {
      return ListTile(
        key: const Key('row-cvv'),
        title: Text(l.securityCode),
        subtitle: Text(_hasCvv == null ? '' : l.securityCodeNotHere),
      );
    }
    final shown = _shown.contains('cvv') && _cvv != null;
    return _SecretRow(
      id: 'cvv',
      label: l.securityCode,
      text: shown ? _cvv! : '•••',
      shown: shown,
      hint: l.securityCodeOnlyHere,
      onToggle: () => _toggle(
        'cvv',
        load: () async =>
            _cvv = await ref.read(cardCodesProvider).read(item.id),
      ),
      onCopy: () => _copyCvv(item),
    );
  }

  Widget _customRow(CustomField c, int index) {
    final l = context.l10n;
    final label = c.label.isEmpty ? l.field : c.label;
    if (!c.secret) {
      return ListTile(
        key: Key('row-custom-$index'),
        title: Text(label),
        subtitle: Text(c.value),
        trailing: IconButton(
          tooltip: l.copy,
          icon: const Icon(Icons.copy_outlined),
          onPressed: () => copyDetail(context, ref, c.value),
        ),
      );
    }
    final key = 'custom-$index';
    final shown = _shown.contains(key);
    return _SecretRow(
      id: key,
      label: label,
      text: shown ? c.value : '••••••••',
      shown: shown,
      onToggle: () => _toggle(key),
      onCopy: () => _copySecret(c.value),
    );
  }
}

class _SecretRow extends StatelessWidget {
  const _SecretRow({
    required this.id,
    required this.label,
    required this.text,
    required this.shown,
    required this.onToggle,
    required this.onCopy,
    this.hint,
  });

  final String id;
  final String label;
  final String text;
  final bool shown;
  final String? hint;
  final VoidCallback onToggle;
  final VoidCallback onCopy;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return ListTile(
      key: Key('row-$id'),
      title: Text(label),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Numbers read left to right in Hebrew too.
          Directionality(
            textDirection: TextDirection.ltr,
            child: Text(
              text,
              key: Key('value-$id'),
              style: const TextStyle(
                fontFeatures: [FontFeature.tabularFigures()],
              ),
            ),
          ),
          if (hint != null)
            Text(hint!, style: Theme.of(context).textTheme.bodySmall),
        ],
      ),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconButton(
            key: Key('reveal-$id'),
            tooltip: shown ? l.hide : l.reveal,
            icon: Icon(
              shown ? Icons.visibility_off_outlined : Icons.visibility_outlined,
            ),
            onPressed: onToggle,
          ),
          IconButton(
            key: Key('copy-$id'),
            tooltip: l.copy,
            icon: const Icon(Icons.copy_outlined),
            onPressed: onCopy,
          ),
        ],
      ),
    );
  }
}

/// A payment card drawn as a card: network, masked number, expiry and
/// holder. Never shows the full number.
class CardFace extends StatelessWidget {
  const CardFace({super.key, required this.item});

  final WalletItem item;

  @override
  Widget build(BuildContext context) {
    final number = item.field(WalletField.cardNumber);
    final brand = CardBrand.of(number);
    final style = Theme.of(context).textTheme;
    const white = Colors.white;
    return AspectRatio(
      key: const Key('card-face'),
      aspectRatio: 1.586,
      child: Container(
        decoration: BoxDecoration(
          color: brandColour(brand),
          borderRadius: BorderRadius.circular(16),
        ),
        padding: const EdgeInsets.all(20),
        child: Directionality(
          // Cards are printed left to right everywhere.
          textDirection: TextDirection.ltr,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      itemName(context, item),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: style.titleMedium?.copyWith(color: white),
                    ),
                  ),
                  Text(
                    brand.label,
                    style: style.titleMedium?.copyWith(
                      color: white,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
              const Spacer(),
              Text(
                CardNumber.masked(number),
                key: const Key('card-face-number'),
                style: style.headlineSmall?.copyWith(
                  color: white,
                  letterSpacing: 2,
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      item.field(WalletField.cardholder).toUpperCase(),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: style.bodyMedium?.copyWith(color: white),
                    ),
                  ),
                  Text(
                    item.field(WalletField.cardExpiry),
                    style: style.bodyMedium?.copyWith(color: white),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
