import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/card_codes.dart';
import '../data/wallet_store.dart';
import '../l10n/l10n.dart';
import '../model/card_number.dart';
import '../model/wallet_item.dart';
import 'common.dart';

/// Adds a card or document of [type], or edits [item].
class EditItemPage extends ConsumerStatefulWidget {
  const EditItemPage({super.key, required this.type, this.item, this.folderId});

  final ItemType type;

  /// Null to add a new one.
  final WalletItem? item;

  /// The folder a new item goes in (the one picked in the list).
  final String? folderId;

  @override
  ConsumerState<EditItemPage> createState() => _EditItemPageState();
}

class _CustomDraft {
  _CustomDraft(CustomField? c)
    : label = TextEditingController(text: c?.label ?? ''),
      value = TextEditingController(text: c?.value ?? ''),
      secret = c?.secret ?? false;

  final TextEditingController label;
  final TextEditingController value;
  bool secret;

  void dispose() {
    label.dispose();
    value.dispose();
  }
}

class _EditItemPageState extends ConsumerState<EditItemPage> {
  final _form = GlobalKey<FormState>();
  late final _title = TextEditingController(text: widget.item?.title ?? '');
  late final _note = TextEditingController(text: widget.item?.note ?? '');
  late final _cvv = TextEditingController();
  late final Map<WalletField, TextEditingController> _fields = {
    for (final f in widget.type.fields)
      if (f.input != FieldInput.choice)
        f: TextEditingController(text: widget.item?.field(f) ?? ''),
  };
  late final Map<WalletField, String?> _choices = {
    for (final f in widget.type.fields)
      if (f.input == FieldInput.choice)
        f: (widget.item?.field(f) ?? '').isEmpty ? null : widget.item!.field(f),
  };
  late final List<_CustomDraft> _custom = [
    for (final c in widget.item?.custom ?? const <CustomField>[])
      _CustomDraft(c),
  ];
  late String? _folderId = widget.item?.folderId ?? widget.folderId;
  bool _hasCvv = false;
  bool _forgetCvv = false;
  bool _saving = false;
  bool _numberLooksWrong = false;

  @override
  void initState() {
    super.initState();
    final item = widget.item;
    if (item != null && item.type == ItemType.payment) {
      ref.read(cardCodesProvider).has(item.id).then((has) {
        if (mounted) setState(() => _hasCvv = has);
      });
    }
    _fields[WalletField.cardNumber]?.addListener(_checkNumber);
    if (widget.type == ItemType.custom && _custom.isEmpty) {
      _custom.add(_CustomDraft(null));
    }
  }

  void _checkNumber() {
    final wrong = CardNumber.looksMistyped(
      _fields[WalletField.cardNumber]!.text,
    );
    if (wrong != _numberLooksWrong) setState(() => _numberLooksWrong = wrong);
  }

