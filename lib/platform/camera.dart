import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:zero_trust_core/zero_trust_core.dart';

/// Photos for scans: the phone's camera app or its photo picker. The
/// camera app writes into this app's own cache (never the gallery), and
/// the file is deleted once read. Overridden in tests.
abstract class Pictures {
  /// A new photo, or null when cancelled.
  Future<Uint8List?> takePhoto();

  /// A photo already on the phone, or null when cancelled.
  Future<Uint8List?> pickPhoto();
}

class SystemPictures implements Pictures {
  SystemPictures(this._ref);
  final Ref _ref;

  static final _picker = ImagePicker();

  // The vault must not lock because the camera covered the app.
  VaultController get _vault => _ref.read(vaultControllerProvider.notifier);

  Future<Uint8List?> _get(ImageSource source) async {
    final file = await _vault.whileShowingSystemUi(
      () => _picker.pickImage(source: source, requestFullMetadata: false),
    );
    if (file == null) return null;
    final bytes = await file.readAsBytes();
    // The camera's file (and the picker's copy) sit in this app's cache:
    // remove it, the encrypted scan is what is kept.
    try {
      final cache = (await getTemporaryDirectory()).path;
      if (file.path.startsWith(cache)) await File(file.path).delete();
    } on Object {
      // Already gone, or not a file the app may delete.
    }
    return bytes;
  }

  @override
  Future<Uint8List?> takePhoto() => _get(ImageSource.camera);

  @override
  Future<Uint8List?> pickPhoto() => _get(ImageSource.gallery);
}

final picturesProvider = Provider<Pictures>((ref) => SystemPictures(ref));
