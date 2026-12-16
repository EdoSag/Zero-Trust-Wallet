import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zero_trust_core/zero_trust_core.dart';
import 'package:zerotrust_wallet/app/wallet_config.dart';
import 'package:zerotrust_wallet/data/card_codes.dart';
import 'package:zerotrust_wallet/data/scan_store.dart';
import 'package:zerotrust_wallet/data/wallet_family.dart';
import 'package:zerotrust_wallet/data/wallet_importer.dart';
import 'package:zerotrust_wallet/data/wallet_store.dart';
import 'package:zerotrust_wallet/l10n/l10n.dart';
import 'package:zerotrust_wallet/model/card_fill.dart';
import 'package:zerotrust_wallet/model/family_share.dart';
import 'package:zerotrust_wallet/model/wallet_item.dart';
import 'package:zerotrust_wallet/model/item_code.dart';
import 'package:zerotrust_wallet/model/wallet_import.dart';
import 'package:zerotrust_wallet/platform/camera.dart';
import 'package:zerotrust_wallet/platform/code_widget.dart';
import 'package:zerotrust_wallet/platform/device_bridge.dart';
import 'package:zerotrust_wallet/platform/files.dart';
import 'package:zerotrust_wallet/platform/reminders.dart';
import 'package:zerotrust_wallet/platform/reveal_gate.dart';
import 'package:zerotrust_wallet/platform/text_reader.dart';
import 'package:zt_reminders/zt_reminders.dart';

/// The day the tests' clock shows.
final testToday = DateTime(2026, 12, 1);

/// Keeps everything in memory, in place of the encrypted store.
class MemoryRepository extends WalletRepository {
  MemoryRepository(
    super.ref, {
    List<WalletItem> items = const [],
    List<WalletFolder> folders = const [],
  }) {
    for (final i in items) {
      _items[i.id] = i;
    }
    for (final f in folders) {
      _folders[f.id] = f;
    }
  }

  final _items = <String, WalletItem>{};
  final _folders = <String, WalletFolder>{};
  final _changes = StreamController<void>.broadcast();

  List<WalletItem> get items => _items.values.toList();
  List<WalletFolder> get folders => _folders.values.toList();
  WalletItem item(String id) => _items[id]!;

  Stream<List<T>> _watch<T>(List<T> Function() read) async* {
    yield read();
    yield* _changes.stream.map((_) => read());
  }

  Stream<List<WalletItem>> watchItems() =>
      _watch(() => items..sort(compareItems));
  Stream<List<WalletFolder>> watchFolders() =>
      _watch(() => folders..sort(compareFolders));

  @override
  Future<List<WalletItem>> allItems() async => items;
  @override
  Future<List<WalletFolder>> allFolders() async => folders;

  /// When set, saves wait for it (a slow store).
  Completer<void>? holdSaves;

  @override
  Future<void> save(WalletItem item) async {
    await holdSaves?.future;
    _items[item.id] = item;
    _changes.add(null);
  }

  @override
  Future<void> deleteForever(WalletItem item) async {
    _items.remove(item.id);
    await scanStore.deleteAll(item.scans);
    _changes.add(null);
  }

  @override
  Future<void> saveFolder(WalletFolder folder) async {
    _folders[folder.id] = folder;
    _changes.add(null);
  }

  @override
  Future<void> removeFolder(String id) async {
    _folders.remove(id);
    _changes.add(null);
  }
}

/// Security codes in memory, in place of the sealed ones in the keystore.
class MemoryCardCodes extends CardCodes {
  MemoryCardCodes(super.ref);

  final codes = <String, String>{};

  @override
  Future<String?> read(String itemId) async => codes[itemId];
  @override
  Future<bool> has(String itemId) async => codes.containsKey(itemId);

  /// When set, the keystore refuses to keep a code.
  bool failWrites = false;

  @override
  Future<void> write(String itemId, String code) async {
    if (failWrites) throw StateError('keystore refused');
    if (code.trim().isEmpty) return remove(itemId);
    codes[itemId] = code.trim();
  }

  @override
  Future<void> remove(String itemId) async => codes.remove(itemId);
}

/// Stands in for the Kotlin side: remembers what was copied and asked.
class FakeBridge implements DeviceBridge {
  final copied = <(String, Duration?)>[];
  final brightness = <bool>[];
  List<Uint8List> pdfPages = const [];

  @override
  Future<void> copyPrivately(String text, {Duration? clearAfter}) async {
    copied.add((text, clearAfter));
  }

