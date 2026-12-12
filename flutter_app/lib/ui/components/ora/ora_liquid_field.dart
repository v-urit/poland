import 'dart:math';
import 'dart:ui';

import '../animated_poland_panda.dart';
import '../panda/panda_mood_renderers.dart';
import 'ora_kinematics.dart';

/// Real-time audio telemetry for driving **Ora (اُرا)** as a living 3D Voice-AI orb.
///
/// Pass live microphone or TTS / Gemini Live audio frequency bands here and Ora's
/// liquid surface harmonics, internal volumetric caustics, and asymmetric fluid membrane
/// respond organically with real incompressible surface-tension physics.
class OraVoiceDrive {
  /// Overall normalized RMS loudness (`0.0..1.0`).
  final double amplitude;

  /// Low vocal frequencies (80–300 Hz): drives broad asymmetric mode-2/3 liquid swells.
  final double lowBand;

  /// Mid speech formants (300–2000 Hz): drives expressive directional mode-3/4 lobes.
  final double midBand;

  /// High sibilance/harmonics (2000–8000 Hz): drives fine mode-5 liquid ripples & caustic glow.
  final double highBand;

  /// Optional directional bias angle in radians (e.g., subtle pull toward speaker/listener).
  final double directionAngle;

  /// True when the Voice-AI is actively speaking (`false` = actively listening).
  final bool isSpeaking;

  const OraVoiceDrive({
    required this.amplitude,
    this.lowBand = 0.0,
    this.midBand = 0.0,
    this.highBand = 0.0,
    this.directionAngle = 0.0,
    this.isSpeaking = true,
  });

  static const OraVoiceDrive silent = OraVoiceDrive(amplitude: 0.0);

  /// Convenience factory when only a single RMS [level] (`0..1`) is available from an audio stream.
  factory OraVoiceDrive.fromLevel(
    double level, {
    double timePhase = 0.0,
    bool isSpeaking = true,
  }) {
    final a = level.clamp(0.0, 1.0);
    return OraVoiceDrive(
      amplitude: a,
      lowBand: (a * (0.78 + 0.22 * sin(timePhase * 2 * pi))).clamp(0.0, 1.0),
      midBand: (a * (0.72 + 0.28 * cos(timePhase * 3.14159 + 0.7))).clamp(0.0, 1.0),
      highBand: (a * (0.65 + 0.35 * sin(timePhase * 5.236 + 1.4))).clamp(0.0, 1.0),
      directionAngle: sin(timePhase * 1.618) * 0.9,
      isSpeaking: isSpeaking,
    );
  }
}

/// Pure, volume-conserving 3D spherical-harmonic liquid deformation field for **Ora (اُرا)**.
///
/// Inspired by Three.js vertex-displaced ferrofluid / mercury-pearl shaders:
/// instead of uniformly balloon-scaling a rigid circle, Ora expands and contracts
/// **anisotropically** across 4 interacting harmonic wave modes (`n = 2, 3, 4, 5`)
/// traveling at golden-ratio phase velocities so every swell on one side is naturally
/// balanced by gentle surface-tension contraction on adjacent axes.
class OraLiquidField {
  /// Mode-2 elliptical liquid swell amplitude & phase (broad organic stretch).
  final double amp2;
  final double phase2;

  /// Mode-3 trefoil asymmetric liquid lobe amplitude & phase (primary non-circular fluid character!).
  final double amp3;
  final double phase3;

  /// Mode-4 quatrefoil liquid ripple amplitude & phase (vocal formant undulation).
  final double amp4;
  final double phase4;

  /// Mode-5 delicate surface-tension capillary ripple amplitude & phase.
  final double amp5;
  final double phase5;

  /// Directional liquid bulge (subtle directional projection for vocal energy / listening lean).
  final double directionalPull;
  final double directionalAngle;

  /// Internal volumetric caustic flow angle & energy (`0..1`) for 3D fluid shading.
  final double innerFlowAngle;
  final double innerFlowEnergy;

