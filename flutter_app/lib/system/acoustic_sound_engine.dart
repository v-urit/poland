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

  static Uint8List buildCorrectChimeWav() => _renderLayeredNotes([
        (freq: 523.25, start: 0.00, dur: 0.16, vol: 0.30, glide: 1.0, shimmer: false), // C5
        (freq: 659.25, start: 0.07, dur: 0.22, vol: 0.32, glide: 1.0, shimmer: false), // E5
        (freq: 783.99, start: 0.14, dur: 0.30, vol: 0.32, glide: 1.0, shimmer: true), // G5
      ]);

  static Uint8List buildWrongChimeWav() => _renderLayeredNotes([
        (freq: 293.66, start: 0.00, dur: 0.18, vol: 0.30, glide: 0.96, shimmer: false), // D4
        (freq: 233.08, start: 0.12, dur: 0.28, vol: 0.28, glide: 0.94, shimmer: false), // Bb3
      ]);

  /// Bright, upbeat joyful fanfare played right when a regular lesson finishes.
  static Uint8List buildLessonCompleteFanfareWav() => _renderLayeredNotes([
        // Warm rising arpeggio
        (freq: 523.25, start: 0.00, dur: 0.16, vol: 0.26, glide: 1.0, shimmer: false), // C5
        (freq: 659.25, start: 0.08, dur: 0.18, vol: 0.28, glide: 1.0, shimmer: false), // E5
        (freq: 783.99, start: 0.16, dur: 0.20, vol: 0.30, glide: 1.0, shimmer: false), // G5
        (freq: 880.00, start: 0.25, dur: 0.22, vol: 0.28, glide: 1.0, shimmer: false), // A5
        // Climax chord + sparkling overtone
        (freq: 261.63, start: 0.34, dur: 0.72, vol: 0.22, glide: 1.0, shimmer: false), // C4 bass warmth
        (freq: 392.00, start: 0.34, dur: 0.68, vol: 0.18, glide: 1.0, shimmer: false), // G4 fifth
        (freq: 659.25, start: 0.34, dur: 0.68, vol: 0.20, glide: 1.0, shimmer: true), // E5 third
        (freq: 1046.50, start: 0.34, dur: 0.78, vol: 0.34, glide: 0.96, shimmer: true), // C6 lead
        // Playful celesta double-sparkle tail
        (freq: 1318.51, start: 0.48, dur: 0.38, vol: 0.16, glide: 1.0, shimmer: true), // E6
        (freq: 1567.98, start: 0.58, dur: 0.48, vol: 0.14, glide: 1.0, shimmer: true), // G6
      ]);

  /// Grand golden mastery fanfare played when a lesson turns gold (4/4).
  static Uint8List buildGoldenFanfareWav() => _renderLayeredNotes([
        (freq: 349.23, start: 0.00, dur: 0.18, vol: 0.24, glide: 1.0, shimmer: false), // F4
        (freq: 440.00, start: 0.08, dur: 0.18, vol: 0.26, glide: 1.0, shimmer: false), // A4
        (freq: 523.25, start: 0.16, dur: 0.20, vol: 0.28, glide: 1.0, shimmer: false), // C5
        (freq: 698.46, start: 0.24, dur: 0.22, vol: 0.30, glide: 1.0, shimmer: false), // F5
        (freq: 880.00, start: 0.33, dur: 0.24, vol: 0.28, glide: 1.0, shimmer: false), // A5
        // Lush F-major + Lydian shimmer climax
        (freq: 349.23, start: 0.42, dur: 0.88, vol: 0.22, glide: 1.0, shimmer: false), // F4
        (freq: 523.25, start: 0.42, dur: 0.82, vol: 0.18, glide: 1.0, shimmer: false), // C5
        (freq: 880.00, start: 0.42, dur: 0.82, vol: 0.20, glide: 1.0, shimmer: true), // A5
        (freq: 1046.50, start: 0.42, dur: 0.86, vol: 0.26, glide: 0.96, shimmer: true), // C6
        (freq: 1396.91, start: 0.54, dur: 0.72, vol: 0.20, glide: 1.0, shimmer: true), // F6 sparkle
      ]);

  /// Crisp melodic marimba pop-bloop played as each post-lesson stat card lands.
  static Uint8List buildStatCardPopWav(int step) {
    const pitches = [1046.50, 1318.51, 1567.98]; // C6 -> E6 -> G6
    final safeStep = step < 0 ? 0 : (step > 2 ? 2 : step);
    final baseFreq = pitches[safeStep];
    return _renderLayeredNotes([
      (freq: baseFreq * 0.5, start: 0.00, dur: 0.14, vol: 0.16, glide: 0.82, shimmer: false),
      (freq: baseFreq, start: 0.00, dur: 0.20, vol: 0.32, glide: 0.74, shimmer: true),
    ]);
  }

  /// Magical chest anticipation ticks + sparkling emerald/gold gem reveal chord.
  static Uint8List buildChestOpenFanfareWav() => _renderLayeredNotes([
        // Two playful wood-clasp rattle ticks
        (freq: 440.00, start: 0.00, dur: 0.06, vol: 0.18, glide: 0.88, shimmer: false),
        (freq: 554.37, start: 0.10, dur: 0.06, vol: 0.20, glide: 0.90, shimmer: false),
        // Lid bursts open with ascending sparkle arpeggio
        (freq: 587.33, start: 0.22, dur: 0.20, vol: 0.26, glide: 1.0, shimmer: false), // D5
        (freq: 783.99, start: 0.29, dur: 0.22, vol: 0.28, glide: 1.0, shimmer: false), // G5
        (freq: 987.77, start: 0.36, dur: 0.25, vol: 0.28, glide: 1.0, shimmer: true), // B5
        (freq: 1174.66, start: 0.43, dur: 0.68, vol: 0.30, glide: 0.96, shimmer: true), // D6
        (freq: 1567.98, start: 0.50, dur: 0.72, vol: 0.24, glide: 1.0, shimmer: true), // G6
        (freq: 392.00, start: 0.43, dur: 0.74, vol: 0.20, glide: 1.0, shimmer: false), // G4 bloom
      ]);

  /// Warm ascending ember ignition chime for Day-1 / Comeback / Freeze streak sparks.
  static Uint8List buildStreakIgniteWav() => _renderLayeredNotes(
        [
          (freq: 293.66, start: 0.04, dur: 0.24, vol: 0.24, glide: 0.92, shimmer: false), // D4
          (freq: 440.00, start: 0.12, dur: 0.26, vol: 0.26, glide: 1.0, shimmer: false), // A4
          (freq: 587.33, start: 0.20, dur: 0.34, vol: 0.28, glide: 1.0, shimmer: true), // D5
          (freq: 739.99, start: 0.28, dur: 0.42, vol: 0.26, glide: 1.0, shimmer: true), // F#5
          (freq: 880.00, start: 0.36, dur: 0.74, vol: 0.32, glide: 0.97, shimmer: true), // A5
          (freq: 1174.66, start: 0.46, dur: 0.62, vol: 0.20, glide: 1.0, shimmer: true), // D6
        ],
        warmWhooshSec: 0.26,
      );

  static Uint8List buildPairMatchWav() => _renderLayeredNotes([
        (freq: 587.33, start: 0.0, dur: 0.11, vol: 0.26, glide: 1.0, shimmer: false), // D5
        (freq: 880.00, start: 0.06, dur: 0.18, vol: 0.28, glide: 1.0, shimmer: true), // A5
      ]);

  static Uint8List buildSoftTapWav() => _renderLayeredNotes([
        (freq: 440.0, start: 0.0, dur: 0.045, vol: 0.18, glide: 0.92, shimmer: false),
      ]);

  static Uint8List buildTickWarningWav() => _renderLayeredNotes([
        (freq: 880.0, start: 0.0, dur: 0.06, vol: 0.22, glide: 1.0, shimmer: false),
      ]);

  /// Multi-harmonic synthesis with soft attack, exponential decay, pitch glide, and celesta shimmer.
  static Uint8List _renderLayeredNotes(
    List<({double freq, double start, double dur, double vol, double glide, bool shimmer})> notes, {
    double warmWhooshSec = 0.0,
  }) {
    var totalSec = warmWhooshSec;
    for (final n in notes) {
      final end = n.start + n.dur;
      if (end > totalSec) totalSec = end;
    }
    final numSamples = max(1, (totalSec * defaultSampleRate).ceil());
    final mix = Float64List(numSamples);

    if (warmWhooshSec > 0) {
      final whooshCount = (warmWhooshSec * defaultSampleRate).floor();
      var lp = 0.0;
      var seed = 0x5A17C0DE;
      for (var i = 0; i < whooshCount && i < numSamples; i++) {
        seed = (seed * 1664525 + 1013904223) & 0x7fffffff;
        final white = (seed / 0x3fffffff) - 1.0;
        final progress = i / whooshCount;
        // Soft low-passed swell rising into the ignition note
        final alpha = 0.06 + 0.18 * progress;
        lp = lp + alpha * (white - lp);
        final env = sin(pi * progress) * 0.14;
        mix[i] += lp * env;
      }
    }

    for (final n in notes) {
      final sIdx = (n.start * defaultSampleRate).floor();
      final count = (n.dur * defaultSampleRate).floor();
      var phase = 0.0;
      final glideWindow = min(0.026, n.dur * 0.35);

      for (var i = 0; i < count; i++) {
        final idx = sIdx + i;
        if (idx >= numSamples) break;
        final t = i / defaultSampleRate;
        final attack = t < 0.008 ? t / 0.008 : 1.0;
        final env = attack * exp(-t * (4.4 / n.dur));

        final fMult = (n.glide != 1.0 && t < glideWindow)
            ? n.glide + (1.0 - n.glide) * (t / glideWindow)
            : 1.0;
        final instFreq = n.freq * fMult;
        phase += (2 * pi * instFreq) / defaultSampleRate;

        // Warm marimba/celesta blend: fundamental + octave + soft 3rd harmonic
        var wave = sin(phase) * 0.72 +
            sin(phase * 2.0) * 0.21 +
            sin(phase * 3.0) * 0.07;

        if (n.shimmer) {
          // Subtle detuned bell sparkle overtone modulated softly
          final shimmerBeat = 0.85 + 0.15 * cos(2 * pi * 5.5 * t);
          wave += sin(phase * 2.008) * 0.10 * shimmerBeat * exp(-t * 3.0);
        }

        mix[idx] += wave * env * n.vol;
      }
    }

    final pcm = ByteData(numSamples * 2);
    for (var i = 0; i < numSamples; i++) {
      // Soft knee limiting so rich chords never clip harshly
      final raw = mix[i];
      final limited = raw / (1.0 + raw.abs() * 0.25);
      final clamped = limited.clamp(-0.98, 0.98);
      pcm.setInt16(i * 2, (clamped * 32767).round(), Endian.little);
    }
    return wrapPcm16ToWav(pcm.buffer.asUint8List(), sampleRate: defaultSampleRate);
  }
}
