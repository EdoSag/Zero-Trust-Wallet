import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:zero_trust_core/zero_trust_core.dart' show AttachmentTooLarge;

import '../data/scan_image.dart';
import '../data/scan_store.dart';
import '../l10n/l10n.dart';
import '../model/wallet_item.dart';
import '../platform/camera.dart';
import '../platform/device_bridge.dart';
import '../platform/files.dart';
import '../platform/text_reader.dart';
import 'common.dart';
import 'crop_page.dart';

/// Whether [bytes] is a PDF file (it starts with `%PDF`).
bool isPdf(Uint8List bytes) =>
    bytes.length >= 4 &&
    bytes[0] == 0x25 &&
    bytes[1] == 0x50 &&
    bytes[2] == 0x44 &&
    bytes[3] == 0x46;

/// What a side or page is called under its thumbnail.
String scanLabel(AppL10n l, List<ItemScan> scans, int index) =>
    switch (scans[index].side) {
      ScanSide.front => l.scanFront,
      ScanSide.back => l.scanBack,
      ScanSide.page => l.scanPage(index + 1),
    };

/// A new scan, and a way to read its text (empty when there is none or
/// this phone cannot read text).
typedef NewScan = ({ItemScan scan, Future<String> Function() readText});

/// Asks where the scan comes from (camera, photos, a file), lets the person
/// crop a photo and stores it encrypted. Null when
/// cancelled or when it could not be kept (a message says why).
Future<NewScan?> addScan(
  BuildContext context,
  WidgetRef ref, {
  required ScanSide side,
  required CropShape shape,
}) async {
  final l = context.l10n;
  final source = await showModalBottomSheet<String>(
    context: context,
    showDragHandle: true,
    builder: (ctx) => SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ListTile(
            key: const Key('scan-camera'),
            leading: const Icon(Icons.photo_camera_outlined),
            title: Text(l.scanTakePhoto),
            onTap: () => Navigator.pop(ctx, 'camera'),
          ),
          ListTile(
            key: const Key('scan-photos'),
            leading: const Icon(Icons.photo_library_outlined),
            title: Text(l.scanChoosePhoto),
            onTap: () => Navigator.pop(ctx, 'photos'),
          ),
          ListTile(
            key: const Key('scan-file'),
            leading: const Icon(Icons.picture_as_pdf_outlined),
            title: Text(l.scanChooseFile),
            subtitle: Text(l.scanChooseFileHint),
            onTap: () => Navigator.pop(ctx, 'file'),
          ),
        ],
      ),
    ),
  );
  if (source == null || !context.mounted) return null;
  final pictures = ref.read(picturesProvider);
  final store = ref.read(scanStoreProvider);
  final reader = ref.read(textReaderProvider);
  final bridge = ref.read(deviceBridgeProvider);
  Uint8List? bytes;
  String? name;
  switch (source) {
    case 'camera':
      bytes = await pictures.takePhoto();
    case 'photos':
      bytes = await pictures.pickPhoto();
    default:
      final picked = await ref.read(filesProvider).pick();
      if (picked != null) (name, bytes) = picked;
  }
  if (bytes == null || !context.mounted) return null;

  try {
    if (isPdf(bytes)) {
      final scan = await store.add(
        bytes,
        mimeType: 'application/pdf',
        side: side,
        name: name,
      );
      final pdf = bytes;
      Future<String> readText() async {
        if (!reader.supported) return '';
        final pages = await bridge.renderPdf(pdf, maxPages: 1);
        return pages.isEmpty ? '' : reader.read(pages.first, page: true);
      }

      return (scan: scan, readText: readText);
    }
    final prepared = await ScanImage.prepare(bytes);
    if (!context.mounted) return null;
    if (prepared == null) {
      showSnack(context, l.scanNotPicture);
      return null;
    }
    final cropped = await Navigator.of(context).push<ScanImage>(
      MaterialPageRoute(
        builder: (_) => CropPage(image: prepared, shape: shape),
      ),
    );
    if (cropped == null) return null;
    final scan = await store.add(
      cropped.bytes,
      mimeType: 'image/jpeg',
      side: side,
    );
    Future<String> readText() async => reader.supported
        ? reader.read(cropped.bytes, page: shape == CropShape.page)
        : '';
    return (scan: scan, readText: readText);
  } on AttachmentTooLarge {
    if (context.mounted) showSnack(context, l.scanTooLarge);
  } on Object {
    if (context.mounted) showSnack(context, l.scanCouldNotKeep);
  }
  return null;
}

