import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:zero_trust_core/zero_trust_core.dart';

import '../app/wallet_settings.dart';
import '../data/wallet_store.dart';
import '../l10n/l10n.dart';
import 'card_import.dart';
import 'common.dart';
import 'folders_page.dart';
import 'trash_page.dart';

/// The shared Zero-Trust settings screen, with the Wallet's own rows.
class WalletSettingsPage extends ConsumerWidget {
  const WalletSettingsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return ZtSettingsPage(
      showSyncStatus: true,
      // Reminders and the home screen card are cleared by AppGate on every
      // sign-out (here or from the unlock screen).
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

/// The Wallet's own rows: reminders, the home screen widget, clear the
/// clipboard, import, folders, trash.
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

  Future<void> _pickDays(BuildContext context, WidgetRef ref) async {
    final l = context.l10n;
    final picked = await showDialog<List<int>>(
      context: context,
      builder: (_) =>
          _DaysDialog(current: ref.read(walletSettingsProvider).reminderDays),
    );
    if (picked != null) {
      await ref.read(walletSettingsProvider.notifier).setReminderDays(picked);
    }
    // Nothing picked is the same as off.
    if (picked != null && picked.isEmpty && context.mounted) {
      await ref.read(walletSettingsProvider.notifier).setReminders(false);
      await ref
          .read(walletSettingsProvider.notifier)
          .setReminderDays(WalletSettings.defaultReminderDays);
      if (context.mounted) showSnack(context, l.settingRemindersOff);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final settings = ref.watch(walletSettingsProvider);
    final controller = ref.read(walletSettingsProvider.notifier);
    final trashed = ref.watch(trashedItemsProvider).length;
    final folders = ref.watch(foldersProvider).value?.length ?? 0;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SwitchListTile(
          key: const Key('setting-reminders'),
          secondary: const Icon(Icons.notifications_outlined),
          title: Text(l.settingReminders),
          subtitle: Text(
            settings.reminders
                ? l.reminderDaysSummary(
                    listDays(context, settings.reminderDays),
                  )
                : l.settingRemindersOff,
          ),
          value: settings.reminders,
          onChanged: controller.setReminders,
        ),
        if (settings.reminders) ...[
          ListTile(
            key: const Key('setting-reminder-days'),
            leading: const SizedBox(width: 24),
            title: Text(l.reminderDaysTitle),
            subtitle: Text(
              l.reminderDaysSummary(listDays(context, settings.reminderDays)),
            ),
            onTap: () => _pickDays(context, ref),
          ),
          SwitchListTile(
            key: const Key('setting-reminder-names'),
            secondary: const SizedBox(width: 24),
            title: Text(l.settingReminderNames),
            subtitle: Text(l.settingReminderNamesHint),
            value: settings.namesInReminders,
            onChanged: controller.setNamesInReminders,
          ),
        ],
        SwitchListTile(
          key: const Key('setting-widget'),
          secondary: const Icon(Icons.widgets_outlined),
          title: Text(l.settingWidget),
          subtitle: Text(l.settingWidgetHint),
          value: settings.widgetDetails,
          onChanged: controller.setWidgetDetails,
        ),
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
          key: const Key('setting-import'),
          leading: const Icon(Icons.download_outlined),
          title: Text(l.settingImport),
          subtitle: Text(l.settingImportHint),
          onTap: () => importCards(context, ref),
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

/// "90, 30 and 7" in the reader's language.
String listDays(BuildContext context, List<int> days) {
  final parts = [for (final d in days) '$d'];
  if (parts.length <= 1) return parts.join();
  final and = Localizations.localeOf(context).languageCode == 'he'
      ? ' ו-'
      : ' and ';
  return '${parts.sublist(0, parts.length - 1).join(', ')}$and${parts.last}';
}

class _DaysDialog extends StatefulWidget {
  const _DaysDialog({required this.current});
  final List<int> current;

  @override
  State<_DaysDialog> createState() => _DaysDialogState();
}

class _DaysDialogState extends State<_DaysDialog> {
  late final _days = {...widget.current};

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return AlertDialog(
      title: Text(l.reminderDaysTitle),
      contentPadding: const EdgeInsets.only(top: 12),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final d in WalletSettings.reminderDayChoices)
              CheckboxListTile(
                key: Key('days-$d'),
                value: _days.contains(d),
                title: Text(l.reminderDaysChoice(d)),
                onChanged: (v) =>
                    setState(() => v == true ? _days.add(d) : _days.remove(d)),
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
          key: const Key('days-save'),
          onPressed: () => Navigator.pop(context, _days.toList()),
          child: Text(l.save),
        ),
      ],
    );
  }
}
