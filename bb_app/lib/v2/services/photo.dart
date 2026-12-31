import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:image_picker/image_picker.dart';

/// Tells the student why a photo cannot be used.
class UnusablePhoto implements Exception {
  const UnusablePhoto(this.message);

  final String message;

  static const _cannotOpen = UnusablePhoto('This browser cannot open that '
      'photo. Try a JPEG, a PNG or a screenshot.');
}

/// A photo that may be sent to be read. Services take only this, so no other
/// file can leave the device.
class Photo {
  const Photo._(this.bytes, this._type);

  /// Throws [UnusablePhoto] when [file] is not a JPEG, PNG or WebP picture.
  factory Photo(Uint8List file) {
    final type = switch (file) {
      [0xFF, 0xD8, 0xFF, ...] => 'image/jpeg',
      [0x89, 0x50, 0x4E, 0x47, ...] => 'image/png',
      [0x52, 0x49, 0x46, 0x46, _, _, _, _, 0x57, 0x45, 0x42, 0x50, ...] =>
        'image/webp',
      _ => throw UnusablePhoto._cannotOpen,
    };
    if (file.length > _mostBytes) {
      throw const UnusablePhoto(
          'That photo is too large. Try a screenshot instead.');
    }
    return Photo._(type == 'image/jpeg' ? _withoutDetails(file) : file, type);
  }

  /// Null when the student chose nothing.
  ///
  /// Phones write the place, the time and the camera into a photo. The size
  /// limit makes the browser draw a new picture without them. It keeps the
  /// original when it cannot open the format, such as HEIC in Chrome, and that
  /// is refused.
  static Future<Photo?> choose(ImageSource source,
      {double maxHeight = 1600}) async {
    final file = await ImagePicker().pickImage(
        source: source, imageQuality: 85, maxWidth: 1600, maxHeight: maxHeight);
    if (file == null) return null;
    final Uint8List bytes;
    try {
      bytes = await file.readAsBytes();
    } catch (_) {
      throw UnusablePhoto._cannotOpen;
    }
    return Photo(bytes);
  }

  /// As text inside JSON, 3 MB become 4, the most that the server takes.
  static const _mostBytes = 3 * 1024 * 1024;

  final Uint8List bytes;
  final String _type;

  String get dataUrl => 'data:$_type;base64,${base64Encode(bytes)}';

  /// A JPEG starts with blocks, and the picture comes last. This leaves out
  /// the blocks for Exif and XMP (E1), IPTC (ED) and comments (FE).
  static Uint8List _withoutDetails(Uint8List jpeg) {
    final kept = BytesBuilder()..add(jpeg.sublist(0, 2));
    var i = 2;
    while (i + 4 <= jpeg.length && jpeg[i] == 0xFF && jpeg[i + 1] != 0xDA) {
      final next = min(jpeg.length, i + 2 + (jpeg[i + 2] << 8 | jpeg[i + 3]));
      if (!const {0xE1, 0xED, 0xFE}.contains(jpeg[i + 1])) {
        kept.add(jpeg.sublist(i, next));
      }
      i = next;
    }
    return (kept..add(jpeg.sublist(i))).toBytes();
  }
}
