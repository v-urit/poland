import 'dart:js_interop';
import 'dart:typed_data';

@JS('Audio')
extension type _JsAudio._(JSObject _) implements JSObject {
  external factory _JsAudio([String src]);
  external set src(String value);
  external set preload(String value);
  external set defaultPlaybackRate(num value);
  external set playbackRate(num value);
  external set preservesPitch(bool value);
  external set mozPreservesPitch(bool value);
  external set webkitPreservesPitch(bool value);
  external set currentTime(num value);
  external JSPromise<JSAny?> play();
  external void pause();
}

@JS('Blob')
extension type _JsBlob._(JSObject _) implements JSObject {
  external factory _JsBlob(JSArray<JSAny> parts, _JsBlobOptions options);
}

extension type _JsBlobOptions._(JSObject _) implements JSObject {
  external factory _JsBlobOptions({String type});
}

@JS('URL.createObjectURL')
external String _createObjectUrl(_JsBlob blob);

@JS('URL.revokeObjectURL')
external void _revokeObjectUrl(String url);

/// Direct HTML5 `<audio>` player for Flutter Web.
///
/// Bypasses `audioplayers_web`'s `AudioContext.createMediaElementSource` + base64
/// `data:` URI pipeline, which can fail silently or throw uncaught JS `DOMException`s
/// (`NotAllowedError` / `AbortError`) inside sandboxed iframes and modern Chromium.
/// Enforces pitch preservation (`preservesPitch` + vendor flags) and `defaultPlaybackRate`
/// so slow-mode playback (0.76x) keeps natural human vocal timbre across Firefox, Chrome, and Safari.
class WebNativeAudioPlayer {
  WebNativeAudioPlayer._();

  static final WebNativeAudioPlayer instance = WebNativeAudioPlayer._();

  bool get isSupported => true;

  _JsAudio? _voiceAudio;
  String? _voiceBlobUrl;

  static const int _sfxPoolSize = 4;
  final List<_JsAudio?> _sfxPool = List<_JsAudio?>.filled(_sfxPoolSize, null);
  final List<String?> _sfxBlobUrls = List<String?>.filled(_sfxPoolSize, null);
  int _sfxSlot = 0;

  void _applyNaturalPlaybackRate(_JsAudio audio, double playbackRate) {
    final safeRate = playbackRate.clamp(0.5, 2.0);
    try {
      audio.preservesPitch = true;
    } catch (_) {}
    try {
      audio.mozPreservesPitch = true;
    } catch (_) {}
    try {
      audio.webkitPreservesPitch = true;
    } catch (_) {}
    try {
      audio.defaultPlaybackRate = safeRate;
    } catch (_) {}
    try {
      audio.playbackRate = safeRate;
    } catch (_) {}
  }

  void _revokeBlobLater(String? url, {Duration delay = const Duration(milliseconds: 3500)}) {
    if (url == null || url.isEmpty) return;
    Future<void>.delayed(delay, () {
      try {
        _revokeObjectUrl(url);
      } catch (_) {}
    });
  }

  Future<void> stopVoice() async {
    try {
      final prev = _voiceAudio;
      if (prev != null) {
        prev.pause();
        prev.currentTime = 0;
      }
    } catch (_) {}
    _voiceAudio = null;
    final oldUrl = _voiceBlobUrl;
    _voiceBlobUrl = null;
    _revokeBlobLater(oldUrl, delay: const Duration(milliseconds: 350));
  }

  Future<bool> playVoiceUrl(String url, {double playbackRate = 1.0}) async {
    await stopVoice();
    try {
      final audio = _JsAudio(url);
      audio.preload = 'auto';
      _applyNaturalPlaybackRate(audio, playbackRate);
      _voiceAudio = audio;
      await audio.play().toDart;
      if (_voiceAudio == audio && playbackRate != 1.0) {
        _applyNaturalPlaybackRate(audio, playbackRate);
      }
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<bool> playVoiceBytes(
    Uint8List bytes, {
    required String mimeType,
    double playbackRate = 1.0,
  }) async {
    await stopVoice();
    try {
      final blob = _JsBlob(
        <JSAny>[bytes.toJS].toJS,
        _JsBlobOptions(type: mimeType),
      );
      final blobUrl = _createObjectUrl(blob);
      _voiceBlobUrl = blobUrl;
      final audio = _JsAudio(blobUrl);
      audio.preload = 'auto';
      _applyNaturalPlaybackRate(audio, playbackRate);
      _voiceAudio = audio;
      await audio.play().toDart;
      if (_voiceAudio == audio && playbackRate != 1.0) {
        _applyNaturalPlaybackRate(audio, playbackRate);
      }
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<bool> playSfxBytes(
    Uint8List bytes, {
    required String mimeType,
  }) async {
    final slot = _sfxSlot;
    _sfxSlot = (_sfxSlot + 1) % _sfxPoolSize;

    try {
      _sfxPool[slot]?.pause();
    } catch (_) {}
    final oldUrl = _sfxBlobUrls[slot];
    _sfxBlobUrls[slot] = null;
    _revokeBlobLater(oldUrl, delay: const Duration(milliseconds: 350));

    try {
      final blob = _JsBlob(
        <JSAny>[bytes.toJS].toJS,
        _JsBlobOptions(type: mimeType),
      );
      final blobUrl = _createObjectUrl(blob);
      _sfxBlobUrls[slot] = blobUrl;
      final audio = _JsAudio(blobUrl);
      audio.preload = 'auto';
      _sfxPool[slot] = audio;
      await audio.play().toDart;
      return true;
    } catch (_) {
      return false;
    }
  }
}
