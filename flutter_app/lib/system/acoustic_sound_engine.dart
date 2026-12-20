import 'dart:math';
import 'dart:typed_data';

/// Short, offline interface sounds built from damped resonances and surface noise.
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

  // Each contact excites a material, not a series of pitched notes.
  // Onset (ms), resonance (Hz), decay constant (ms), impact, friction.
  static Uint8List buildCorrectChimeWav([int variation = 0]) => _surface([
    (0, 568 + 7 * variation, 33, .29, .036),
    (7, 338, 42, .13, .022),
  ], 208, seed: 31 + variation);

  static Uint8List buildWrongChimeWav([int variation = 0]) => _surface([
    (0, 243 + 4 * variation, 24, .26, .084),
    (23, 186, 27, .12, .07),
  ], 174, seed: 77 + variation);

  static Uint8List buildSoftTapWav() => _surface([
    (0, 417, 10, .145, .045),
  ], 62, seed: 9);

  static Uint8List buildPairMatchWav() => _surface([
    (0, 485, 16, .21, .044), (26, 756, 12, .098, .036),
  ], 106, seed: 20);

  static Uint8List buildTickWarningWav() => _surface([
    (0, 322, 14, .18, .07),
  ], 85, seed: 14);

  static Uint8List buildStatCardPopWav(int step) => _surface([
    (0, [395, 444, 471][step.clamp(0, 2)], 14, .13, .036),
  ], 86, seed: 11 + step);

  // Latch release, sliding lining and a muted stop.
  static Uint8List buildChestOpenFanfareWav() => _surface([
    (0, 816, 14, .19, .086), (32, 402, 25, .22, .052),
    (58, 275, 48, .05, .109), (191, 229, 34, .18, .046),
  ], 402, seed: 83);

  static Uint8List buildStreakIgniteWav() => _surface([
    (0, 260, 37, .08, .069), (49, 324, 58, .12, .14),
    (111, 477, 35, .089, .065),
  ], 365, seed: 42);

  static Uint8List buildLessonCompleteFanfareWav() => _surface([
    (0, 231, 62, .18, .051), (8, 461, 70, .225, .03),
    (27, 694, 50, .09, .018),
  ], 394, seed: 55);

  static Uint8List buildGoldenFanfareWav() => _surface([
    (0, 192, 65, .19, .046), (12, 384, 87, .21, .048),
    (17, 577, 70, .136, .02), (38, 961, 48, .049, .025),
  ], 498, seed: 97);

  static Uint8List _surface(List<(int, int, int, double, double)> contacts,
      int lengthMs, {required int seed}) {
    const rate = defaultSampleRate;
    const perMs = rate ~/ 1000;
    final mix = Float64List(lengthMs * perMs);
    final random = Random(seed);
    for (final (start, hz, decay, impact, friction) in contacts) {
      final offset = start * perMs;
      final frames = min(mix.length - offset, decay * perMs * 6);
      // Two low-pass states leave a soft band of friction without DC rumble.
      var smooth = 0.0;
      var slow = 0.0;
      var energy = 1.0;
      final loss = exp(-1 / (decay * perMs));
      final pulse = 2 * pi * hz / rate;
      for (var i = 0; i < frames; i++) {
        smooth += .37 * (random.nextDouble() * 2 - 1 - smooth);
        slow += .065 * (smooth - slow);
        final phase = pulse * i;
        final attack = min(1.0, i / (perMs * 2.4));
        final envelope = attack * (2 - attack) * energy;
        final body = sin(phase) + energy * (.24 * sin(phase * 2.73) +
            .13 * sin(phase * 4.19) * energy);
        final rub = (smooth - slow) * (1 + (1 - energy) * 2);
        mix[offset + i] += (body * impact + rub * friction) * envelope;
        energy *= loss;
      }
    }
    final pcm = ByteData(mix.length * 2);
    for (var i = 0; i < mix.length; i++) {
      final fade = min(1.0, (mix.length - i - 1) / (perMs * 12));
      final sample = mix[i] * fade;
      pcm.setInt16(i * 2, (30500 * sample / (1 + sample.abs())).round(), Endian.little);
    }
    return wrapPcm16ToWav(pcm.buffer.asUint8List());
  }
}
