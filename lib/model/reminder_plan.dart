import 'wallet_item.dart';

/// One reminder before an item runs out.
class ExpiryReminder {
  const ExpiryReminder({
    required this.id,
    required this.itemId,
    required this.daysBefore,
    required this.at,
    required this.expires,
  });

  /// The notification's id: the same for the same item and day count, so
  /// planning again replaces rather than adds.
  final int id;
  final String itemId;
  final int daysBefore;

  /// When it shows (09:00 on this phone's clock).
  final DateTime at;

  /// The last day the item is good for.
  final DateTime expires;

  @override
  bool operator ==(Object other) =>
      other is ExpiryReminder &&
      other.id == id &&
      other.itemId == itemId &&
      other.daysBefore == daysBefore &&
      other.at == at;

  @override
  int get hashCode => Object.hash(id, itemId, daysBefore, at);

  @override
  String toString() => 'ExpiryReminder($itemId, $daysBefore days, $at)';
}

/// Works out which reminders to set: [days] before each item's expiry, at
/// [hour] o'clock, for items not in the trash and not switched off. Only
/// times after [now], soonest first, at most [max] (Android keeps 500 for
/// an app; the rest are set on a later run, as the first ones pass).
abstract final class ReminderPlan {
  static const max = 64;
  static const hour = 9;

  static List<ExpiryReminder> plan(
    List<WalletItem> items, {
    required List<int> days,
    required DateTime now,
  }) {
    final out = <ExpiryReminder>[];
    for (final item in items) {
      if (item.trashed || !item.remind) continue;
      final end = item.expiresOn;
      if (end == null) continue;
      for (final d in days) {
        final day = DateTime(end.year, end.month, end.day - d, hour);
        if (!day.isAfter(now)) continue;
        out.add(
          ExpiryReminder(
            id: notificationId(item.id, d),
            itemId: item.id,
            daysBefore: d,
            at: day,
            expires: end,
          ),
        );
      }
    }
    out.sort((a, b) {
      final byTime = a.at.compareTo(b.at);
      return byTime != 0 ? byTime : a.id.compareTo(b.id);
    });
    return out.length > max ? out.sublist(0, max) : out;
  }

  /// A stable positive 31-bit id (FNV-1a) for [itemId] and [days].
  static int notificationId(String itemId, int days) {
    var h = 0x811c9dc5;
    for (final c in '$itemId#$days'.codeUnits) {
      h ^= c;
      h = (h * 0x01000193) & 0xFFFFFFFF;
    }
    return h & 0x7FFFFFFF;
  }
}