  /// Translucent outer liquid membrane intensity (`0..1`) active during voice/listening/AI speech.
  final double membraneIntensity;

  /// Soft-body posture cues blended seamlessly into the fluid contour.
  final double topLift;
  final double bottomFlatten;
  final double cheekSwell;
  final double shearX;

  /// Exact area-preserving baseline factor so incompressible liquid maintains steady visual mass.
  final double baseScale;

  const OraLiquidField({
    required this.amp2,
    required this.phase2,
    required this.amp3,
    required this.phase3,
    required this.amp4,
    required this.phase4,
    required this.amp5,
    required this.phase5,
    required this.directionalPull,
    required this.directionalAngle,
    required this.innerFlowAngle,
    required this.innerFlowEnergy,
    required this.membraneIntensity,
    required this.topLift,
    required this.bottomFlatten,
    required this.cheekSwell,
    required this.shearX,
    required this.baseScale,
  });

  /// Computes a smooth, volume-conserving liquid deformation field from mood, rig clocks,
  /// soft-body kinematics, and optional real-time [voiceDrive] telemetry.
  factory OraLiquidField.compute({
    required PandaMood mood,
    required PandaRigState rig,
    required OraPoseKinematics kinematics,
    OraVoiceDrive? voiceDrive,
  }) {
    // Smooth continuous angular clocks using incommensurate ratios so liquid flow feels
    // endlessly organic and never snaps on cycle boundaries (every factor is an integer
    // multiple of its own repeating controller clock to guarantee C∞ wrap-around!).
    final b = rig.breathe * 2 * pi; // 5.4s slow deep liquid breath
    final s = rig.secondary * 2 * pi; // 8.4s dreamy drift
    final a = rig.action * 2 * pi; // mood-specific clock
    final p = rig.particle * 2 * pi; // 4.2s caustic current

    final bool hasLiveVoice = voiceDrive != null && voiceDrive.amplitude > 0.01;
    final double vAmp = hasLiveVoice ? voiceDrive.amplitude.clamp(0.0, 1.0) : 0.0;
    final double vLow = hasLiveVoice
        ? (voiceDrive.lowBand > 0 ? voiceDrive.lowBand : vAmp * 0.85).clamp(0.0, 1.0)
        : 0.0;
    final double vMid = hasLiveVoice
        ? (voiceDrive.midBand > 0 ? voiceDrive.midBand : vAmp * 0.78).clamp(0.0, 1.0)
        : 0.0;
    final double vHigh = hasLiveVoice
        ? (voiceDrive.highBand > 0 ? voiceDrive.highBand : vAmp * 0.65).clamp(0.0, 1.0)
        : 0.0;

    // High-surface-tension liquid mercury (جیوه) cohesion:
    // Mercury has ~6.5x the surface tension of water, so deformation is dominated by
    // taut, weighted mode-2 elliptical tension + subtle mode-3 organic shift, while
    // choppy high-frequency capillary ripples (mode-4 & mode-5) are tightly damped.
    double amp2 = 0.011;
    double amp3 = 0.0055;
    double amp4 = 0.0018;
    double amp5 = 0.0006;
    double dirPull = 0.0045;
    double innerEnergy = 0.26;
    double membrane = 0.0;
    double fluidExpand = 0.0;

    if (mood == PandaMood.speaking) {
      // Dense, cohesive mercury vocal resonance — taut elliptical swell without watery slosh
      final vocalWave = 0.5 + 0.5 * sin(a);
      final vocalWave2 = 0.5 + 0.5 * cos(p + 0.8);
      amp2 = 0.020 + vocalWave * 0.014;
      amp3 = 0.008 + vocalWave2 * 0.006;
      amp4 = 0.0026 + vocalWave * 0.0022;
      amp5 = 0.0010 + vocalWave2 * 0.0010;
      dirPull = 0.008 + vocalWave * 0.005;
      innerEnergy = 0.62 + vocalWave * 0.24;
      membrane = 0.55 + vocalWave * 0.26;
      fluidExpand = 0.007 + vocalWave * 0.009;
    } else if (mood == PandaMood.listening) {
      // Poised, high-tension mercury meniscus gently drawing acoustic energy inward
      final listenWave = 0.5 + 0.5 * sin(a);
      amp2 = 0.015 + listenWave * 0.010;
      amp3 = 0.0065 + listenWave * 0.0045;
      amp4 = 0.0022 + listenWave * 0.0018;
      amp5 = 0.0008 + listenWave * 0.0008;
      dirPull = 0.0065;
      innerEnergy = 0.50 + listenWave * 0.20;
      membrane = 0.44 + listenWave * 0.20;
      fluidExpand = 0.005 + listenWave * 0.006;
    } else if (mood == PandaMood.thinking) {
      // Heavy, deliberate mercury tension slowly shifting its center of mass
      amp2 = 0.015;
      amp3 = 0.0065;
      amp4 = 0.0018;
      amp5 = 0.0006;
      dirPull = 0.006;
      innerEnergy = 0.54;
      membrane = 0.16;
    } else if (mood.isCelebration) {
      // Weighted, glossy mercury bead pulsing warmly with joyEnergy, settling smoothly
      final joy = kinematics.joyEnergy;
      amp2 = 0.013 + joy * 0.014;
      amp3 = 0.0055 + joy * 0.0065;
      amp4 = 0.0018 + joy * 0.0024;
      amp5 = 0.0006 + joy * 0.0010;
      dirPull = 0.0055 + joy * 0.006;
      innerEnergy = 0.44 + joy * 0.36;
      membrane = joy * 0.26;
      fluidExpand = joy * 0.008;
    } else if (mood == PandaMood.approvingNod) {
      final joy = kinematics.joyEnergy;
      amp2 = 0.012 + joy * 0.010;
      amp3 = 0.0055 + joy * 0.0045;
      amp4 = 0.0016 + joy * 0.0016;
      amp5 = 0.0006;
      dirPull = 0.005;
      innerEnergy = 0.40 + joy * 0.24;
      membrane = joy * 0.18;
    } else if (mood.isDefeat) {
      // Dense, heavy liquid-metal droplet settling calmly
      amp2 = 0.013;
      amp3 = 0.0045;
      amp4 = 0.0012;
      amp5 = 0.0004;
      dirPull = 0.0040;
      innerEnergy = 0.20;
    } else if (mood == PandaMood.sleeping) {
      // Ultra-calm heavy mercury bead breathing almost imperceptibly
      amp2 = 0.013 + 0.004 * sin(a);
      amp3 = 0.0036;
      amp4 = 0.0010;
      amp5 = 0.0003;
      dirPull = 0.0028;
      innerEnergy = 0.16;
    } else if (mood == PandaMood.chillGaming) {
      // Smooth, cohesive liquid-metal sway
      amp2 = 0.015;
      amp3 = 0.0065;
      amp4 = 0.0018;
      amp5 = 0.0006;
      dirPull = 0.0055;
      innerEnergy = 0.46;
      membrane = 0.18;
    } else if (mood == PandaMood.surprised) {
      // Crisp, tight surface-tension impulse that recoils immediately
      final burst = kinematics.topLift * 10.0;
      amp2 = 0.013 + burst * 0.012;
      amp3 = 0.0055 + burst * 0.0055;
      amp4 = 0.0018 + burst * 0.0024;
      amp5 = 0.0007 + burst * 0.0010;
      dirPull = 0.0055;
      innerEnergy = 0.42 + burst * 0.24;
      membrane = (burst * 0.34).clamp(0.0, 0.42);
    } else if (mood == PandaMood.kungFu || mood == PandaMood.coolSunglasses) {
      // Taut, poised liquid-metal surface tension
      amp2 = 0.013;
      amp3 = 0.0055;
      amp4 = 0.0018;
      amp5 = 0.0006;
      dirPull = 0.005;
      innerEnergy = 0.46;
      membrane = mood == PandaMood.kungFu ? 0.20 : 0.10;
    } else {
      // eatingBamboo, peekingCurious: serene, cohesive mercury bead with subtle living tension
      amp2 = 0.011;
      amp3 = 0.0045;
      amp4 = 0.0014;
      amp5 = 0.0005;
      dirPull = 0.0040;
      innerEnergy = 0.30;
    }

    // Live Voice-AI telemetry drives cohesive mercury resonance directly from audio bands
    if (hasLiveVoice) {
      amp2 = max(amp2, 0.016) + vLow * 0.022;
      amp3 = max(amp3, 0.007) + vMid * 0.010;
      amp4 = max(amp4, 0.0022) + vMid * 0.0032 + vHigh * 0.0022;
      amp5 = max(amp5, 0.0009) + vHigh * 0.0026;
      dirPull = max(dirPull, 0.006) + vAmp * 0.009;
      innerEnergy = (innerEnergy + vAmp * 0.44).clamp(0.0, 1.0);
      membrane = max(membrane, 0.32 + vAmp * 0.50).clamp(0.0, 1.0);
      fluidExpand = max(fluidExpand, vLow * 0.012 + vAmp * 0.007);
    }

    // Strict mercury surface-tension caps: Ora always remains a heavy, cohesive ellipsoidal
    // liquid-metal bead and never develops triangular trefoil corners or watery lobes.
    amp2 = amp2.clamp(0.0, 0.038);
    amp3 = amp3.clamp(0.0, 0.016);
    amp4 = amp4.clamp(0.0, 0.007);
    amp5 = amp5.clamp(0.0, 0.0035);
    dirPull = dirPull.clamp(0.0, 0.015);

    // Weighted traveling phases using integer clock multiples (C∞ zero-snap wrap-around)
    final double phase2 = b * 1.0 + s * 1.0 + 0.40;
    final double phase3 = -p * 1.0 + s * 1.0 + 1.85;
    final double phase4 = p * 1.0 - b * 1.0 + 3.10;
    final double phase5 = a * 1.0 + s * 1.0 + 0.95;

    final double dirAngle = hasLiveVoice
        ? voiceDrive.directionAngle + sin(s) * 0.38
        : s * 1.0 + 0.55 * sin(b);

    // Exact area-preservation compensation: for r(θ) = R * (1 + Σ a_k cos(kθ + φ_k)),
    // average r² = R² * (1 + 0.5 * Σ a_k²). Dividing by sqrt(1 + 0.5 * Σ a_k²) keeps
    // liquid volume genuinely incompressible while letting lobes shift smoothly.
    final double harmonicEnergy =
        0.5 * (amp2 * amp2 + amp3 * amp3 + amp4 * amp4 + amp5 * amp5 + dirPull * dirPull);
    final double baseScale = (1.0 + fluidExpand) / sqrt(1.0 + harmonicEnergy);

    return OraLiquidField(
      amp2: amp2,
      phase2: phase2,
      amp3: amp3,
      phase3: phase3,
      amp4: amp4,
      phase4: phase4,
      amp5: amp5,
      phase5: phase5,
      directionalPull: dirPull,
      directionalAngle: dirAngle,
      innerFlowAngle: s * 1.0 + p * 1.0,
      innerFlowEnergy: innerEnergy.clamp(0.0, 1.0),
      membraneIntensity: membrane.clamp(0.0, 1.0),
      topLift: kinematics.topLift,
      bottomFlatten: kinematics.bottomFlatten,
      cheekSwell: kinematics.cheekSwell,
      shearX: kinematics.shearX,
      baseScale: baseScale,
    );
  }

