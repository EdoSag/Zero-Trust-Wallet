import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:zt_qr_scan/zt_qr_scan.dart';

import '../data/card_codes.dart';
import '../data/scan_store.dart';
import '../data/wallet_store.dart';
import '../l10n/l10n.dart';
import '../model/card_number.dart';
import '../model/item_code.dart';
import '../model/scan_reading.dart';
import '../model/wallet_item.dart';
import '../platform/camera.dart';
import 'code_pages.dart';
import 'common.dart';
import 'crop_page.dart';
import 'scan_pages.dart';

/// Adds a card or document of [type], or edits [item].
class EditItemPage extends ConsumerStatefulWidget {
  const EditItemPage({
    super.key,
    required this.type,
    this.item,
    this.folderId,
    this.draft,
  });

  final ItemType type;

  /// Null to add a new one.
  final WalletItem? item;

  /// A new item filled in already (an imported pass), to check and save.
  final WalletItem? draft;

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
  WalletItem? get _source => widget.item ?? widget.draft;
  final _form = GlobalKey<FormState>();
  late final _title = TextEditingController(text: _source?.title ?? '');
  late final _note = TextEditingController(text: _source?.note ?? '');
  late final _cvv = TextEditingController();
  late final Map<WalletField, TextEditingController> _fields = {
    for (final f in widget.type.fields)
      if (f.input != FieldInput.choice)
        f: TextEditingController(text: _source?.field(f) ?? ''),
  };
  late final Map<WalletField, String?> _choices = {
    for (final f in widget.type.fields)
      if (f.input == FieldInput.choice)
        f: (_source?.field(f) ?? '').isEmpty ? null : _source!.field(f),
  };
  late final List<_CustomDraft> _custom = [
    for (final c in _source?.custom ?? const <CustomField>[]) _CustomDraft(c),
  ];
  late String? _folderId = _source?.folderId ?? widget.folderId;
  bool _hasCvv = false;
  bool _forgetCvv = false;
  bool _saving = false;
  bool _numberLooksWrong = false;

  late final List<ItemScan> _scans = [...?_source?.scans];

  /// Scans stored while this form was open: deleted again if it is left
  /// without saving.
  final _added = <ItemScan>[];
  bool _saved = false;

  /// While a save is running: true once it saved, false if it failed. The
  /// form can be left meanwhile; its new scans are only cleaned up if the
  /// save didn't keep them.
  Completer<bool>? _saveDone;
  bool _reading = false;
  late ItemCode? _code = _source?.code;
  late bool _remind = _source?.remind ?? true;

  // Read when the form opens: a ref cannot be used once it has closed.
  late final ScanStore _scanStore;

