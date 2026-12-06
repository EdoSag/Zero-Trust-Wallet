import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

/// A notification to show later. [payload] is the item's id.
class ReminderNote {
  const ReminderNote({
    required this.id,
    required this.at,
    required this.title,
    required this.body,
    required this.payload,
  });

  final int id;
  final DateTime at;
  final String title;
  final String body;
  final String payload;
}

/// Hands expiry reminders to the phone, so they show while the Wallet is
/// closed or locked. Nothing leaves the phone: no push service is used.
abstract interface class Reminders {
  /// Starts listening for taps, including the one that opened the app.
  Future<void> initialize();

  /// Makes the phone's pending reminders exactly [notes]. [channelName]
  /// is what Android's notification settings call them.
  Future<void> sync(List<ReminderNote> notes, {required String channelName});

  /// Drops every reminder (sign-out, reminders off).
  Future<void> cancelAll();

  /// Asks to show notifications. False when refused.
  Future<bool> requestPermission();

  /// The item ids of tapped reminders, kept until the unlocked app takes
  /// them.
  List<String> takeTaps();

  /// Puts ids taken with [takeTaps] back, to open later.
  void putBack(List<String> itemIds);

  /// Fires when [takeTaps] has something new.
  Stream<void> get tapped;
}

/// For tests and platforms without notifications.
class NoReminders implements Reminders {
  List<ReminderNote> scheduled = const [];
  final pending = <String>[];
  final _tapped = StreamController<void>.broadcast();
  int permissionAsks = 0;

  void tap(String itemId) {
    pending.add(itemId);
    _tapped.add(null);
  }

  @override
  Future<void> initialize() async {}

  @override
  Future<void> sync(
    List<ReminderNote> notes, {
    required String channelName,
  }) async => scheduled = notes;

  @override
  Future<void> cancelAll() async => scheduled = const [];

  @override
  Future<bool> requestPermission() async {
    permissionAsks++;
    return true;
  }

  @override
  void putBack(List<String> itemIds) => pending.insertAll(0, itemIds);

  @override
  List<String> takeTaps() {
    final out = [...pending];
    pending.clear();
    return out;
  }

  @override
  Stream<void> get tapped => _tapped.stream;
}

class LocalNotificationReminders implements Reminders {
  LocalNotificationReminders([FlutterLocalNotificationsPlugin? plugin])
    : _plugin = plugin ?? FlutterLocalNotificationsPlugin();

  final FlutterLocalNotificationsPlugin _plugin;
  final _tapped = StreamController<void>.broadcast();
  final _pending = <String>[];
  Future<void>? _ready;
  Future<void> _queue = Future.value();
  int _generation = 0;

  static const _channelId = 'expiry_reminders';

  Future<void> _serial(Future<void> Function() job) {
    final next = _queue.then((_) => job());
    _queue = next.catchError((Object _) {});
    return next;
  }

  /// The phone keeps `<item id>|<when, ms>`: the time tells a reminder
  /// moved to another day (a new expiry date) from one still right, which
  /// the id, title and text alone can't when names are hidden.
  static String _stored(ReminderNote n) =>
      '${n.payload}|${n.at.millisecondsSinceEpoch}';

  static String? _itemOf(String? stored) {
    if (stored == null) return null;
    final bar = stored.lastIndexOf('|');
    return bar < 0 ? stored : stored.substring(0, bar);
  }

  void _onResponse(NotificationResponse response) {
    final id = _itemOf(response.payload);
    if (id == null || id.isEmpty) return;
    _pending.add(id);
    _tapped.add(null);
  }

  Future<void> _init() => _ready ??= () async {
    tzdata.initializeTimeZones();
    await _plugin.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
        iOS: DarwinInitializationSettings(
          requestAlertPermission: false,
          requestSoundPermission: false,
          requestBadgePermission: false,
        ),
      ),
      onDidReceiveNotificationResponse: _onResponse,
    );
    final launch = await _plugin.getNotificationAppLaunchDetails();
    final response = launch?.notificationResponse;
    if ((launch?.didNotificationLaunchApp ?? false) && response != null) {
      _onResponse(response);
    }
  }();

  @override
  Future<void> initialize() => _init();

  @override
  void putBack(List<String> itemIds) => _pending.insertAll(0, itemIds);

  @override
  List<String> takeTaps() {
    final out = [..._pending];
    _pending.clear();
    return out;
  }

  @override
  Stream<void> get tapped => _tapped.stream;

  @override
  Future<bool> requestPermission() async {
    await _init();
    final android = _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    if (android != null) {
      return await android.requestNotificationsPermission() ?? true;
    }
    final ios = _plugin
        .resolvePlatformSpecificImplementation<
          IOSFlutterLocalNotificationsPlugin
        >();
    if (ios != null) {
      return await ios.requestPermissions(alert: true, sound: true) ?? false;
    }
    return true;
  }

  @override
  Future<void> sync(List<ReminderNote> notes, {required String channelName}) {
    final generation = _generation;
    return _serial(() async {
      await _init();
      if (generation != _generation) return;
      final wanted = {for (final n in notes) n.id: n};
      for (final request in await _plugin.pendingNotificationRequests()) {
        if (generation != _generation) return;
        final want = wanted[request.id];
        if (want == null) {
          await _plugin.cancel(id: request.id);
        } else if (request.title == want.title &&
            request.body == want.body &&
            request.payload == _stored(want)) {
          wanted.remove(request.id);
        }
      }
      final details = NotificationDetails(
        android: AndroidNotificationDetails(
          _channelId,
          channelName,
          importance: Importance.defaultImportance,
          category: AndroidNotificationCategory.reminder,
          // The lock screen shows "ZT Wallet", not the item.
          visibility: NotificationVisibility.private,
        ),
        iOS: const DarwinNotificationDetails(),
      );
      for (final n in wanted.values) {
        if (generation != _generation) return;
        await _plugin.zonedSchedule(
          id: n.id,
          title: n.title,
          body: n.body,
          payload: _stored(n),
          // An absolute instant, worked out on this phone's clock.
          scheduledDate: tz.TZDateTime.from(n.at.toUtc(), tz.UTC),
          notificationDetails: details,
          // A day's reminder needs no exact alarm (and no permission).
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        );
      }
    });
  }

  @override
  Future<void> cancelAll() {
    _generation++;
    return _serial(() async {
      await _init();
      await _plugin.cancelAll();
    });
  }
}

final remindersProvider = Provider<Reminders>(
  (ref) =>
      kIsWeb ||
          !(defaultTargetPlatform == TargetPlatform.android ||
              defaultTargetPlatform == TargetPlatform.iOS)
      ? NoReminders()
      : LocalNotificationReminders(),
);