  @override
  Future<void> setFullBrightness(bool full) async => brightness.add(full);

  @override
  Future<List<Uint8List>> renderPdf(Uint8List pdf, {int maxPages = 20}) async =>
      pdfPages.take(maxPages).toList();

  final calendar = <Map<String, Object?>>[];
  bool calendarTakes = true;
  Uint8List? incoming;
  int widgetRefreshes = 0;

  @override
  Future<bool> addToCalendar({
    required String title,
    required DateTime start,
    required DateTime end,
    bool allDay = false,
    String? location,
  }) async {
    calendar.add({
      'title': title,
      'start': start,
      'end': end,
      'allDay': allDay,
      'location': location,
    });
    return calendarTakes;
  }

  @override
  Future<Uint8List?> takeIncomingFile() async {
    final out = incoming;
    incoming = null;
    return out;
  }

  @override
  Future<void> refreshWidget() async => widgetRefreshes++;

  /// What a keyboard or browser asks for; null: a normal start.
  PickRequest? pick;

  /// The answers given: (text, card details).
  final picked = <(String?, Map<String, String>?)>[];

  @override
  Future<PickRequest?> pickRequest() async => pick;

  @override
  Future<void> finishPick(String? text, {Map<String, String>? card}) async =>
      picked.add((text, card));
}

/// The home screen widget's picture, in memory.
class MemoryCodeWidget implements CodeWidgetStore {
  (String, ItemCode)? shown;
  int clears = 0;

  @override
  Future<void> show({required String title, required ItemCode code}) async =>
      shown = (title, code);

  @override
  Future<void> clear() async {
    shown = null;
    clears++;
  }
}

/// Scans in memory, in place of the encrypted attachments.
class MemoryScanStore implements ScanStore {
  final files = <String, Uint8List>{};
  final deleted = <String>[];
  var _next = 0;

  @override
  Future<ItemScan> add(
    Uint8List bytes, {
    required String mimeType,
    ScanSide side = ScanSide.page,
    String? name,
  }) async {
    final id = (_next++).toRadixString(16).padLeft(32, '0');
    files[id] = bytes;
    return ItemScan(
      ref: ZtAttachmentRef(
        id: id,
        key: Uint8List(32),
        size: bytes.length,
        mimeType: mimeType,
        name: name,
      ),
      side: side,
    );
  }

  @override
  Future<Uint8List> read(ItemScan scan) async =>
      files[scan.ref.id] ?? (throw StateError('missing'));

  @override
  Future<void> deleteAll(Iterable<ItemScan> scans) async {
    for (final s in scans) {
      files.remove(s.ref.id);
      deleted.add(s.ref.id);
    }
  }
}

/// Stands in for the camera and photo picker: hands out [next].
class FakePictures implements Pictures {
  Uint8List? next;

  @override
  Future<Uint8List?> takePhoto() async => next;

  @override
  Future<Uint8List?> pickPhoto() async => next;
}

/// Stands in for Tesseract: "reads" [text].
class FakeTextReader implements TextReader {
  String text = '';
  int reads = 0;

  @override
  bool get supported => true;

  @override
  Future<String> read(Uint8List jpeg, {bool page = false}) async {
    reads++;
    return text;
  }
}

/// Stands in for the system's file screens.
class FakeFiles implements Files {
  (String, Uint8List)? next;
  final saved = <String>[];

  @override
  Future<(String, Uint8List)?> pick({bool image = false}) async => next;

  @override
  Future<bool> save({
    required String name,
    required String mimeType,
    required Uint8List bytes,
  }) async {
    saved.add(name);
    return true;
  }
}

/// Stands in for the fingerprint or password prompt.
class FakeReveal {
  bool answer = true;
  int asked = 0;

  Future<bool> check(BuildContext context, WidgetRef ref) async {
    asked++;
    return answer;
  }
}

late MemoryRepository repo;
late MemoryCardCodes codes;
late FakeBridge bridge;
late FakeReveal reveal;
late MemoryScanStore scanStore;
late FakePictures pictures;
late FakeTextReader textReader;
late FakeFiles files;

/// The phone's side of the reminders: what is set, channels, permission.
late ZtMemoryNotifications reminders;
late MemoryCodeWidget codeWidget;
late FakeFamilySync familySync;

/// Ids for imported items, counting up through a test run.
var importIds = 0;

/// Writes down what would go to the family circles.
class FakeFamilySync {
  final calls = <List<({String id, String title, String? circle})>>[];

