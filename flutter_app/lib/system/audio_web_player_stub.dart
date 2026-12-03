import 'dart:typed_data';

/// Non-web stub for [WebNativeAudioPlayer]; Android/iOS/Desktop use `audioplayers`.
class WebNativeAudioPlayer {
  WebNativeAudioPlayer._();

  static final WebNativeAudioPlayer instance = WebNativeAudioPlayer._();

  bool get isSupported => false;

  Future<void> stopVoice() async {}

  Future<bool> playVoiceUrl(String url, {double playbackRate = 1.0}) async => false;

  Future<bool> playVoiceBytes(
    Uint8List bytes, {
    required String mimeType,
    double playbackRate = 1.0,
  }) async =>
      false;

  Future<bool> playSfxBytes(
    Uint8List bytes, {
    required String mimeType,
  }) async =>
      false;
}
