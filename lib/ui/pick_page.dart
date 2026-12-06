import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/card_codes.dart';
import '../data/wallet_store.dart';
import '../l10n/l10n.dart';
import '../model/card_fill.dart';
import '../model/card_number.dart';
import '../model/wallet_item.dart';
import '../platform/device_bridge.dart';
import 'common.dart';

/// WL4: ZT Keyboard or ZT Browser opened the wallet to pick a card detail
/// (the Android side checked it is signed with our key). Shown over the
/// unlocked wallet; what the person taps, after the fingerprint or
/// password, is the only thing handed back. Leaving answers nothing.
class PickPage extends ConsumerStatefulWidget {
  const PickPage({super.key, required this.request});

  final PickRequest request;

  @override
  ConsumerState<PickPage> createState() => _PickPageState();
}

class _PickPageState extends ConsumerState<PickPage> {
  bool _answered = false;

  Future<void> _answer(String? text, {Map<String, String>? card}) async {
    if (_answered) return;
    _answered = true;
    await ref.read(deviceBridgeProvider).finishPick(text, card: card);
    if (mounted) Navigator.of(context).pop();
  }

  Future<String?> _cvv(WalletItem card) =>
      ref.read(cardCodesProvider).read(card.id);

  Future<void> _pickCard(WalletItem card) async {
    final field = widget.request.cardField!;
    if (!await mayReveal(context, ref) || !mounted) return;
    final needsCvv = field == 'cvv' || widget.request.fillAll;
    final cvv = needsCvv ? await _cvv(card) : null;
    if (!mounted) return;
    if (widget.request.fillAll) {
      final all = CardFill.allOf(card, cvv: cvv);
      final number = all['NUMBER'];
      if (number == null) {
        showSnack(context, context.l10n.pickMissing);
        return;
      }
      await _answer(number, card: all);
      return;
    }
    final value = CardFill.detail(card, field, cvv: cvv);
    if (value == null) {
      showSnack(context, context.l10n.pickMissing);
      return;
    }
    await _answer(value);
  }

  Future<void> _pickItem(WalletItem item) async {
    final picked = await Navigator.of(
      context,
    ).push<String>(MaterialPageRoute(builder: (_) => _ItemDetails(item: item)));
    if (picked != null) await _answer(picked);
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
    return PopScope(
      canPop: true,
      onPopInvokedWithResult: (didPop, _) {
        // Leaving without a pick answers "nothing".
        if (didPop && !_answered) {
          _answered = true;
          ref.read(deviceBridgeProvider).finishPick(null);
        }
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(request.fillAll ? l.pickFillTitle : l.pickTitle),
          leading: IconButton(
            key: const Key('pick-close'),
            tooltip: l.cancel,
            icon: const Icon(Icons.close),
            onPressed: () => _answer(null),
          ),
        ),
        body: ListView(
          padding: const EdgeInsets.only(bottom: 24),
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
              child: Text(hint, key: const Key('pick-hint')),
            ),
            if (items.isEmpty)
              Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  request.forCard ? l.pickNoCards : l.pickNothing,
                  key: const Key('pick-empty'),
                  textAlign: TextAlign.center,
                ),
              ),
            for (final item in items)
              ListTile(
                key: Key('pick-${item.id}'),
                leading: TypeBadge(item.type),
                title: Text(
                  itemName(context, item),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                subtitle: Builder(
                  builder: (context) {
                    final s = itemSubtitle(context, item);
                    return s.isEmpty
                        ? const SizedBox.shrink()
                        : Text(s, maxLines: 1, overflow: TextOverflow.ellipsis);
                  },
                ),
                trailing: ExpiryBadge(item: item, today: today),
                onTap: () =>
                    request.forCard ? _pickCard(item) : _pickItem(item),
              ),
          ],
        ),
      ),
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
