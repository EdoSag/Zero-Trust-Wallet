import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zero_trust_core/zero_trust_core.dart' show ZtLanguages;
import 'package:zerotrust_wallet/l10n/l10n.dart';
import 'package:zerotrust_wallet/model/item_code.dart';
import 'package:zerotrust_wallet/ui/code_pages.dart';
import 'package:zt_qr_scan/zt_qr_scan.dart';

/// A camera view with no camera: the test reads the codes itself.
class _Camera implements ZtScanCamera {
  ZtScanViewRequest? request;

  Widget build(BuildContext context, ZtScanViewRequest r) {
    request = r;
    return const ColoredBox(key: Key('fake-camera'), color: Colors.black);
  }

  void read(String text, BarcodeFormat format) =>
      request!.onCode(ZtScannedCode(text, format: format));

  @override
  Future<void> pause() async {}

  @override
  Future<bool> hasLight() async => false;

  @override
  Future<void> toggleLight() async {}
}

void main() {
  testWidgets('every kind of code, in a wide window, comes back as the '
      'wallet keeps it', (tester) async {
    final camera = _Camera();
    ItemCode? scanned;
    await tester.pumpWidget(
      MaterialApp(
        supportedLocales: ZtLanguages.supported,
        localizationsDelegates: const [
          AppL10n.delegate,
          ...ZtLanguages.delegates,
        ],
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () async =>
                  scanned = await Navigator.of(context).push<ItemCode>(
                    MaterialPageRoute(
                      builder: (_) => ScanCodePage(scanView: camera.build),
                    ),
                  ),
              child: const Text('open'),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    expect(find.text('Scan with the camera'), findsOneWidget);
    expect(
      find.text('Point the camera at the barcode or QR code.'),
      findsOneWidget,
    );
    expect(camera.request!.formats, isEmpty);
    expect(camera.request!.wide, isTrue);

    camera.read('5901234123457', BarcodeFormat.ean13);
    await tester.pumpAndSettle();
    expect(scanned?.value, '5901234123457');
    expect(scanned?.format, CodeFormat.ean13);
  });
}