/// Shows what was read off a scan and lets the person tick what to fill
/// in. Returns the ticked values (empty when cancelled).
Future<Map<WalletField, String>> pickFoundValues(
  BuildContext context,
  Map<WalletField, String> found,
) async {
  final picked = await showModalBottomSheet<Map<WalletField, String>>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    builder: (_) => _FoundSheet(found: found),
  );
  return picked ?? const {};
}

class _FoundSheet extends StatefulWidget {
  const _FoundSheet({required this.found});
  final Map<WalletField, String> found;

  @override
  State<_FoundSheet> createState() => _FoundSheetState();
}

class _FoundSheetState extends State<_FoundSheet> {
  late final _ticked = {...widget.found.keys};

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 0, 24, 4),
            child: Text(
              l.foundTitle,
              style: Theme.of(context).textTheme.titleLarge,
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 0, 24, 8),
            child: Text(l.foundBody),
          ),
          Flexible(
            child: ListView(
              shrinkWrap: true,
              children: [
                for (final e in widget.found.entries)
                  CheckboxListTile(
                    key: Key('found-${e.key.name}'),
                    value: _ticked.contains(e.key),
                    title: Text(fieldLabel(l, e.key)),
                    subtitle: Directionality(
                      textDirection: TextDirection.ltr,
                      child: Text(
                        e.key.input == FieldInput.choice
                            ? choiceLabel(l, e.value)
                            : e.value,
                        textAlign:
                            Directionality.of(context) == TextDirection.rtl
                            ? TextAlign.right
                            : TextAlign.left,
                      ),
                    ),
                    onChanged: (v) => setState(
                      () => v == true
                          ? _ticked.add(e.key)
                          : _ticked.remove(e.key),
                    ),
                  ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
            child: Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Navigator.pop(context),
                    child: Text(l.foundSkip),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: FilledButton(
                    key: const Key('found-fill'),
                    onPressed: () => Navigator.pop(context, {
                      for (final e in widget.found.entries)
                        if (_ticked.contains(e.key)) e.key: e.value,
                    }),
                    child: Text(l.foundFill),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// A scan's small tile: the picture itself, or an icon for a PDF and for
/// scans that stay covered until the owner confirms ([covered]).
class ScanThumb extends ConsumerWidget {
  const ScanThumb({
    super.key,
    required this.scan,
    required this.label,
    this.covered = false,
    this.onTap,
    this.onRemove,
  });

  final ItemScan scan;
  final String label;
  final bool covered;
  final VoidCallback? onTap;
  final VoidCallback? onRemove;

  static const size = Size(112, 76);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final scheme = Theme.of(context).colorScheme;
    Widget icon(IconData i) => ColoredBox(
      color: scheme.surfaceContainerHighest,
      child: Center(child: Icon(i, color: scheme.onSurfaceVariant)),
    );
    final Widget picture;
    if (scan.isPdf) {
      picture = icon(Icons.picture_as_pdf_outlined);
    } else if (covered) {
      picture = icon(Icons.lock_outline);
    } else {
      picture = ref
          .watch(scanBytesProvider(scan))
          .when(
            data: (b) => Image.memory(b, fit: BoxFit.cover, cacheWidth: 300),
            loading: () => icon(Icons.image_outlined),
            error: (_, _) => icon(Icons.broken_image_outlined),
          );
    }
    return SizedBox(
      width: size.width,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Stack(
            children: [
              Material(
                clipBehavior: Clip.antiAlias,
                borderRadius: BorderRadius.circular(8),
                child: InkWell(
                  onTap: onTap,
                  child: SizedBox.fromSize(size: size, child: picture),
                ),
              ),
              if (onRemove != null)
                PositionedDirectional(
                  top: 0,
                  end: 0,
                  child: IconButton.filledTonal(
                    visualDensity: VisualDensity.compact,
                    iconSize: 16,
                    tooltip: context.l10n.scanRemove,
                    icon: const Icon(Icons.close),
                    onPressed: onRemove,
                  ),
                ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ),
        ],
      ),
    );
  }
}

/// The scans of an item, full screen, one at a time: zoom with two
/// fingers, swipe to the next. A PDF shows its pages one under another.
class ScanViewerPage extends ConsumerStatefulWidget {
  const ScanViewerPage({
    super.key,
    required this.scans,
    required this.title,
    this.initial = 0,
  });

  final List<ItemScan> scans;
  final String title;
  final int initial;

  @override
  ConsumerState<ScanViewerPage> createState() => _ScanViewerPageState();
}

class _ScanViewerPageState extends ConsumerState<ScanViewerPage> {
  late final _pages = PageController(initialPage: widget.initial);
  late int _index = widget.initial;

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  Future<void> _saveCopy() async {
    final l = context.l10n;
    final scan = widget.scans[_index];
    try {
      final bytes = await ref.read(scanStoreProvider).read(scan);
      final ext = scan.isPdf ? 'pdf' : 'jpg';
      final base = widget.title.replaceAll(RegExp(r'[\\/:*?"<>|]'), ' ').trim();
      final saved = await ref
          .read(filesProvider)
          .save(
            name: '${base.isEmpty ? 'scan' : base} ${_index + 1}.$ext',
            mimeType: scan.ref.mimeType ?? 'image/jpeg',
            bytes: bytes,
          );
      if (saved && mounted) showSnack(context, l.scanSaved);
    } on Object {
      if (mounted) showSnack(context, l.scanCouldNotOpen);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return Theme(
      data: ThemeData.dark(useMaterial3: true),
      child: Scaffold(
        backgroundColor: Colors.black,
        appBar: AppBar(
          backgroundColor: Colors.black,
          title: Text(
            widget.scans.length > 1
                ? '${widget.title} (${_index + 1}/${widget.scans.length})'
                : widget.title,
          ),
          actions: [
            IconButton(
              key: const Key('scan-save-copy'),
              tooltip: l.scanSaveCopy,
              icon: const Icon(Icons.download_outlined),
              onPressed: _saveCopy,
            ),
          ],
        ),
        body: PageView.builder(
          controller: _pages,
          itemCount: widget.scans.length,
          onPageChanged: (i) => setState(() => _index = i),
          itemBuilder: (_, i) => _ScanView(scan: widget.scans[i]),
        ),
      ),
    );
  }
}

/// The pages of a PDF scan, drawn on the phone.
final _pdfPagesProvider = FutureProvider.autoDispose
    .family<List<Uint8List>, ItemScan>((ref, scan) async {
      final bytes = await ref.watch(scanBytesProvider(scan).future);
      return ref.read(deviceBridgeProvider).renderPdf(bytes);
    });

class _ScanView extends ConsumerWidget {
  const _ScanView({required this.scan});
  final ItemScan scan;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    Widget failed() => Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Text(l.scanCouldNotOpen, textAlign: TextAlign.center),
      ),
    );
    const loading = Center(child: CircularProgressIndicator());
    if (scan.isPdf) {
      return ref
          .watch(_pdfPagesProvider(scan))
          .when(
            loading: () => loading,
            error: (_, _) => failed(),
            data: (pages) => pages.isEmpty
                ? failed()
                : InteractiveViewer(
                    maxScale: 6,
                    child: ListView(
                      padding: const EdgeInsets.all(8),
                      children: [
                        for (final p in pages)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 8),
                            child: Image.memory(p),
                          ),
                      ],
                    ),
                  ),
          );
    }
    return ref
        .watch(scanBytesProvider(scan))
        .when(
          loading: () => loading,
          error: (_, _) => failed(),
          data: (b) => InteractiveViewer(
            maxScale: 8,
            child: Center(child: Image.memory(b, key: const Key('scan-image'))),
          ),
        );
  }
}
