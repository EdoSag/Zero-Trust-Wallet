import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/wallet_store.dart';
import '../l10n/l10n.dart';
import '../model/wallet_item.dart';
import 'common.dart';

/// Asks for a folder's name: a new one, or [rename] to change. Null when
/// cancelled. A name another folder already has is refused.
Future<String?> askFolderName(
  BuildContext context, {
  required List<WalletFolder> folders,
  WalletFolder? rename,
}) => showDialog<String>(
  context: context,
  builder: (_) => _FolderNameDialog(folders: folders, rename: rename),
);

class _FolderNameDialog extends StatefulWidget {
  const _FolderNameDialog({required this.folders, this.rename});

  final List<WalletFolder> folders;
  final WalletFolder? rename;

  @override
  State<_FolderNameDialog> createState() => _FolderNameDialogState();
}

class _FolderNameDialogState extends State<_FolderNameDialog> {
  late final _name = TextEditingController(text: widget.rename?.name);
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  void _done() {
    final name = _name.text.trim();
    if (name.isEmpty) return;
    final taken = widget.folders.any(
      (f) =>
          f.id != widget.rename?.id &&
          f.name.toLowerCase() == name.toLowerCase(),
    );
    if (taken) {
      setState(() => _error = context.l10n.folderNameTaken);
      return;
    }
    Navigator.pop(context, name);
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return AlertDialog(
      title: Text(widget.rename == null ? l.newFolder : l.renameFolder),
      content: TextField(
        key: const Key('folder-name'),
        controller: _name,
        autofocus: true,
        maxLength: 40,
        textCapitalization: TextCapitalization.sentences,
        decoration: InputDecoration(labelText: l.folderName, errorText: _error),
        onChanged: (_) {
          if (_error != null) setState(() => _error = null);
        },
        onSubmitted: (_) => _done(),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(l.cancel),
        ),
        TextButton(
          key: const Key('folder-name-ok'),
          onPressed: _done,
          child: Text(l.save),
        ),
      ],
    );
  }
}

/// The folders: add, rename and delete. Deleting a folder keeps what is
/// in it.
class FoldersPage extends ConsumerWidget {
  const FoldersPage({super.key});

  Future<void> _add(
    BuildContext context,
    WidgetRef ref,
    List<WalletFolder> folders,
  ) async {
    final name = await askFolderName(context, folders: folders);
    if (name == null) return;
    await ref.read(walletRepositoryProvider).addFolder(name);
  }

  Future<void> _rename(
    BuildContext context,
    WidgetRef ref,
    List<WalletFolder> folders,
    WalletFolder folder,
  ) async {
    final name = await askFolderName(context, folders: folders, rename: folder);
    if (name == null || name == folder.name) return;
    await ref
        .read(walletRepositoryProvider)
        .saveFolder(folder.copyWith(name: name));
  }

  Future<void> _delete(
    BuildContext context,
    WidgetRef ref,
    WalletFolder folder,
  ) async {
    final l = context.l10n;
    final ok = await confirm(
      context,
      title: l.deleteFolderTitle(folder.name),
      body: l.deleteFolderBody,
      action: l.deleteFolder,
      destructive: true,
    );
    if (!ok) return;
    await ref.read(walletRepositoryProvider).deleteFolder(folder.id);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final folders = ref.watch(foldersProvider).value ?? const <WalletFolder>[];
    final items = ref.watch(itemsProvider).value ?? const <WalletItem>[];
    int count(WalletFolder f) => items.where((i) => i.folderId == f.id).length;

    return Scaffold(
      appBar: AppBar(title: Text(l.folders)),
      body: folders.isEmpty
          ? Center(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(32, 32, 32, 112),
                child: Text(l.foldersEmpty, textAlign: TextAlign.center),
              ),
            )
          : ListView(
              padding: const EdgeInsets.only(bottom: 96),
              children: [
                for (final f in folders)
                  ListTile(
                    key: Key('folder-row-${f.id}'),
                    leading: const Icon(Icons.folder_outlined),
                    title: Text(
                      f.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    subtitle: Text(l.folderItems(count(f))),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          key: Key('folder-rename-${f.id}'),
                          tooltip: l.renameFolder,
                          icon: const Icon(Icons.edit_outlined),
                          onPressed: () => _rename(context, ref, folders, f),
                        ),
                        IconButton(
                          key: Key('folder-delete-${f.id}'),
                          tooltip: l.deleteFolder,
                          icon: const Icon(Icons.delete_outline),
                          onPressed: () => _delete(context, ref, f),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
      floatingActionButton: FloatingActionButton.extended(
        key: const Key('add-folder'),
        icon: const Icon(Icons.add),
        label: Text(l.newFolder),
        onPressed: () => _add(context, ref, folders),
      ),
    );
  }
}