  @override
  void initState() {
    super.initState();
    _scanStore = ref.read(scanStoreProvider);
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
    if (!_saved && _added.isNotEmpty) {
      final added = [..._added];
      final store = _scanStore;
      final running = _saveDone?.future ?? Future.value(false);
      unawaited(
        running
            .then((saved) => saved ? null : store.deleteAll(added))
            .catchError((Object _) {}),
      );
    }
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

  Future<void> _pickDateTime(WalletField f) async {
    final controller = _fields[f]!;
    final now = DateTime.now();
    final current = parseDateTime(controller.text);
    final day = await showDatePicker(
      context: context,
      initialDate: current ?? now,
      firstDate: DateTime(now.year - 5),
      lastDate: DateTime(now.year + 10),
    );
    if (day == null || !mounted) return;
    final time = await showTimePicker(
      context: context,
      initialTime: current == null
          ? const TimeOfDay(hour: 9, minute: 0)
          : TimeOfDay.fromDateTime(current),
    );
    if (time == null) return;
    setState(
      () => controller.text = formatDateTime(
        DateTime(day.year, day.month, day.day, time.hour, time.minute),
      ),
    );
  }

  /// The id and time of a new item, fixed for the life of this form: when
  /// the item is saved but the security code is not, a second try must
  /// write the same item again, not add a copy of it.
  late final String _newId = WalletRepository.newId();
  late final DateTime _openedAt = DateTime.now();

  Future<void> _save() async {
    if (_saving || !(_form.currentState?.validate() ?? false)) return;
    setState(() => _saving = true);
    final done = _saveDone = Completer<bool>();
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
                widget.draft ??
                WalletItem(id: _newId, type: widget.type, createdAt: _openedAt))
            .copyWith(
              title: _title.text.trim(),
              fields: fields,
              custom: custom,
              note: _note.text.trim(),
              folderId: () => _folderId,
              scans: [..._scans],
              code: () => _canHaveCode ? _code : null,
              remind: _remind,
            );
    try {
      try {
        await repo.save(item);
      } on Object {
        done.complete(false);
        rethrow;
      }
      _saved = true;
      done.complete(true);
      final removed = [
        for (final s in old?.scans ?? const <ItemScan>[])
          if (!_scans.contains(s)) s,
        for (final s in _added)
          if (!_scans.contains(s)) s,
      ];
      if (removed.isNotEmpty) {
        unawaited(_scanStore.deleteAll(removed).catchError((Object _) {}));
      }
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

  bool get _canHaveCode => WalletItem(id: '', type: widget.type).canHaveCode;

  /// The frame a new photo is cropped to: cards for cards, a page for a
  /// passport, a ticket or a policy.
  CropShape get _cropShape => switch (widget.type) {
    ItemType.payment ||
    ItemType.loyalty ||
    ItemType.insurance => CropShape.card,
    ItemType.identity =>
      _choices[WalletField.documentKind] == 'passport'
          ? CropShape.page
          : CropShape.card,
    ItemType.pass || ItemType.custom => CropShape.page,
  };

  ScanSide get _nextSide {
    final cardLike = _cropShape == CropShape.card;
    if (!cardLike) return ScanSide.page;
    if (_scans.isEmpty) return ScanSide.front;
    if (_scans.length == 1) return ScanSide.back;
    return ScanSide.page;
  }

  Future<void> _addScan() async {
    final added = await addScan(
      context,
      ref,
      side: _nextSide,
      shape: _cropShape,
    );
    if (added == null || !mounted) return;
    setState(() {
      _scans.add(added.scan);
      _added.add(added.scan);
      _reading = true;
    });
    var text = '';
    try {
      text = await added.readText();
    } on Object {
      // Nothing read: the scan is kept all the same.
    }
    if (!mounted) return;
    setState(() => _reading = false);
    final found = {
      for (final e in ScanReading.of(text, widget.type).entries)
        if (_current(e.key) != e.value) e.key: e.value,
    };
    if (found.isEmpty) return;
    final picked = await pickFoundValues(context, found);
    if (!mounted || picked.isEmpty) return;
    setState(() {
      for (final e in picked.entries) {
        if (e.key.input == FieldInput.choice) {
          _choices[e.key] = e.value;
        } else {
          _fields[e.key]?.text = e.value;
        }
      }
    });
  }

  /// What the form holds for [f] now, as a scan's value would be written.
  String _current(WalletField f) => switch (f.input) {
    FieldInput.choice => _choices[f] ?? '',
    FieldInput.cardNumber => CardNumber.digits(_fields[f]?.text ?? ''),
    _ => (_fields[f]?.text ?? '').trim(),
  };

  void _openScan(int index) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ScanViewerPage(
          scans: _scans,
          title: _title.text.trim().isEmpty
              ? typeName(context.l10n, widget.type)
              : _title.text.trim(),
          initial: index,
        ),
      ),
    );
  }

  Future<void> _addCode() async {
    final l = context.l10n;
    final how = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              key: const Key('code-scan'),
              leading: const Icon(Icons.qr_code_scanner),
              title: Text(l.scanCode),
              onTap: () => Navigator.pop(ctx, 'scan'),
            ),
            ListTile(
              key: const Key('code-type'),
              leading: const Icon(Icons.keyboard_outlined),
              title: Text(l.typeCode),
              onTap: () => Navigator.pop(ctx, 'type'),
            ),
            ListTile(
              key: const Key('code-picture'),
              leading: const Icon(Icons.image_search_outlined),
              title: Text(l.codeFromPicture),
              subtitle: Text(l.codeFromPictureHint),
              onTap: () => Navigator.pop(ctx, 'picture'),
            ),
          ],
        ),
      ),
    );
    if (how == null || !mounted) return;
    ItemCode? code;
    switch (how) {
      case 'scan':
        code = await Navigator.of(context).push<ItemCode>(
          MaterialPageRoute(builder: (_) => const ScanCodePage()),
        );
      case 'type':
        code = await typeCode(context, current: _code);
      default:
        final bytes = await ref.read(picturesProvider).pickPhoto();
        if (bytes == null || !mounted) return;
        final value = await ztReadQrFromPicture(bytes);
        if (!mounted) return;
        if (value == null || value.isEmpty) {
          showSnack(context, l.codeNotFound);
          return;
        }
        code = ItemCode(value: value, format: CodeFormat.qr);
    }
    if (code == null || !mounted) return;
    final number = _fields[WalletField.memberNumber];
    setState(() {
      _code = code;
      // The number under a membership card's bars is the member number.
      if (number != null &&
          number.text.trim().isEmpty &&
          code!.format.linear &&
          RegExp(r'^\d+$').hasMatch(code.value)) {
        number.text = code.value;
      }
    });
  }

  Widget _scansSection(BuildContext context) {
    final l = context.l10n;
    return Column(
      key: const Key('scans-section'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(l.scans, style: Theme.of(context).textTheme.titleSmall),
        const SizedBox(height: 8),
        if (_scans.isNotEmpty)
          SizedBox(
            height: ScanThumb.size.height + 24,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: _scans.length,
              separatorBuilder: (_, _) => const SizedBox(width: 8),
              itemBuilder: (_, i) => ScanThumb(
                key: Key('scan-$i'),
                scan: _scans[i],
                label: scanLabel(l, _scans, i),
                onTap: () => _openScan(i),
                onRemove: () => setState(() => _scans.removeAt(i)),
              ),
            ),
          ),
        if (_reading)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Row(
              children: [
                const SizedBox.square(
                  dimension: 16,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
                const SizedBox(width: 12),
                Expanded(child: Text(l.scanReading)),
              ],
            ),
          ),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: TextButton.icon(
            key: const Key('add-scan'),
            onPressed: _reading ? null : _addScan,
            icon: const Icon(Icons.document_scanner_outlined),
            label: Text(_scans.isEmpty ? l.addScan : l.addAnotherScan),
          ),
        ),
      ],
    );
  }

  Widget _codeSection(BuildContext context) {
    final l = context.l10n;
    final code = _code;
    if (code == null) {
      return OutlinedButton.icon(
        key: const Key('add-code'),
        onPressed: _addCode,
        icon: const Icon(Icons.qr_code_2),
        label: Text(l.addCode),
      );
    }
    return Card.outlined(
      key: const Key('code-section'),
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          CodeView(code: code),
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    code.format.label,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ),
                TextButton(
                  key: const Key('change-code'),
                  onPressed: _addCode,
                  child: Text(l.changeCode),
                ),
                TextButton(
                  key: const Key('remove-code'),
                  onPressed: () => setState(() => _code = null),
                  child: Text(l.removeCode),
                ),
              ],
            ),
          ),
        ],
      ),
    );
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
      _scansSection(context),
      if (_canHaveCode) _codeSection(context),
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
      if (widget.type.fields.contains(WalletField.expiryDate) ||
          widget.type.fields.contains(WalletField.cardExpiry))
        SwitchListTile(
          key: const Key('field-remind'),
          contentPadding: EdgeInsets.zero,
          secondary: const Icon(Icons.notifications_outlined),
          title: Text(l.remindBeforeExpiry),
          subtitle: Text(l.remindBeforeExpiryHint),
          value: _remind,
          onChanged: (v) => setState(() => _remind = v),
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
      // Keyed by its value, so a value filled in from a scan shows.
      return KeyedSubtree(
        key: ValueKey('choice-${f.name}-${_choices[f]}'),
        child: DropdownButtonFormField<String?>(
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
        ),
      );
    }
    final controller = _fields[f]!;
    if (f.input == FieldInput.date || f.input == FieldInput.dateTime) {
      final dateTime = f.input == FieldInput.dateTime;
      final parsed = dateTime ? parseDateTime(controller.text) : null;
      final input = TextFormField(
        key: Key('field-${f.name}'),
        // The stored form (2027-03-01T14:05) is shown in the reader's
        // language; free text from older items stays as it was typed.
        controller: dateTime ? null : controller,
        initialValue: dateTime
            ? (parsed == null || !controller.text.contains('T')
                  ? controller.text
                  : showDateTime(context, parsed))
            : null,
        readOnly: true,
        onTap: () => dateTime ? _pickDateTime(f) : _pickDate(f),
        decoration: InputDecoration(
          labelText: label,
          hintText: dateTime ? l.pickDateTime : l.pickDate,
          suffixIcon: controller.text.isEmpty
              ? const Icon(Icons.event_outlined)
              : IconButton(
                  tooltip: l.clear,
                  icon: const Icon(Icons.close),
                  onPressed: () => setState(controller.clear),
                ),
        ),
      );
      // Rebuilt when the value changes: a date-time field shows a text of
      // its own, not the controller's.
      return dateTime
          ? KeyedSubtree(key: ValueKey('when-${controller.text}'), child: input)
          : input;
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
