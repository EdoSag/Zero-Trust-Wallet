import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:zero_trust_core/zero_trust_core.dart';

import 'app/app_gate.dart';
import 'app/wallet_config.dart';
import 'l10n/l10n.dart';
import 'platform/files.dart';

/// The core's start (ztRunApp): the language picked in Settings, the
/// account server, then the links in account emails (ZtEmailLinks, which
/// also keeps a password-reset link that signs in before the first screen)
/// before the first screen.
Future<void> main() => ztRunApp(
  config: walletAppConfig,
  beforeStart: () => dotenv.load(fileName: '.env'),
  server: () => ZtServer.fromEnv(dotenv.env),
  overrides: [
    // Settings, Backup: "Back up everything" and "Restore from a backup"
    // (every Zero-Trust app's data in one encrypted file).
    ztBackupFilesProvider.overrideWith((ref) {
      final files = ref.watch(filesProvider);
      return ZtBackupFiles(
        save: (name, bytes) => files.save(
          name: name,
          mimeType: 'application/octet-stream',
          bytes: bytes,
        ),
        pick: () async => (await files.pick())?.$2,
      );
    }),
  ],
  app: const ZeroTrustWalletApp(),
);

class ZeroTrustWalletApp extends StatelessWidget {
  const ZeroTrustWalletApp({super.key, this.home = const AppGate()});

  final Widget home;

  @override
  Widget build(BuildContext context) => ZtAppFrame(
    // On-device task switcher label; the store name is Zero-Trust Wallet.
    title: 'ZT Wallet',
    localizationsDelegates: const [AppL10n.delegate],
    home: home,
  );
}