  @override
  void dispose() {
    _title.dispose();
    _note.dispose();
    _cvv.dispose();
    for (final c in _fields.values) {
      c.dispose();
    }
    for (final c in _custom) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _pickDate(WalletField f) async {
    final controller = _fields[f]!;
    final now = DateTime.now();
    final current = parseDate(controller.text);
    final picked = await showDatePicker(
      context: context,
      initialDate: current ?? now,
      firstDate: DateTime(1900),
      lastDate: DateTime(now.year + 50),
    );
    if (picked != null) setState(() => controller.text = formatDate(picked));
  }

  Future<void> _save() async {
    if (_saving || !(_form.currentState?.validate() ?? false)) return;
    setState(() => _saving = true);
    final repo = ref.read(walletRepositoryProvider);
    final codes = ref.read(cardCodesProvider);
    final fields = <String, String>{};
    for (final e in _fields.entries) {
      var v = e.value.text.trim();
      if (e.key.input == FieldInput.cardNumber) {
        v = CardNumber.digits(v);
      } else if (e.key.input == FieldInput.cardExpiry) {
        v = CardExpiry.parse(v)?.text ?? v;
      }
      if (v.isNotEmpty) fields[e.key.name] = v;
    }
    for (final e in _choices.entries) {
      if (e.value != null) fields[e.key.name] = e.value!;
    }
    final custom = [
      for (final c in _custom)
        if (c.label.text.trim().isNotEmpty || c.value.text.trim().isNotEmpty)
          CustomField(
            label: c.label.text.trim(),
            value: c.value.text.trim(),
            secret: c.secret,
          ),
    ];
    final old = widget.item;
    final item =
        (old ??
                WalletItem(
                  id: WalletRepository.newId(),
                  type: widget.type,
                  createdAt: DateTime.now(),
                ))
            .copyWith(
              title: _title.text.trim(),
              fields: fields,
              custom: custom,
              note: _note.text.trim(),
              folderId: () => _folderId,
            );
    try {
      await repo.save(item);
      if (widget.type == ItemType.payment) {
        if (_cvv.text.trim().isNotEmpty) {
          await codes.write(item.id, _cvv.text);
        } else if (_forgetCvv) {
          await codes.remove(item.id);
        }
      }
      _cvv.clear();
    } on Object {
      if (mounted) {
        setState(() => _saving = false);
        showSnack(context, context.l10n.couldNotSave);
      }
      return;
    }
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final folders = ref.watch(foldersProvider).value ?? const <WalletFolder>[];
    final children = <Widget>[
      TextFormField(
        key: const Key('field-title'),
        controller: _title,
        textCapitalization: TextCapitalization.sentences,
        decoration: InputDecoration(labelText: l.title, hintText: l.titleHint),
      ),
    ];
    for (final f in widget.type.fields) {
      children.add(_field(context, f));
      if (f == WalletField.cardExpiry) children.add(_cvvField(context));
    }
    for (var i = 0; i < _custom.length; i++) {
      children.add(_customField(context, i));
    }
    children.addAll([
      Align(
        alignment: AlignmentDirectional.centerStart,
        child: TextButton.icon(
          key: const Key('add-field'),
          onPressed: () => setState(() => _custom.add(_CustomDraft(null))),
          icon: const Icon(Icons.add),
          label: Text(l.addField),
        ),
      ),
      TextFormField(
        key: const Key('field-note'),
        controller: _note,
        minLines: 2,
        maxLines: 6,
        textCapitalization: TextCapitalization.sentences,
        decoration: InputDecoration(labelText: l.note),
      ),
      if (folders.isNotEmpty)
        DropdownButtonFormField<String?>(
          key: const Key('field-folder'),
          // Long choices ("Boarding pass" in Hebrew) shrink, never overflow.
          isExpanded: true,
          initialValue: folders.any((f) => f.id == _folderId)
              ? _folderId
              : null,
          decoration: InputDecoration(labelText: l.folder),
          items: [
            DropdownMenuItem(value: null, child: Text(l.noFolder)),
            for (final f in folders)
              DropdownMenuItem(value: f.id, child: Text(f.name)),
          ],
          onChanged: (v) => setState(() => _folderId = v),
        ),
    ]);
    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.item == null
              ? l.addType(typeName(l, widget.type))
              : l.editType(typeName(l, widget.type)),
        ),
        actions: [
          TextButton(
            key: const Key('save-item'),
            onPressed: _saving ? null : _save,
            child: Text(l.save),
          ),
        ],
      ),
      body: Form(
        key: _form,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
          children: [
            for (final c in children)
              Padding(padding: const EdgeInsets.only(bottom: 12), child: c),
          ],
        ),
      ),
    );
  }

  Widget _field(BuildContext context, WalletField f) {
    final l = context.l10n;
    final label = fieldLabel(l, f);
    if (f.input == FieldInput.choice) {
      return DropdownButtonFormField<String?>(
        key: Key('field-${f.name}'),
        // Long choices ("Boarding pass" in Hebrew) shrink, never overflow.
        isExpanded: true,
        initialValue: _choices[f],
        decoration: InputDecoration(labelText: label),
        items: [
          for (final v in f.choices)
            DropdownMenuItem(value: v, child: Text(choiceLabel(l, v))),
        ],
        onChanged: (v) => setState(() => _choices[f] = v),
      );
    }
    final controller = _fields[f]!;
    if (f.input == FieldInput.date) {
      return TextFormField(
        key: Key('field-${f.name}'),
        controller: controller,
        readOnly: true,
        onTap: () => _pickDate(f),
        decoration: InputDecoration(
          labelText: label,
          hintText: l.pickDate,
          suffixIcon: controller.text.isEmpty
              ? const Icon(Icons.event_outlined)
              : IconButton(
                  tooltip: l.clear,
                  icon: const Icon(Icons.close),
                  onPressed: () => setState(controller.clear),
                ),
        ),
      );
    }
    final numeric =
        f.input == FieldInput.cardNumber || f.input == FieldInput.number;
    return TextFormField(
      key: Key('field-${f.name}'),
      controller: controller,
      minLines: f.multiline ? 2 : 1,
      maxLines: f.multiline ? 4 : 1,
      // Secret numbers never go to the keyboard's suggestions or memory.
      enableSuggestions: !f.secret,
      autocorrect: !f.secret,
      keyboardType: switch (f.input) {
        FieldInput.cardNumber || FieldInput.number => TextInputType.number,
        FieldInput.cardExpiry => TextInputType.datetime,
        FieldInput.phone => TextInputType.phone,
        _ => f.multiline ? TextInputType.multiline : TextInputType.text,
      },
      inputFormatters: [
        if (numeric) FilteringTextInputFormatter.allow(RegExp(r'[\d ]')),
      ],
      textCapitalization: f.input == FieldInput.text
          ? TextCapitalization.words
          : TextCapitalization.none,
      decoration: InputDecoration(
        labelText: label,
        hintText: f.input == FieldInput.cardExpiry ? l.cardExpiryHint : null,
        helperText: f == WalletField.cardNumber && _numberLooksWrong
            ? l.cardNumberLooksWrong
            : null,
      ),
      validator: (v) {
        if (f.input == FieldInput.cardExpiry &&
            (v ?? '').trim().isNotEmpty &&
            CardExpiry.parse(v!) == null) {
          return l.cardExpiryInvalid;
        }
        return null;
      },
    );
  }

  Widget _cvvField(BuildContext context) {
    final l = context.l10n;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TextFormField(
          key: const Key('field-cvv'),
          controller: _cvv,
          obscureText: true,
          enableSuggestions: false,
          autocorrect: false,
          keyboardType: TextInputType.number,
          inputFormatters: [
            FilteringTextInputFormatter.digitsOnly,
            LengthLimitingTextInputFormatter(4),
          ],
          decoration: InputDecoration(
            labelText: l.securityCode,
            helperText: _hasCvv && !_forgetCvv
                ? l.securityCodeSavedHere
                : l.securityCodeOnlyHere,
            helperMaxLines: 3,
          ),
        ),
        if (_hasCvv && !_forgetCvv)
          TextButton(
            key: const Key('forget-cvv'),
            onPressed: () => setState(() => _forgetCvv = true),
            child: Text(l.forgetSecurityCode),
          ),
      ],
    );
  }

  Widget _customField(BuildContext context, int i) {
    final l = context.l10n;
    final c = _custom[i];
    return Card.outlined(
      key: Key('custom-$i'),
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 4, 4, 8),
        child: Column(
          children: [
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    key: Key('custom-label-$i'),
                    controller: c.label,
                    textCapitalization: TextCapitalization.sentences,
                    decoration: InputDecoration(labelText: l.fieldName),
                  ),
                ),
                IconButton(
                  tooltip: l.removeField,
                  icon: const Icon(Icons.delete_outline),
                  onPressed: () =>
                      setState(() => _custom.removeAt(i).dispose()),
                ),
              ],
            ),
            Padding(
              padding: const EdgeInsetsDirectional.only(end: 8),
              child: TextFormField(
                key: Key('custom-value-$i'),
                controller: c.value,
                enableSuggestions: !c.secret,
                autocorrect: !c.secret,
                decoration: InputDecoration(labelText: l.fieldValue),
              ),
            ),
            SwitchListTile(
              key: Key('custom-secret-$i'),
              contentPadding: EdgeInsets.zero,
              title: Text(l.hideValue),
              value: c.secret,
              onChanged: (v) => setState(() => c.secret = v),
            ),
          ],
        ),
      ),
    );
  }
}
