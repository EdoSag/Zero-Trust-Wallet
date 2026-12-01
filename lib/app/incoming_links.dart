import 'dart:async';

import 'package:app_links/app_links.dart';
import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// The links that open this app: account emails (password reset).
abstract final class IncomingLinks {
  /// The password-reset email links straight here:
  /// https://zerotrust.bz/auth/wallet/#token_hash=…&type=recovery
  /// (see the reset-password email template). Android opens it in this app
  /// (App Links: the intent filter in AndroidManifest.xml and the website's
  /// /.well-known/assetlinks.json), whatever the default browser is, and
  /// [listen] turns it into the password-recovery sign-in, after which
  /// AppGate shows ZtResetPasswordScreen. On the web there is no app, so
  /// the Site URL is used.
  static String? get passwordReset =>
      kIsWeb ? null : 'https://zerotrust.bz/auth/wallet/';

  /// The confirm-email link lands on a website page that says the address is
  /// confirmed and to sign in here.
  static const confirmed = 'https://zerotrust.bz/auth/confirmed/';

  static StreamSubscription<String>? _links;
  static StreamSubscription<AuthState>? _auth;

  /// True from a password-recovery sign-in until the reset screen is done.
  /// Kept here because a reset link that opens the app can finish before
  /// the first screen is built, and the event would be missed there.
  static bool recoveryPending = false;

  /// Remembers a password-recovery sign-in from now on. Call right after
  /// Supabase.initialize, before [listen].
  static void watchRecovery() {
    _auth ??= Supabase.instance.client.auth.onAuthStateChange.listen((s) {
      if (s.event == AuthChangeEvent.passwordRecovery) recoveryPending = true;
    }, onError: (_) {});
  }

  static final _used = <String>{};

  /// Starts handling links. Call once, after Supabase.initialize. (Reset
  /// links that carry `?code=` instead, from the default email template,
  /// are handled by supabase_flutter itself.)
  static Future<void> listen() async {
    if (kIsWeb || _links != null) return;
    final appLinks = AppLinks();
    _links = appLinks.stringLinkStream.listen(handle, onError: (_) {});
    try {
      final initial = await appLinks.getInitialLinkString();
      if (initial != null) await handle(initial);
    } on Object catch (e) {
      debugPrint('Initial link unavailable: $e');
    }
  }

  @visibleForTesting
  static Future<void> handle(String link) async {
    final uri = Uri.tryParse(link);
    if (uri == null) return;
    if (uri.host != 'zerotrust.bz' || !uri.path.startsWith('/auth/')) return;
    // The token is after the # so it never reaches a web server.
    final params = Uri.splitQueryString(uri.fragment);
    final tokenHash = params['token_hash'];
    if (tokenHash == null || params['type'] != 'recovery') return;
    // The same link can arrive twice (initial link and stream).
    if (!_used.add(tokenHash)) return;
    try {
      // Signs in for recovery and raises AuthChangeEvent.passwordRecovery.
      await Supabase.instance.client.auth.verifyOTP(
        type: OtpType.recovery,
        tokenHash: tokenHash,
      );
      recoveryPending = true;
    } on Object catch (e) {
      // Expired or already used: the sign-in screen stays, and Forgot
      // password sends a new link.
      debugPrint('Password-reset link not accepted: $e');
    }
  }
}
