import 'package:flutter/material.dart';
import 'package:zero_trust_core/zero_trust_core.dart';

/// The Wallet's accent in the suite (gold). The brand seed (indigo) is
/// shared by every app.
const Color walletAccent = Color(0xFFCA8A04);

/// Wallet in the suite: the core's own entry (`ZtSuite.wallet`, not
/// offered to the other apps until it is released).
const ZtSuiteApp walletSuiteApp = ZtSuite.wallet;

/// Locks after one minute away rather than the suite's five: it holds
/// passports, ID numbers and payment cards.
const ZtAppConfig walletAppConfig = ZtAppConfig(
  appId: 'wallet',
  displayName: 'Zero-Trust Wallet',
  accent: walletAccent,
  autoLockAfter: Duration(minutes: 1),
);
