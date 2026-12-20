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

  // Frequency (Hz), onset and decay window (ms), amplitude.
  static Uint8List buildCorrectChimeWav() => _play([
    (659, 0, 155, .42), (988, 68, 238, .39), (494, 72, 196, .16),
  ], glass: .46);

  static Uint8List buildWrongChimeWav() => _play([
    (370, 0, 152, .34), (294, 90, 188, .31),
  ], bend: .08);

  static Uint8List buildLessonCompleteFanfareWav() => _play([
    (294, 0, 300, .29), (440, 0, 270, .28), (587, 103, 289, .32),
    (740, 202, 322, .31), (880, 351, 508, .38), (440, 355, 470, .23),
    (1109, 392, 423, .14),
  ], glass: .53);

  static Uint8List buildGoldenFanfareWav() => _play([
    (220, 0, 420, .3), (440, 0, 290, .31), (554, 90, 275, .27),
    (659, 182, 274, .27), (988, 278, 281, .24), (880, 414, 272, .24),
    (294, 560, 610, .28), (740, 562, 542, .25), (1175, 584, 590, .32),
    (1760, 692, 428, .09),
  ], glass: .76);

  static Uint8List buildStatCardPopWav(int step) =>
      _play([([440, 554, 659][step.clamp(0, 2)], 0, 137, .33)], bend: .15);

  static Uint8List buildChestOpenFanfareWav() => _play([
    (175, 0, 116, .4), (349, 36, 98, .16), (587, 160, 213, .25),
    (740, 212, 262, .27), (880, 268, 308, .25), (1175, 354, 427, .28),
    (1480, 427, 363, .15),
  ], glass: .95);

  static Uint8List buildStreakIgniteWav() => _play([
    (196, 0, 244, .31), (392, 64, 250, .28), (587, 132, 302, .31),
    (784, 248, 381, .31), (988, 275, 305, .17),
  ], bend: -.19, glass: .3);

  static Uint8List buildPairMatchWav() =>
      _play([(740, 0, 98, .27), (988, 41, 136, .23)], glass: .32);
  static Uint8List buildSoftTapWav() => _play([(520, 0, 54, .20)], bend: .41);
  static Uint8List buildTickWarningWav() =>
      _play([(784, 0, 83, .21), (392, 3, 92, .16)], bend: .12);

  static Uint8List _play(List<(int, int, int, double)> notes,
      {double glass = 0, double bend = .012}) {
    const rate = defaultSampleRate;
    const perMs = rate ~/ 1000;
    final end = notes.map((n) => n.$2 + n.$3).reduce(max);
    final mix = Float64List(perMs * (end + (glass > 0 ? 72 : 0)));
    for (final (hz, start, duration, level) in notes) {
      final length = duration * perMs;
      for (var i = 0; i < length; i++) {
        final t = i / rate;
        final u = i / length;
        final phase = 2 * pi * hz * (t + .018 * bend * (1 - exp(-t / .018)));
        final attack = min(1.0, t / .006);
        final env = attack * attack * (3 - 2 * attack) *
            exp(-3.1 * u) * min(1.0, (1 - u) * 9);
        final body = sin(phase) + .16 * sin(phase * 2) * exp(-15 * t);
        final air = .14 * sin(phase * 3.014) * exp(-21 * t) + .18 * sin(phase * 1.004);
        final sample = level * env * (body + glass * air);
        final k = start * perMs + i;
        mix[k] += sample;
        if (glass > 0) {
          mix[k + 43 * perMs] += .11 * glass * sample;
          mix[k + 71 * perMs] += .06 * glass * sample;
        }
      }
    }
    final pcm = ByteData(mix.length * 2);
    for (var i = 0; i < mix.length; i++) {
      final x = mix[i];
      pcm.setInt16(i * 2, (30500 * x / (1 + x.abs())).round(), Endian.little);
    }
    return wrapPcm16ToWav(pcm.buffer.asUint8List());
  }
}
