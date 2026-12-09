import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/wallet_importer.dart';
import '../l10n/l10n.dart';
import '../model/wallet_import.dart';
import '../platform/files.dart';
import 'common.dart';

/// WL5 "Import cards": a Proton Pass or Bitwarden export (payment cards
/// only) or a Catima export (loyalty cards), picked from the phone's files.
/// Says what it found and asks before anything is saved.
Future<void> importCards(BuildContext context, WidgetRef ref) async {
  final l = context.l10n;
  final picked = await ref.read(filesProvider).pick();
  if (picked == null || !context.mounted) return;
  final (name, bytes) = picked;
  final result = await _read(context, ref, name, bytes);
  if (result == null || !context.mounted) return;
  if (!await _confirm(context, result) || !context.mounted) return;
  final messenger = ScaffoldMessenger.of(context);
  final navigator = Navigator.of(context, rootNavigator: true);
  showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (ctx) => PopScope(
      canPop: false,
      child: AlertDialog(
        key: const Key('import-working'),
        content: Row(
          children: [
            const SizedBox.square(
              dimension: 24,
              child: CircularProgressIndicator(strokeWidth: 3),
            ),
            const SizedBox(width: 16),
            Expanded(child: Text(l.importWorking)),
          ],
        ),
      ),
    ),
  );
  String message;
  try {
    final saved = await ref.read(walletImporterProvider).save(result);
    message = [
      l.importDone(saved.added),
      if (saved.skipped > 0 && saved.added > 0) l.importSkipped(saved.skipped),
    ].join(' ');
  } on Object {
    message = l.importFailed;
  }
  navigator.pop();
  messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(content: Text(message), duration: const Duration(seconds: 6)),
    );
}

Future<ImportResult?> _read(
  BuildContext context,
  WidgetRef ref,
  String name,
  Uint8List bytes,
) async {
  final l = context.l10n;
  String? password;
  while (true) {
    try {
      return await ref.read(importReaderProvider)(
        name,
        bytes,
        password: password,
        balanceLabel: l.balance,
        validFromLabel: l.fieldValidFrom,
      );
    } on ImportFailed catch (e) {
      if (!context.mounted) return null;
      switch (e.problem) {
        case ImportProblem.needsPassword || ImportProblem.wrongPassword:
          password = await _askPassword(
            context,
            wrong: e.problem == ImportProblem.wrongPassword,
          );
          if (password == null) return null;
        case ImportProblem.encryptedExport:
          showSnack(context, l.importEncrypted);
          return null;
        case ImportProblem.nothingToImport:
          showSnack(context, l.importNothing);
          return null;
        case ImportProblem.unknown:
          showSnack(context, l.importUnknown);
          return null;
      }
    }
  }
}

Future<String?> _askPassword(BuildContext context, {required bool wrong}) =>
    showDialog<String>(
      context: context,
      builder: (_) => _PasswordDialog(wrong: wrong),
    );

/// Asks for a Catima export's password. Owns its text field, so the field
/// lives as long as the dialog (closing animation included).
class _PasswordDialog extends StatefulWidget {
  const _PasswordDialog({required this.wrong});
  final bool wrong;

  @override
  State<_PasswordDialog> createState() => _PasswordDialogState();
}

class _PasswordDialogState extends State<_PasswordDialog> {
  final _field = TextEditingController();

  @override
  void dispose() {
    _field.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return AlertDialog(
      title: Text(l.importPasswordTitle),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(widget.wrong ? l.importWrongPassword : l.importPasswordBody),
            const SizedBox(height: 12),
            TextField(
              key: const Key('import-password'),
              controller: _field,
              obscureText: true,
              autofocus: true,
              enableSuggestions: false,
              autocorrect: false,
              decoration: InputDecoration(labelText: l.importPasswordField),
              onSubmitted: (v) => Navigator.pop(context, v),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(l.cancel),
        ),
        TextButton(
          key: const Key('import-password-ok'),
          onPressed: () => Navigator.pop(context, _field.text),
          child: Text(l.ok),
        ),
      ],
    );
  }
}

String _sourceName(ImportSource s) => switch (s) {
  ImportSource.protonPass => 'Proton Pass',
  ImportSource.bitwarden => 'Bitwarden',
  ImportSource.catima => 'Catima',
};

Future<bool> _confirm(BuildContext context, ImportResult result) async {
  final l = context.l10n;
  final ok = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      key: const Key('import-confirm'),
      title: Text(l.importTitle(_sourceName(result.source))),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (result.paymentCards > 0)
              Text(
                l.importPayment(result.paymentCards),
                key: const Key('import-payment'),
                style: Theme.of(ctx).textTheme.titleSmall,
              ),
            if (result.loyaltyCards > 0)
              Text(
                l.importLoyalty(result.loyaltyCards),
                key: const Key('import-loyalty'),
                style: Theme.of(ctx).textTheme.titleSmall,
              ),
            if (result.items.any((i) => i.cvv != null)) ...[
              const SizedBox(height: 12),
              Text(l.importCodesNote),
            ],
            if (result.leftOut > 0) ...[
              const SizedBox(height: 12),
              Text(l.importLeftOut(result.leftOut)),
            ],
            const SizedBox(height: 12),
            Text(l.importDeleteFile),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx, false),
          child: Text(l.cancel),
        ),
        TextButton(
          key: const Key('import-go'),
          onPressed: () => Navigator.pop(ctx, true),
          child: Text(l.importAction),
        ),
      ],
    ),
  );
  return ok ?? false;
}
