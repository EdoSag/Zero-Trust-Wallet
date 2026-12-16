import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:zt_reminders/zt_reminders.dart';

/// Hands expiry reminders to the phone, so they show while the Wallet is
/// closed or locked. Nothing leaves the phone: no push service is used.
/// The shared zt_reminders does the work; the channel and ids are the
/// Wallet's own and never change.
final remindersProvider = Provider<ZtReminders>(
  (ref) => ZtReminders.forThisPlatform(),
);

/// The Wallet's one channel. [name] is what Android's notification
/// settings call it, in the app's language.
ZtReminderChannel expiryChannel(String name) => ZtReminderChannel(
  id: 'expiry_reminders',
  name: name,
  category: AndroidNotificationCategory.reminder,
  // The lock screen shows "ZT Wallet", not the item.
  visibility: NotificationVisibility.private,
);

/// A reminder for [itemId] at [at]. The payload stays
/// `<item id>|<when, ms>`, as before the move, so a tap on a reminder set
/// by an older version still opens its item.
ZtReminder expiryReminder({
  required int id,
  required DateTime at,
  required String title,
  required String body,
  required String itemId,
  required ZtReminderChannel channel,
}) => ZtReminder.at(
  id: id,
  at: at,
  title: title,
  body: body,
  payload: '$itemId|${at.millisecondsSinceEpoch}',
  channel: channel,
);

/// The item id of a tapped reminder, or null.
String? itemOfTap(ZtReminderTap tap) {
  final stored = tap.payload;
  if (stored == null) return null;
  final bar = stored.lastIndexOf('|');
  final id = bar < 0 ? stored : stored.substring(0, bar);
  return id.isEmpty ? null : id;
}
