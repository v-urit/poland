import 'dart:math' as math;
import 'dart:typed_data';

/// Local acoustic observations only. Never converts pitch or speed into a grade.
class SpeechTrace {
  final double seconds;
  final List<double> contour;
  final double pauseShare;
  final String? problem;
  const SpeechTrace(this.seconds, this.contour, this.pauseShare, [this.problem]);

  bool get valid => problem == null;

  static SpeechTrace measure(Uint8List pcm, int rate) {
    const quiet = SpeechTrace(0, [], 0, 'صدا کوتاه یا خیلی آرام بود. نزدیک‌تر به میکروفون دوباره بگو.');
    if (rate < 8000 || rate > 48000 || pcm.length < rate * .28) return quiet;
    final bytes = ByteData.sublistView(pcm);
    // Downsample to 8 kHz for a bounded pitch search over 40 ms frames.
    final samples = Float64List(math.min(120000, pcm.length * 4000 ~/ rate));
    var clipped = 0;
    for (var i = 0; i < samples.length; i++) {
      final start = i * rate ~/ 8000;
      final end = (i + 1) * rate ~/ 8000;
      var total = 0.0;
      for (var k = start; k < end; k++) {
        final x = bytes.getInt16(2*k, Endian.little);
        total += x;
        if (x.abs() >= 32750) clipped++;
      }
      samples[i] = total / ((end-start)*32768);
    }
    if (clipped > pcm.length * .006) {
      return const SpeechTrace(0, [], 0, 'صدا بیش از حد بلند است. کمی از میکروفون فاصله بگیر.');
    }
    final levels = <double>[];
    for (var start = 0; start + 320 <= samples.length; start += 160) {
      var mean = 0.0;
      for (var k = start; k < start+320; k++) { mean += samples[k]; }
      mean /= 320;
      var power = 0.0;
      for (var k = start; k < start+320; k++) {
        final v = samples[k] - mean;
        power += v*v;
      }
      levels.add(math.sqrt(power / 320));
    }
    if (levels.isEmpty) return quiet;
    final sorted = [...levels]..sort();
    final peak = sorted[(sorted.length * .97).floor()];
    if (peak < .007) return quiet;
    final threshold = math.max(.003, peak * .1);
    final begin = levels.indexWhere((v) => v >= threshold);
    final end = levels.lastIndexWhere((v) => v >= threshold);
    if (end-begin < 5) return quiet;

    final pitches = <double>[];
    final frame = Float64List(320);
    var gaps = 0, run = 0;
    for (var i = begin; i <= end; i++) {
      if (levels[i] < threshold) {
        run++;
        continue;
      }
      if (run >= 7) gaps += run;
      run = 0;
      final offset = i*160;
      var mean = 0.0;
      for (var j = 0; j < 320; j++) { mean += samples[offset+j]; }
      for (var j = 0; j < 320; j++) { frame[j] = samples[offset+j] - mean/320; }
      var best = .56, lag = 0;
      // Normalized autocorrelation. Prefer the shortest strong period over its multiples.
      for (var d = 18; d <= 110; d++) {
        double dot = 0, aa = 0, bb = 0;
        for (var j = d; j < 320; j++) {
          final a = frame[j], b = frame[j-d];
          dot += a*b;
          aa += a*a;
          bb += b*b;
        }
        final score = dot / math.sqrt(aa*bb + 1e-16) - d*.0008;
        if (score > best) { best = score; lag = d; }
      }
      if (lag > 0) pitches.add(8000/lag);
    }
    if (pitches.length < 5) {
      return const SpeechTrace(0, [], 0, 'گفتار واضح نبود. در محیط آرام‌تر دوباره ضبط کن.');
    }
    // Normalize to the speaker's own median so voice range is not penalized.
    double median(List<double> values) => (values..sort())[values.length ~/ 2];
    final center = median([...pitches]);
    final bins = math.min(12, pitches.length ~/ 2);
    final shape = List<double>.generate(bins, (i) {
      final f = median(pitches.sublist(i*pitches.length~/bins, (i+1)*pitches.length~/bins));
      return (12*math.log(f/center)/math.ln2).clamp(-8,8).toDouble();
    });
    return SpeechTrace((end-begin+2)*.02, shape, gaps/(end-begin+1));
  }

  double get ending {
    if (contour.length < 5) return 0;
    final n = contour.length;
    return (contour[n-1]+contour[n-2]-contour[n-4]-contour[n-5])/2;
  }

  List<String> compare(SpeechTrace reference) {
    if (!valid || !reference.valid) return [];
    final ratio = seconds / reference.seconds;
    return [
      if (seconds > .5 && reference.seconds > .5)
        ratio > 1.32 ? 'مدت گفتارت بیشتر بود. این بار کمی پیوسته‌تر بگو.'
            : ratio < .76 ? 'زودتر از نمونه تمام کردی. کمی آرام‌تر بگو.'
            : 'مدت گفتارت به نمونه نزدیک بود.',
      if (pauseShare > reference.pauseShare + .15) 'بین بخش‌های جمله مکث بیشتری داشتی.',
      if (seconds > .65 && reference.seconds > .65 && (ending - reference.ending).abs() > 2.5)
        if (reference.ending > 1.8) 'در نمونه، زیر و بمی صدا در پایان بالاتر می‌رود.'
        else if (reference.ending < -1.8) 'در نمونه، زیر و بمی صدا در پایان پایین می‌آید.'
        else 'پایان جمله در نمونه یکنواخت‌تر است.',
    ];
  }
}
