import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
// The core's own "confirm it's you" prompt (used by Settings for backups
// and exports); not in the core's public list yet.
// ignore: implementation_imports
import 'package:zero_trust_core/src/ui/auth/zt_confirm_identity.dart';
import 'package:zero_trust_core/zero_trust_core.dart';

import '../l10n/l10n.dart';

/// Asks for the fingerprint or the account password before a card number,
/// security code or ID number is shown or copied, however the wallet is set
/// to lock. True when the owner confirmed.
typedef RevealCheck =
    Future<bool> Function(BuildContext context, WidgetRef ref);

/// The real check: the core's identity prompt. Tests put their own in.
final revealCheckProvider = Provider<RevealCheck>((ref) => _confirm);

Future<bool> _confirm(BuildContext context, WidgetRef ref) async {
  final l = context.l10n;
  final proof = await ztConfirmIdentity(
    context,
    ref,
    title: l.revealTitle,
    message: l.revealMessage,
    action: l.reveal,
  );
  if (proof == null) return false;
  // Only the proof is needed, never the key itself.
  proof.dek.fillRange(0, proof.dek.length, 0);
  return true;
}

/// Remembers a confirmation for a short while, so showing a card number
/// and then copying it asks once, not twice. Forgotten when the wallet
/// locks.
class RevealGate extends Notifier<DateTime?> {
  /// How long one confirmation covers.
  static const grace = Duration(seconds: 60);

  @override
  DateTime? build() {
    ref.listen(vaultControllerProvider, (_, next) {
      if (next is! VaultUnlocked) state = null;
    });
    return null;
  }

  /// Whether the owner may see a secret now, asking when needed.
  Future<bool> allow(BuildContext context, WidgetRef widgetRef) async {
    final at = state;
    if (at != null && DateTime.now().difference(at) < grace) return true;
    final ok = await ref.read(revealCheckProvider)(context, widgetRef);
    if (ok) state = DateTime.now();
    return ok;
  }
}

final revealGateProvider = NotifierProvider<RevealGate, DateTime?>(
  RevealGate.new,
);