  /// Evaluates the smooth anisotropic liquid radius multiplier at polar angle [theta] (`0..2π`).
  double sampleRadiusFactor(double theta, {double amplitudeScale = 1.0}) {
    final wave = amp2 * cos(2.0 * theta + phase2) +
        amp3 * cos(3.0 * theta + phase3) +
        amp4 * cos(4.0 * theta + phase4) +
        amp5 * cos(5.0 * theta + phase5) +
        directionalPull * cos(theta - directionalAngle);
    return baseScale * (1.0 + wave * amplitudeScale);
  }

  /// Evaluates the exact 2D liquid boundary point at angle [theta] including posture cues.
  Offset samplePoint(
    double theta, {
    required double radius,
    double amplitudeScale = 1.0,
    double radiusMultiplier = 1.0,
  }) {
    final cosT = cos(theta);
    final sinT = sin(theta);
    final rFactor = sampleRadiusFactor(theta, amplitudeScale: amplitudeScale) * radiusMultiplier;

    double rx = cosT * rFactor;
    double ry = sinT * rFactor;

    if (sinT < 0 && topLift > 0) {
      final topWeight = pow(-sinT, 1.75).toDouble();
      ry -= topLift * topWeight;
      rx *= (1.0 - topLift * 0.24 * topWeight);
    }

    if (sinT > 0) {
      final bottomWeight = pow(sinT, 2.0).toDouble();
      if (bottomFlatten > 0) {
        ry -= bottomFlatten * bottomWeight;
      }
      final sideBell = sinT * (cosT * cosT);
      final lowerSpread = bottomFlatten * 0.42 + cheekSwell;
      rx *= (1.0 + lowerSpread * sideBell);
    }

    if (shearX != 0.0) {
      rx += -ry * shearX;
    }

    return Offset(rx * radius, ry * radius);
  }

