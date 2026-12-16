import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:zero_trust_core/zero_trust_core.dart';

import '../platform/code_widget.dart';
import '../platform/reminders.dart';
import '../ui/home_page.dart';
import 'wallet_config.dart';

/// The shared account gate ([ZtAccountGate]) around the wallet.
///
/// Signed out: sign in or create an account (no "Use without an account":
/// the wallet always needs one). Signed in but locked (cold start,
/// auto-lock): unlock with the account password or biometrics. A new
/// recovery key is always shown, and confirmed, before the vault opens.
class AppGate extends ConsumerWidget {
  const AppGate({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) => ZtAccountGate(
    allowLocal: false,
    // The links in account emails (the core's ZtEmailLinks, started by
    // ztRunApp): https://zerotrust.bz/auth/confirmed/ and
    // https://zerotrust.bz/auth/wallet/, as before.
    emailRedirectTo: ZtEmailLinks.confirmed,
    passwordResetRedirectTo: ZtEmailLinks.passwordResetFor(
      walletAppConfig.appId,
    ),
    // Signed out, from Settings, the unlock screen or another device:
    // nothing of this account stays outside the app, no reminders, no card
    // on the home screen. The gate locks the vault.
    onSignedOut: () {
      ref.read(remindersProvider).cancelAll().ignore();
      ref.read(codeWidgetStoreProvider).clear().ignore();
    },
    home: (_) => const HomePage(),
  );
}
