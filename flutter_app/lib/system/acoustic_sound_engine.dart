import 'dart:math';
import 'dart:typed_data';

/// Pure-Dart procedural acoustic synthesizer & PCM16-to-WAV encoder.
/// Generates crisp, warm Marimba/Bell chimes matching Poland's Android AcousticSoundEngine
/// without requiring external binary audio assets.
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

  static Uint8List buildCorrectChimeWav() => _renderNotes([
        (523.25, 0.0, 0.14, 0.34), // C5
        (659.25, 0.08, 0.22, 0.38), // E5
        (783.99, 0.16, 0.28, 0.34), // G5
      ]);

  static Uint8List buildWrongChimeWav() => _renderNotes([
        (293.66, 0.0, 0.18, 0.32), // D4
        (233.08, 0.12, 0.28, 0.30), // Bb3
      ]);

  static Uint8List buildGoldenFanfareWav() => _renderNotes([
        (523.25, 0.00, 0.18, 0.32), // C5
        (659.25, 0.10, 0.20, 0.34), // E5
        (783.99, 0.20, 0.22, 0.36), // G5
        (1046.50, 0.32, 0.55, 0.42), // C6
      ]);

  static Uint8List buildPairMatchWav() => _renderNotes([
        (587.33, 0.0, 0.10, 0.28), // D5
        (880.00, 0.06, 0.16, 0.30), // A5
      ]);

  static Uint8List buildSoftTapWav() => _renderNotes([
        (440.0, 0.0, 0.045, 0.18),
      ]);

  static Uint8List buildTickWarningWav() => _renderNotes([
        (880.0, 0.0, 0.06, 0.22),
      ]);

  /// Notes tuple: (freqHz, startSec, durationSec, volume)
  static Uint8List _renderNotes(List<(double, double, double, double)> notes) {
    var totalSec = 0.0;
    for (final n in notes) {
      final end = n.$2 + n.$3;
      if (end > totalSec) totalSec = end;
    }
    final numSamples = (totalSec * defaultSampleRate).ceil();
    final mix = Float64List(numSamples);

    for (final (freq, start, dur, vol) in notes) {
      final sIdx = (start * defaultSampleRate).floor();
      final count = (dur * defaultSampleRate).floor();
      for (var i = 0; i < count; i++) {
        final idx = sIdx + i;
        if (idx >= numSamples) break;
        final t = i / defaultSampleRate;
        final env = (t < 0.01 ? t / 0.01 : 1.0) * exp(-t * (5.2 / dur));
        final tone = sin(2 * pi * freq * t) * 0.78 + sin(2 * pi * freq * 2.0 * t) * 0.22;
        mix[idx] += tone * env * vol;
      }
    }

    final pcm = ByteData(numSamples * 2);
    for (var i = 0; i < numSamples; i++) {
      final clamped = mix[i].clamp(-0.98, 0.98);
      pcm.setInt16(i * 2, (clamped * 32767).round(), Endian.little);
    }
    return wrapPcm16ToWav(pcm.buffer.asUint8List(), sampleRate: defaultSampleRate);
  }
}
