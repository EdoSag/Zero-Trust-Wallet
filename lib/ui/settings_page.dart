import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:zero_trust_core/zero_trust_core.dart';

import '../app/wallet_settings.dart';
import '../data/wallet_store.dart';
import '../l10n/l10n.dart';
import 'folders_page.dart';
import 'trash_page.dart';

/// The shared Zero-Trust settings screen, with the Wallet's own rows.
class WalletSettingsPage extends ConsumerWidget {
  const WalletSettingsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return ZtSettingsPage(
      showSyncStatus: true,
      onSignedOut: () => Navigator.of(context).popUntil((r) => r.isFirst),
      onOpenUrl: (url) => launchUrl(url, mode: LaunchMode.externalApplication),
      privacyPolicyUrl: Uri.parse('https://zerotrust.bz/privacy'),
      termsUrl: Uri.parse('https://zerotrust.bz/terms'),
      supportUrl: Uri.parse('https://zerotrust.bz/support'),
      // "Export my data": every card and document as readable files, after
      // a warning and the fingerprint or password. Security codes are not
      // in it: they never leave this phone.
      onDataExported: (file, _) => ref
          .read(vaultControllerProvider.notifier)
          .whileShowingSystemUi(
            () => SharePlus.instance.share(
              ShareParams(files: [XFile(file.path)]),
            ),
          ),
      appSection: const [WalletSettingsRows()],
    );
  }
}

/// The Wallet's own rows: clear the clipboard, folders, trash.
class WalletSettingsRows extends ConsumerWidget {
  const WalletSettingsRows({super.key});

  Future<void> _pickClipboard(BuildContext context, WidgetRef ref) async {
    final l = context.l10n;
    final current = ref.read(walletSettingsProvider).clipboardSeconds;
    final picked = await showDialog<int>(
      context: context,
      builder: (ctx) => SimpleDialog(
        title: Text(l.clearClipboard),
        children: [
          for (final s in WalletSettings.clipboardChoices)
            ListTile(
              key: Key('clipboard-$s'),
              leading: Icon(
                s == current
                    ? Icons.radio_button_checked
                    : Icons.radio_button_unchecked,
              ),
              title: Text(s == 0 ? l.never : l.afterSeconds(s)),
              onTap: () => Navigator.pop(ctx, s),
            ),
        ],
      ),
    );
    if (picked != null) {
      await ref
          .read(walletSettingsProvider.notifier)
          .setClipboardSeconds(picked);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final settings = ref.watch(walletSettingsProvider);
    final trashed = ref.watch(trashedItemsProvider).length;
    final folders = ref.watch(foldersProvider).value?.length ?? 0;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        ListTile(
          key: const Key('setting-clipboard'),
          leading: const Icon(Icons.content_paste_off_outlined),
          title: Text(l.clearClipboard),
          subtitle: Text(
            settings.clipboardSeconds == 0
                ? l.never
                : l.afterSeconds(settings.clipboardSeconds),
          ),
          onTap: () => _pickClipboard(context, ref),
        ),
        ListTile(
          key: const Key('setting-folders'),
          leading: const Icon(Icons.folder_outlined),
          title: Text(l.folders),
          subtitle: Text(
            folders == 0 ? l.foldersHint : l.foldersCount(folders),
          ),
          onTap: () => Navigator.of(
            context,
          ).push(MaterialPageRoute<void>(builder: (_) => const FoldersPage())),
        ),
        ListTile(
          key: const Key('setting-trash'),
          leading: const Icon(Icons.delete_outline),
          title: Text(l.trash),
          subtitle: Text(trashed == 0 ? l.trashEmpty : l.trashCount(trashed)),
          onTap: () => Navigator.of(
            context,
          ).push(MaterialPageRoute<void>(builder: (_) => const TrashPage())),
        ),
      ],
    );
  }
}