  Future<void> call(
    List<WalletItem> items,
    List<WalletFolder> folders,
    String Function(WalletItem) titleOf,
  ) async {
    final byId = {for (final f in folders) f.id: f};
    calls.add([
      for (final i in items)
        (id: i.id, title: titleOf(i), circle: FamilyShare.circleOf(i, byId)),
    ]);
  }
}

Widget app(
  Widget home, {
  List<WalletItem> items = const [],
  List<WalletFolder> folders = const [],
  Map<String, String> cvv = const {},
  List<FamilyCircle> circles = const [],
  List<FamilyItem> familyItems = const [],
  Locale locale = ZtLanguages.english,
}) {
  familySync = FakeFamilySync();
  bridge = FakeBridge();
  reveal = FakeReveal();
  scanStore = MemoryScanStore();
  pictures = FakePictures();
  textReader = FakeTextReader();
  files = FakeFiles();
  reminders = ZtMemoryNotifications();
  codeWidget = MemoryCodeWidget();
  return ProviderScope(
    overrides: [
      ztAppConfigProvider.overrideWithValue(walletAppConfig),
      ztPreferencesStoreProvider.overrideWithValue(InMemoryPreferencesStore()),
      deviceBridgeProvider.overrideWithValue(bridge),
      filesProvider.overrideWithValue(files),
      scanStoreProvider.overrideWithValue(scanStore),
      picturesProvider.overrideWithValue(pictures),
      textReaderProvider.overrideWithValue(textReader),
      remindersProvider.overrideWithValue(
        ZtReminders(platform: reminders, deviceZone: () async => 'UTC'),
      ),
      codeWidgetStoreProvider.overrideWithValue(codeWidget),
      revealCheckProvider.overrideWithValue(reveal.check),
      todayProvider.overrideWithValue(testToday),
      familyCirclesProvider.overrideWith((ref) async => circles),
      familyItemsProvider.overrideWith((ref) async => familyItems),
      familySyncProvider.overrideWithValue(familySync.call),
      // Reads exports right away (the app reads them in another isolate).
      importReaderProvider.overrideWithValue((
        name,
        bytes, {
        password,
        required balanceLabel,
        required validFromLabel,
      }) async {
        return WalletImport.read(
          name,
          bytes,
          newId: () => 'imported-${importIds++}',
          password: password,
          balanceLabel: balanceLabel,
          validFromLabel: validFromLabel,
          now: testToday,
        );
      }),
      cardCodesProvider.overrideWith(
        (ref) => codes = MemoryCardCodes(ref)..codes.addAll(cvv),
      ),
      walletRepositoryProvider.overrideWith(
        (ref) => repo = MemoryRepository(ref, items: items, folders: folders),
      ),
      allItemsProvider.overrideWith(
        (ref) => (ref.watch(walletRepositoryProvider) as MemoryRepository)
            .watchItems(),
      ),
      foldersProvider.overrideWith(
        (ref) => (ref.watch(walletRepositoryProvider) as MemoryRepository)
            .watchFolders(),
      ),
    ],
    child: MaterialApp(
      // The suite's real theme: its full-width buttons break rows that a
      // plain theme lets through.
      theme: ZtTheme.light(accent: walletAppConfig.accent),
      locale: locale,
      supportedLocales: ZtLanguages.supported,
      localizationsDelegates: const [
        AppL10n.delegate,
        ...ZtLanguages.delegates,
      ],
      // Makes the repository and codes right away, so `repo` and `codes`
      // are this test's own from the first frame.
      home: Consumer(
        builder: (context, ref, _) {
          ref.watch(walletRepositoryProvider);
          ref.watch(cardCodesProvider);
          return home;
        },
      ),
    ),
  );
}

/// A small phone's screen.
void phone(WidgetTester tester) {
  tester.view.physicalSize = const Size(360 * 3, 740 * 3);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
}

/// Example items.
const visa = WalletItem(
  id: 'visa',
  type: ItemType.payment,
  title: 'Everyday Visa',
  fields: {
    'cardholder': 'Dana Levi',
    'cardNumber': '4111111111111111',
    'cardExpiry': '08/29',
    'issuer': 'Leumi',
  },
);

const passport = WalletItem(
  id: 'passport',
  type: ItemType.identity,
  fields: {
    'documentKind': 'passport',
    'documentNumber': '30012345',
    'fullName': 'Dana Levi',
    'expiryDate': '2026-12-20',
  },
);

const club = WalletItem(
  id: 'club',
  type: ItemType.loyalty,
  fields: {'shop': 'Super-Pharm', 'memberNumber': '778899'},
);
