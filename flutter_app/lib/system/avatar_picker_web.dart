// ignore_for_file: avoid_web_libraries_in_flutter, deprecated_member_use
import 'dart:async';
import 'dart:html' as html;
import 'dart:typed_data';
import 'avatar_picker.dart';

Future<PickedAvatarImage?> pickAvatarImageImpl() async {
  final completer = Completer<PickedAvatarImage?>();
  final input = html.FileUploadInputElement()
    ..accept = 'image/png,image/jpeg,image/webp'
    ..multiple = false;

  void finish(PickedAvatarImage? value) {
    if (!completer.isCompleted) completer.complete(value);
  }

  input.onChange.listen((_) {
    final files = input.files;
    if (files == null || files.isEmpty) {
      finish(null);
      return;
    }
    final file = files.first;
    final reader = html.FileReader();
    reader.onLoadEnd.listen((_) {
      final result = reader.result;
      if (result is ByteBuffer) {
        finish(PickedAvatarImage(
          bytes: Uint8List.view(result),
          mimeType: file.type.isNotEmpty ? file.type : 'image/png',
        ));
      } else if (result is Uint8List) {
        finish(PickedAvatarImage(
          bytes: result,
          mimeType: file.type.isNotEmpty ? file.type : 'image/png',
        ));
      } else {
        finish(null);
      }
    });
    reader.onError.listen((_) => finish(null));
    reader.readAsArrayBuffer(file);
  });

  // Also resolve null if user cancels the native file dialog
  html.window.onFocus.first.then((_) {
    Future<void>.delayed(const Duration(milliseconds: 600), () {
      if (!completer.isCompleted && (input.files == null || input.files!.isEmpty)) {
        finish(null);
      }
    });
  });

  input.click();
  return completer.future;
}
