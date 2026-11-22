import 'dart:typed_data';
import 'avatar_picker_stub.dart' if (dart.library.html) 'avatar_picker_web.dart' as impl;

class PickedAvatarImage {
  final Uint8List bytes;
  final String mimeType;

  const PickedAvatarImage({
    required this.bytes,
    required this.mimeType,
  });
}

class AvatarImageValidationException implements Exception {
  final String messageFa;
  const AvatarImageValidationException(this.messageFa);

  @override
  String toString() => messageFa;
}

class AvatarPicker {
  AvatarPicker._();

  static const int maxBytes = 1536 * 1024; // 1.5 MB

  /// Opens a native image picker (on Web via `<input type="file">`) and validates size & magic bytes.
  static Future<PickedAvatarImage?> pickProfilePhoto() async {
    final picked = await impl.pickAvatarImageImpl();
    if (picked == null) return null;
    return validateImageBytes(picked.bytes);
  }

  /// Strictly verifies PNG, JPEG, or WebP magic bytes and maximum size (1.5 MB).
  static PickedAvatarImage validateImageBytes(Uint8List bytes) {
    if (bytes.isEmpty) {
      throw const AvatarImageValidationException('فایل تصویر انتخاب‌شده خالی است.');
    }
    if (bytes.length > maxBytes) {
      throw const AvatarImageValidationException('حجم عکس باید کمتر از ۱.۵ مگابایت باشد.');
    }
    final detected = detectAllowedMimeType(bytes);
    if (detected == null) {
      throw const AvatarImageValidationException('فقط فرمت‌های JPG، PNG یا WebP پشتیبانی می‌شوند.');
    }
    return PickedAvatarImage(bytes: bytes, mimeType: detected);
  }

  static String? detectAllowedMimeType(Uint8List bytes) {
    if (bytes.length >= 3 && bytes[0] == 0xFF && bytes[1] == 0xD8 && bytes[2] == 0xFF) {
      return 'image/jpeg';
    }
    if (bytes.length >= 8 &&
        bytes[0] == 0x89 &&
        bytes[1] == 0x50 &&
        bytes[2] == 0x4E &&
        bytes[3] == 0x47 &&
        bytes[4] == 0x0D &&
        bytes[5] == 0x0A &&
        bytes[6] == 0x1A &&
        bytes[7] == 0x0A) {
      return 'image/png';
    }
    if (bytes.length >= 12 &&
        bytes[0] == 0x52 &&
        bytes[1] == 0x49 &&
        bytes[2] == 0x46 &&
        bytes[3] == 0x46 &&
        bytes[8] == 0x57 &&
        bytes[9] == 0x45 &&
        bytes[10] == 0x42 &&
        bytes[11] == 0x50) {
      return 'image/webp';
    }
    return null;
  }
}
