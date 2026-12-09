import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:zero_trust_core/zero_trust_core.dart';

/// Payment cards' security codes (CVV), kept on this phone only.
///
/// A code is never part of the synced card, a backup file, an export or a
/// shared item: the PCI Council names vaults that keep security codes on a
/// server for their users as covered by PCI DSS (FAQ 1574), and a code is
/// easy to read off the card again. Each code is sealed with the Wallet's
/// app key, so it opens only while the wallet is unlocked, and kept in the
/// phone's keystore-backed storage.
class CardCodes {
  CardCodes(this._ref);
  final Ref _ref;

  static String _key(String itemId) => 'wallet_cvv_$itemId';
  static List<int> _aad(String itemId) =>
      utf8.encode('zt/wallet/cvv/v1|$itemId');

  PreferencesStore get _prefs => _ref.read(ztPreferencesStoreProvider);

  Uint8List? get _appKey => switch (_ref.read(vaultControllerProvider)) {
    VaultUnlocked(:final appKey) => appKey,
    _ => null,
  };

  /// The code of the card [itemId] on this phone, or null when there is
  /// none (typed on another phone, or never) or the wallet is locked.
  Future<String?> read(String itemId) async {
    final key = _appKey;
    if (key == null) return null;
    final sealed = await _prefs.read(_key(itemId));
    if (sealed == null || sealed.isEmpty) return null;
    try {
      final clear = await SealedBox.open(
        base64.decode(sealed),
        key,
        aad: _aad(itemId),
      );
      return utf8.decode(clear);
    } on Object {
      // Sealed for another account, or damaged: as if there were none.
      return null;
    }
  }

  /// Whether this phone has a code for [itemId], without opening it.
  Future<bool> has(String itemId) async {
    final sealed = await _prefs.read(_key(itemId));
    return sealed != null && sealed.isNotEmpty;
  }

  /// Keeps [code] for [itemId] on this phone; empty removes it.
  Future<void> write(String itemId, String code) async {
    final digits = code.trim();
    if (digits.isEmpty) return remove(itemId);
    final key = _appKey;
    if (key == null) throw StateError('The wallet is locked');
    final sealed = await SealedBox.seal(
      utf8.encode(digits),
      key,
      aad: _aad(itemId),
    );
    await _prefs.write(_key(itemId), base64.encode(sealed));
  }

  /// Forgets the code of [itemId] on this phone. (The preferences store
  /// has no delete; an empty value reads as none.)
  Future<void> remove(String itemId) => _prefs.write(_key(itemId), '');
}

final cardCodesProvider = Provider<CardCodes>((ref) => CardCodes(ref));
