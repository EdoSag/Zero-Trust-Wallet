import 'dart:async';

import 'package:barcode_widget/barcode_widget.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:qr_code_scanner_plus/qr_code_scanner_plus.dart' as scanner;

import '../l10n/l10n.dart';
import '../model/item_code.dart';
import '../platform/device_bridge.dart';
import 'common.dart';

/// A card's barcode or QR code, drawn black on white (scanners need the
/// contrast, in dark mode too), with the value under it.
class CodeView extends StatelessWidget {
  const CodeView({super.key, required this.code, this.large = false});

  final ItemCode code;
  final bool large;

  @override
  Widget build(BuildContext context) {
    final square = code.format.square;
    final height = large ? (square ? 280.0 : 140.0) : (square ? 160.0 : 90.0);
    return Container(
      color: Colors.white,
      padding: EdgeInsets.all(large ? 24 : 16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            height: height,
            width: square ? height : double.infinity,
            child: BarcodeWidget(
              barcode: code.format.barcode,
              data: code.value,
              color: Colors.black,
              backgroundColor: Colors.white,
              // The value is shown below, in a size that can be read out.
              drawText: false,
              errorBuilder: (context, _) => Center(
                child: Text(
                  context.l10n.codeCannotDraw,
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Colors.black),
                ),
              ),
            ),
          ),
          const SizedBox(height: 8),
          Directionality(
            textDirection: TextDirection.ltr,
            child: Text(
              code.value,
              key: const Key('code-value'),
              maxLines: square ? 2 : 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Colors.black,
                fontSize: large ? 20 : 14,
                letterSpacing: code.format.linear ? 2 : 0,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// The code alone on a white screen at full brightness, for a till's or a
/// gate's scanner. Brightness goes back when the page closes.
class FullCodePage extends ConsumerStatefulWidget {
  const FullCodePage({super.key, required this.code, required this.title});

  final ItemCode code;
  final String title;

  @override
  ConsumerState<FullCodePage> createState() => _FullCodePageState();
}

class _FullCodePageState extends ConsumerState<FullCodePage> {
  late final DeviceBridge _bridge = ref.read(deviceBridgeProvider);

  @override
  void initState() {
    super.initState();
    unawaited(_bridge.setFullBrightness(true));
  }

  @override
  void dispose() {
    unawaited(_bridge.setFullBrightness(false));
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      key: const Key('full-code'),
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        foregroundColor: Colors.black,
        title: Text(widget.title),
      ),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            child: CodeView(code: widget.code, large: true),
          ),
        ),
      ),
    );
  }
}

/// The format the camera reported, as one the wallet draws.
CodeFormat codeFormatOf(scanner.BarcodeFormat format, String value) {
  final mapped = switch (format) {
    scanner.BarcodeFormat.qrcode => CodeFormat.qr,
    scanner.BarcodeFormat.aztec => CodeFormat.aztec,
    scanner.BarcodeFormat.dataMatrix => CodeFormat.dataMatrix,
    scanner.BarcodeFormat.pdf417 => CodeFormat.pdf417,
    scanner.BarcodeFormat.code128 => CodeFormat.code128,
    scanner.BarcodeFormat.code39 => CodeFormat.code39,
    scanner.BarcodeFormat.code93 => CodeFormat.code93,
    scanner.BarcodeFormat.codabar => CodeFormat.codabar,
    scanner.BarcodeFormat.ean13 => CodeFormat.ean13,
    scanner.BarcodeFormat.ean8 => CodeFormat.ean8,
    scanner.BarcodeFormat.upcA => CodeFormat.upcA,
    scanner.BarcodeFormat.upcE => CodeFormat.upcE,
    scanner.BarcodeFormat.itf => CodeFormat.itf,
    _ => null,
  };
  if (mapped != null && mapped.accepts(value)) return mapped;
  // A format the wallet cannot draw (MaxiCode, GS1 DataBar): Code 128 holds
  // any short text a till reads, QR anything longer.
  return CodeFormat.code128.accepts(value) && value.length <= 40
      ? CodeFormat.code128
      : CodeFormat.qr;
}

