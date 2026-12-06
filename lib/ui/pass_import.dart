import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/wallet_store.dart';
import '../l10n/l10n.dart';
import '../model/pkpass.dart';
import '../platform/files.dart';
import 'common.dart';
import 'edit_item_page.dart';

/// Imports an Apple Wallet pass: [bytes] when the pass was opened or
/// shared with the app, otherwise one picked from the phone's files. The
/// pass opens in the form, filled in, for the person to check and save;
/// nothing is saved before that.
Future<void> importPass(
  BuildContext context,
  WidgetRef ref, {
  Uint8List? bytes,
  String? folderId,
}) async {
  final l = context.l10n;
  final language = Localizations.localeOf(context).languageCode;
  var data = bytes;
  if (data == null) {
    final picked = await ref.read(filesProvider).pick();
    if (picked == null || !context.mounted) return;
    data = picked.$2;
  }
  final item = PkPass.read(
    data,
    id: WalletRepository.newId(),
    // Hebrew is "he" in Flutter, "he" or "iw" in passes.
    language: language,
  );
  if (!context.mounted) return;
  if (item == null) {
    showSnack(context, l.passNotReadable);
    return;
  }
  await Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) =>
          EditItemPage(type: item.type, draft: item, folderId: folderId),
    ),
  );
}
