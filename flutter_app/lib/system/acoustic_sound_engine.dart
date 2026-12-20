import 'package:flutter/services.dart' show rootBundle;
import 'dart:typed_data';

/// Offline interface effects and a separate PCM wrapper for speech.
class AcousticSoundEngine {
  AcousticSoundEngine._();

  static const int defaultSampleRate = 24000;

  /// Wraps raw 16-bit signed little-endian mono PCM bytes into a standard WAV container.
  static Uint8List wrapPcm16ToWav(Uint8List pcmBytes, {int sampleRate = defaultSampleRate}) {
    final byteRate = sampleRate * 2; // 16-bit mono
    final dataLen = pcmBytes.length;
    final header = ByteData(44);
    // RIFF header
    header.setUint32(0, 0x52494646, Endian.big); // "RIFF"
    header.setUint32(4, 36 + dataLen, Endian.little);
    header.setUint32(8, 0x57415645, Endian.big); // "WAVE"
    // fmt chunk
    header.setUint32(12, 0x666D7420, Endian.big); // "fmt "
    header.setUint32(16, 16, Endian.little); // PCM
    header.setUint16(20, 1, Endian.little); // Linear PCM
    header.setUint16(22, 1, Endian.little); // Mono
    header.setUint32(24, sampleRate, Endian.little);
    header.setUint32(28, byteRate, Endian.little);
    header.setUint16(32, 2, Endian.little); // Block align
    header.setUint16(34, 16, Endian.little); // Bits per sample
    // data chunk
    header.setUint32(36, 0x64617461, Endian.big); // "data"
    header.setUint32(40, dataLen, Endian.little);

    final out = Uint8List(44 + dataLen);
    out.setRange(0, 44, header.buffer.asUint8List());
    out.setRange(44, 44 + dataLen, pcmBytes);
    return out;
  }

  /// Bundled PCM WAVs have a 44-byte header and use either 24 or 48 kHz.
  static int effectDurationMs(Uint8List wav) {
    final header = ByteData.sublistView(wav, 0, 44);
    final bytesPerSecond = header.getUint32(28, Endian.little);
    final dataBytes = header.getUint32(40, Endian.little);
    return dataBytes * 1000 ~/ bytesPerSecond;
  }

  static Future<Uint8List> loadEffect(String key) async {
    final data = await rootBundle.load('assets/feedback/$key.wav');
    return data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes);
  }
}
