import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:zt_keyboard_pick/zt_keyboard_pick.dart';

import '../data/card_codes.dart';
import '../data/wallet_store.dart';
import '../l10n/l10n.dart';
import '../model/card_fill.dart';
import '../model/card_number.dart';
import '../model/wallet_item.dart';
import 'common.dart';

/// WL4: ZT Keyboard or ZT Browser opened the wallet to pick a card detail.
/// Called once the wallet is unlocked: when this screen was opened for a
/// pick (the Android side, `ZtKeyboardPick.onCreate` in MainActivity,
/// already checked that the asking app is signed with this app's own key),
/// opens [WalletPickPage] and hands back what the person tapped, or nothing
/// when they go back. Returns whether there was a pick.
Future<bool> takeWalletKeyboardPick(BuildContext context) => ztTakeKeyboardPick(
  context,
  (request) => WalletPickPage(request: request),
);

/// The pick page: the shared `ZtPickPage` with the wallet's items and
/// words. What the person taps, after the fingerprint or password, is the
/// only thing handed back; leaving answers nothing.
///
/// - No category (the keyboard's insert key): any item, then one of its
///   details on the item's own page.
/// - A card request with one detail (the keyboard's card chip): payment
///   cards only; that detail of the tapped card.
/// - "Fill card" (ZT Browser): payment cards only; the number, and every
///   detail by `CARD_*` key.
class WalletPickPage extends ConsumerStatefulWidget {
  const WalletPickPage({super.key, required this.request});

  final ZtPickRequest request;

  @override
  ConsumerState<WalletPickPage> createState() => _WalletPickPageState();
}

class _WalletPickPageState extends ConsumerState<WalletPickPage> {
  Future<String?> _cvv(WalletItem card) =>
      ref.read(cardCodesProvider).read(card.id);

  Future<ZtPickAnswer?> _pickCard(WalletItem card) async {
    final request = widget.request;
    final field = request.cardField!;
    if (!await mayReveal(context, ref) || !mounted) return null;
    final needsCvv = field == 'cvv' || request.fillAll;
    final cvv = needsCvv ? await _cvv(card) : null;
    if (!mounted) return null;
    if (request.fillAll) {
      final all = CardFill.allOf(card, cvv: cvv);
      final number = all['NUMBER'];
      if (number == null) {
        showSnack(context, context.l10n.pickMissing);
        return null;
      }
      return ZtPickAnswer(number, card: all);
    }
    final value = CardFill.detail(card, field, cvv: cvv);
    if (value == null) {
      showSnack(context, context.l10n.pickMissing);
      return null;
    }
    return ZtPickAnswer(value);
  }

  Future<ZtPickAnswer?> _pickItem(WalletItem item) async {
    final picked = await Navigator.of(
      context,
    ).push<String>(MaterialPageRoute(builder: (_) => _ItemDetails(item: item)));
    return picked == null ? null : ZtPickAnswer(picked);
  }

  String _detailName(AppL10n l, String field) => switch (field) {
    'number' => fieldLabel(l, WalletField.cardNumber),
    'cvv' => l.securityCode,
    'name' => fieldLabel(l, WalletField.cardholder),
    _ => fieldLabel(l, WalletField.cardExpiry),
  };

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final request = widget.request;
    final all = ref.watch(itemsProvider).value ?? const <WalletItem>[];
    final items = [
      for (final i in all)
        if (!request.forCard || i.type == ItemType.payment) i,
    ];
    final hint = request.fillAll
        ? l.pickFillHint
        : request.forCard
        ? l.pickCardHint(_detailName(l, request.cardField!))
        : l.pickHint;
    final today = ref.watch(todayProvider);
    return ZtPickPage(
      title: request.fillAll ? l.pickFillTitle : l.pickTitle,
      hint: hint,
      emptyText: (_) => request.forCard ? l.pickNoCards : l.pickNothing,
      sections: (_) => [
        ZtPickSection(
          entries: [
            for (final item in items)
              ZtPickEntry(
                key: Key('pick-${item.id}'),
                leading: TypeBadge(item.type),
                title: itemName(context, item),
                subtitle: itemSubtitle(context, item),
                trailing: ExpiryBadge(item: item, today: today),
                onPick: (_) =>
                    request.forCard ? _pickCard(item) : _pickItem(item),
              ),
          ],
        ),
      ],
    );
  }
}

/// The details of one item to pick from for the keyboard. Secrets stay
/// masked here and ask for the fingerprint or password when tapped.
class _ItemDetails extends ConsumerStatefulWidget {
  const _ItemDetails({required this.item});

  final WalletItem item;

  @override
  ConsumerState<_ItemDetails> createState() => _ItemDetailsState();
}

class _ItemDetailsState extends ConsumerState<_ItemDetails> {
  bool? _hasCvv;

  @override
  void initState() {
    super.initState();
    if (widget.item.type == ItemType.payment) {
      ref.read(cardCodesProvider).has(widget.item.id).then((has) {
        if (mounted) setState(() => _hasCvv = has);
      });
    }
  }

  Future<void> _pick(String value, {required bool secret}) async {
    if (secret && !await mayReveal(context, ref)) return;
    if (mounted) Navigator.of(context).pop(value);
  }

  Future<void> _pickCvv() async {
    if (!await mayReveal(context, ref) || !mounted) return;
    final code = await ref.read(cardCodesProvider).read(widget.item.id);
    if (code != null && mounted) Navigator.of(context).pop(code);
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final item = widget.item;
    final rows = <Widget>[];
    for (final f in item.type.fields) {
      final raw = item.field(f);
      if (raw.isEmpty) continue;
      final value = f == WalletField.cardNumber ? CardNumber.digits(raw) : raw;
      rows.add(
        ListTile(
          key: Key('pick-field-${f.name}'),
          title: Text(fieldLabel(l, f)),
          subtitle: Text(
            f == WalletField.cardNumber
                ? CardNumber.masked(raw)
                : f.secret
                ? '••••••••'
                : showValue(context, item, f),
          ),
          trailing: const Icon(Icons.keyboard_outlined),
          onTap: () => _pick(value, secret: f.secret),
        ),
      );
    }
    if (_hasCvv == true) {
      rows.add(
        ListTile(
          key: const Key('pick-field-cvv'),
          title: Text(l.securityCode),
          subtitle: const Text('•••'),
          trailing: const Icon(Icons.keyboard_outlined),
          onTap: _pickCvv,
        ),
      );
    }
    for (var i = 0; i < item.custom.length; i++) {
      final c = item.custom[i];
      if (c.value.isEmpty) continue;
      rows.add(
        ListTile(
          key: Key('pick-field-custom-$i'),
          title: Text(c.label.isEmpty ? l.field : c.label),
          subtitle: Text(c.secret ? '••••••••' : c.value),
          trailing: const Icon(Icons.keyboard_outlined),
          onTap: () => _pick(c.value, secret: c.secret),
        ),
      );
    }
    if (item.note.isNotEmpty) {
      rows.add(
        ListTile(
          key: const Key('pick-field-note'),
          title: Text(l.note),
          subtitle: Text(
            item.note,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
          trailing: const Icon(Icons.keyboard_outlined),
          onTap: () => _pick(item.note, secret: false),
        ),
      );
    }
    return Scaffold(
      appBar: AppBar(title: Text(itemName(context, item))),
      body: rows.isEmpty
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(l.pickNoDetails, textAlign: TextAlign.center),
              ),
            )
          : ListView(children: rows),
    );
  }
}