/// Scans a barcode or QR code with the camera and pops it as an
/// [ItemCode]. The picture never leaves the phone.
class ScanCodePage extends StatefulWidget {
  const ScanCodePage({super.key});

  @override
  State<ScanCodePage> createState() => _ScanCodePageState();
}

class _ScanCodePageState extends State<ScanCodePage> {
  final _key = GlobalKey(debugLabel: 'code');
  bool _done = false;

  void _scanned(scanner.Barcode b, scanner.QRViewController controller) {
    final value = b.code;
    if (_done || value == null || value.isEmpty || !mounted) return;
    _done = true;
    controller.pauseCamera();
    Navigator.of(
      context,
    ).pop(ItemCode(value: value, format: codeFormatOf(b.format, value)));
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final width = MediaQuery.sizeOf(context).width;
    return Scaffold(
      appBar: AppBar(title: Text(l.scanCode)),
      body: Stack(
        children: [
          scanner.QRView(
            key: _key,
            overlay: scanner.QrScannerOverlayShape(
              borderColor: Theme.of(context).colorScheme.primary,
              borderRadius: 12,
              borderLength: 32,
              borderWidth: 8,
              // Wide enough for a long barcode, tall enough for a QR code.
              cutOutWidth: width * 0.8,
              cutOutHeight: width * 0.55,
            ),
            onPermissionSet: (_, allowed) {
              if (!allowed && mounted) showSnack(context, l.cameraRefused);
            },
            onQRViewCreated: (controller) {
              controller.scannedDataStream.listen(
                (b) => _scanned(b, controller),
              );
            },
          ),
          Positioned(
            left: 24,
            right: 24,
            bottom: 32,
            child: Text(
              l.scanCodeHint,
              textAlign: TextAlign.center,
              style: Theme.of(
                context,
              ).textTheme.bodyMedium?.copyWith(color: Colors.white),
            ),
          ),
        ],
      ),
    );
  }
}

/// Asks for a code's value and format, typed in from the number printed
/// under the bars. Null when cancelled.
Future<ItemCode?> typeCode(BuildContext context, {ItemCode? current}) =>
    showDialog<ItemCode>(
      context: context,
      builder: (_) => _TypeCodeDialog(current: current),
    );

class _TypeCodeDialog extends StatefulWidget {
  const _TypeCodeDialog({this.current});
  final ItemCode? current;

  @override
  State<_TypeCodeDialog> createState() => _TypeCodeDialogState();
}

class _TypeCodeDialogState extends State<_TypeCodeDialog> {
  late final _value = TextEditingController(text: widget.current?.value);
  late CodeFormat _format = widget.current?.format ?? CodeFormat.code128;
  bool _invalid = false;

  @override
  void dispose() {
    _value.dispose();
    super.dispose();
  }

  void _ok() {
    final v = _value.text.trim();
    if (!_format.accepts(v)) {
      setState(() => _invalid = true);
      return;
    }
    Navigator.pop(context, ItemCode(value: v, format: _format));
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return AlertDialog(
      title: Text(l.typeCode),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            key: const Key('code-value-field'),
            controller: _value,
            autofocus: true,
            autocorrect: false,
            enableSuggestions: false,
            decoration: InputDecoration(
              labelText: l.codeValue,
              errorText: _invalid ? l.codeInvalid(_format.label) : null,
              errorMaxLines: 3,
            ),
            onChanged: (_) {
              if (_invalid) setState(() => _invalid = false);
            },
            onSubmitted: (_) => _ok(),
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<CodeFormat>(
            key: const Key('code-format-field'),
            isExpanded: true,
            initialValue: _format,
            decoration: InputDecoration(labelText: l.codeFormat),
            items: [
              for (final f in CodeFormat.values)
                DropdownMenuItem(value: f, child: Text(f.label)),
            ],
            onChanged: (f) => setState(() {
              _format = f ?? _format;
              _invalid = false;
            }),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(l.cancel),
        ),
        TextButton(
          key: const Key('code-ok'),
          onPressed: _ok,
          child: Text(l.save),
        ),
      ],
    );
  }
}