  /// Builds an ultra-silky closed Catmull-Rom cubic Bezier liquid contour (zero polygonal edges!).
  Path buildSmoothLiquidPath({
    required double radius,
    int controlPoints = 40,
    double amplitudeScale = 1.0,
    double radiusMultiplier = 1.0,
  }) {
    final pts = List<Offset>.generate(
      controlPoints,
      (i) => samplePoint(
        (i / controlPoints) * 2 * pi,
        radius: radius,
        amplitudeScale: amplitudeScale,
        radiusMultiplier: radiusMultiplier,
      ),
      growable: false,
    );

    final path = Path()..moveTo(pts[0].dx, pts[0].dy);
    const double tension = 1.0 / 6.0;
    for (int i = 0; i < controlPoints; i++) {
      final p0 = pts[(i - 1 + controlPoints) % controlPoints];
      final p1 = pts[i];
      final p2 = pts[(i + 1) % controlPoints];
      final p3 = pts[(i + 2) % controlPoints];

      final cp1 = Offset(
        p1.dx + (p2.dx - p0.dx) * tension,
        p1.dy + (p2.dy - p0.dy) * tension,
      );
      final cp2 = Offset(
        p2.dx - (p3.dx - p1.dx) * tension,
        p2.dy - (p3.dy - p1.dy) * tension,
      );
      path.cubicTo(cp1.dx, cp1.dy, cp2.dx, cp2.dy, p2.dx, p2.dy);
    }
    path.close();
    return path;
  }

  /// Measures directional anisotropy `(maxRadius - minRadius) / avgRadius` across [samples] angles.
  /// Pure circles return `0.0`; living asymmetric liquid fields return a clear positive spread.
  double measureAnisotropy({int samples = 64}) {
    double minR = double.infinity;
    double maxR = 0.0;
    double sumR = 0.0;
    for (int i = 0; i < samples; i++) {
      final r = sampleRadiusFactor((i / samples) * 2 * pi);
      if (r < minR) minR = r;
      if (r > maxR) maxR = r;
      sumR += r;
    }
    final avg = sumR / samples;
    return avg > 0 ? (maxR - minR) / avg : 0.0;
  }
}
