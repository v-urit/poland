import 'dart:math';
import '../animated_poland_panda.dart';
import '../panda/panda_mood_renderers.dart';

/// Pure, deterministic 2.5D soft-body kinematics for **Ora (اُرا)**.
///
/// One-shot reactions (`approvingNod`, `disapprovingShake`, all 7 celebrations,
/// all 5 empathetic defeat states, and `surprised`) execute their complete
/// physical gesture smoothly over `t ∈ [0.0, 0.88]` and settle seamlessly into
/// calm, living breathing at `t = 1.0` — never looping robotically forever.
class OraPoseKinematics {
  /// Horizontal translation normalized to widget unit `u`.
  final double dx;

  /// Vertical translation normalized to widget unit `u` (negative = up).
  final double dy;

  /// Volume-preserving horizontal scale multiplier.
  final double scaleX;

  /// Volume-preserving vertical scale multiplier.
  final double scaleY;

  /// 2D head roll angle in radians.
  final double tiltRad;

  /// Elastic horizontal shear (-0.12..+0.12) giving animated follow-through.
  final double shearX;

  /// 2.5D head pitch in radians (+ = nodding down, - = tilting chin up).
  final double pitchRad;

  /// 2.5D head yaw in radians (0 = front-center, ±pi = facing away).
  final double yawRad;

  /// Organic upper-crown elongation (0..0.14) on jump / cheer / surprise.
  final double topLift;

  /// Soft gravity-cushioned base flattening (0..0.14) on landing / nod / rest.
  final double bottomFlatten;

  /// Soft lower-side cheek/jowl bloom (-0.05..+0.12) when beaming happily.
  final double cheekSwell;

  /// Acoustic voice-pulse envelope (0..1) used by speaking & listening.
  final double voicePulse;

  /// Expressive celebratory/approval lift (0..1) for eye arches & rim luminance.
  final double joyEnergy;

  const OraPoseKinematics({
    this.dx = 0.0,
    this.dy = 0.0,
    this.scaleX = 1.0,
    this.scaleY = 1.0,
    this.tiltRad = 0.0,
    this.shearX = 0.0,
    this.pitchRad = 0.0,
    this.yawRad = 0.0,
    this.topLift = 0.0,
    this.bottomFlatten = 0.0,
    this.cheekSwell = 0.0,
    this.voicePulse = 0.0,
    this.joyEnergy = 0.0,
  });

  /// Smooth ease-in-out cubic curve on `[0, 1]`.
  static double _smoothstep(double x) {
    final t = x.clamp(0.0, 1.0);
    return t * t * (3.0 - 2.0 * t);
  }

  /// Smooth bell bump `0 -> 1 -> 0` over `[start, end]`.
  static double _bell(double t, double start, double end) {
    if (t <= start || t >= end) return 0.0;
    final local = (t - start) / (end - start);
    return sin(local * pi);
  }

  static double _lerp(double a, double b, double f) => a + (b - a) * f;

  /// Smoothly settles a one-shot reaction pose into calm, living breathing
  /// during the final settle window (`t ∈ [0.84, 1.0]`).
  static OraPoseKinematics _settleToLivingRest({
    required OraPoseKinematics active,
    required double t,
    required double breathe,
    required double secondary,
    double restDy = 0.0,
    double restPitch = 0.0,
    double restTilt = 0.0,
    double restFlatten = 0.024,
    double restCheek = 0.022,
    double restJoy = 0.25,
  }) {
    final blend = _smoothstep((t - 0.84) / 0.16);
    if (blend <= 0.0) return active;

    final calmDy = restDy + breathe * 0.009;
    final calmSx = 1.0 + breathe * 0.012;
    final calmSy = 1.0 - breathe * 0.009;
    final calmTilt = restTilt + secondary * 0.016;
    final calmYaw = secondary * 0.032;
    final calmPitch = restPitch - breathe * 0.015;

    return OraPoseKinematics(
      dx: _lerp(active.dx, 0.0, blend),
      dy: _lerp(active.dy, calmDy, blend),
      scaleX: _lerp(active.scaleX, calmSx, blend),
      scaleY: _lerp(active.scaleY, calmSy, blend),
      tiltRad: _lerp(active.tiltRad, calmTilt, blend),
      shearX: _lerp(active.shearX, 0.0, blend),
      pitchRad: _lerp(active.pitchRad, calmPitch, blend),
      yawRad: _lerp(active.yawRad, calmYaw, blend),
      topLift: _lerp(active.topLift, 0.0, blend),
      bottomFlatten: _lerp(active.bottomFlatten, restFlatten + max(0.0, breathe) * 0.008, blend),
      cheekSwell: _lerp(active.cheekSwell, restCheek, blend),
      voicePulse: active.voicePulse,
      joyEnergy: _lerp(active.joyEnergy, restJoy, blend),
    );
  }

  /// Computes organic 2.5D kinematics for any [mood] and normalized [rig] clocks.
  static OraPoseKinematics compute({
    required PandaMood mood,
    required PandaRigState rig,
  }) {
    final breathe = sin(rig.breathe * 2 * pi);
    final t = rig.action.clamp(0.0, 1.0);
    final action = sin(t * 2 * pi);
    final secondary = sin(rig.secondary * 2 * pi);

    switch (mood) {
      case PandaMood.eatingBamboo:
        return OraPoseKinematics(
          dy: breathe * 0.010,
          scaleX: 1.0 + breathe * 0.015,
          scaleY: 1.0 - breathe * 0.011,
          tiltRad: secondary * 0.018,
          yawRad: secondary * 0.045,
          pitchRad: -breathe * 0.018,
          bottomFlatten: 0.018 + max(0.0, breathe) * 0.010,
          cheekSwell: 0.010,
        );

      case PandaMood.thinking:
        final sway = sin(rig.secondary * 2 * pi);
        return OraPoseKinematics(
          dx: sway * 0.008,
          dy: breathe * 0.009,
          scaleX: 1.0 + action * 0.012,
          scaleY: 1.0 - action * 0.010,
          tiltRad: sway * 0.048,
          shearX: sway * 0.018,
          yawRad: sway * 0.14,
          pitchRad: -0.15 + cos(t * 2 * pi) * 0.025,
          topLift: 0.012,
          bottomFlatten: 0.016,
        );

      case PandaMood.speaking:
        final a = t * 2 * pi;
        final rawVoice = 0.72 * sin(a) + 0.28 * sin(a * 2.0 + 0.65);
        final voicePulse = (rawVoice * 0.5 + 0.5).clamp(0.0, 1.0);
        // Zero uniform balloon scaling: OraLiquidField drives true asymmetric fluid expansion!
        return OraPoseKinematics(
          dy: -voicePulse * 0.010,
          scaleX: 1.0,
          scaleY: 1.0,
          tiltRad: secondary * 0.018,
          pitchRad: -voicePulse * 0.036 + sin(a) * 0.016,
          yawRad: secondary * 0.035,
          topLift: voicePulse * 0.018,
          cheekSwell: voicePulse * 0.016,
          voicePulse: voicePulse,
        );

      case PandaMood.listening:
        final voicePulse = sin(t * 2 * pi) * 0.5 + 0.5;
        // Zero uniform balloon scaling: OraLiquidField pulls liquid tension asymmetrically!
        return OraPoseKinematics(
          dy: -0.004 - voicePulse * 0.005,
          scaleX: 1.0,
          scaleY: 1.0,
          tiltRad: 0.028 + secondary * 0.014,
          pitchRad: 0.022 + sin(t * 2 * pi) * 0.024,
          cheekSwell: 0.012 + voicePulse * 0.010,
          voicePulse: voicePulse,
        );

      // =====================================================================
      // ONE-SHOT IN-LESSON APPROVAL & DISAPPROVAL REACTIONS
      // =====================================================================

      case PandaMood.approvingNod:
        // Warm human-like double head-nod ("آره، دقیقاً!") -> settles calmly breathing
        final nod1 = pow(_bell(t, 0.04, 0.38), 1.25).toDouble();
        final nod2 = pow(_bell(t, 0.40, 0.74), 1.25).toDouble();
        final nodDepth = nod1 + nod2 * 0.80;
        final upLift = _bell(t, 0.32, 0.46) * 0.45 + _bell(t, 0.68, 0.84) * 0.35;
        final active = OraPoseKinematics(
          dy: nodDepth * 0.038 - upLift * 0.016,
          scaleX: 1.0 + nodDepth * 0.058 - upLift * 0.022,
          scaleY: 1.0 - nodDepth * 0.052 + upLift * 0.028,
          tiltRad: sin(t * 2 * pi) * 0.024,
          pitchRad: nodDepth * 0.38 - upLift * 0.10,
          yawRad: secondary * 0.025,
          topLift: upLift * 0.030,
          bottomFlatten: 0.024 + nodDepth * 0.072,
          cheekSwell: 0.028 + nodDepth * 0.032,
          joyEnergy: (0.35 + nodDepth * 0.40).clamp(0.0, 1.0),
        );
        return _settleToLivingRest(
          active: active,
          t: t,
          breathe: breathe,
          secondary: secondary,
          restCheek: 0.024,
          restJoy: 0.22,
        );

      case PandaMood.disapprovingShake:
        // Kind, unmistakable 2.5D horizontal head-shake ("نه، این یکی نشد") -> calm rest
        final shake1 = _bell(t, 0.04, 0.30); // left
        final shake2 = _bell(t, 0.28, 0.56); // right
        final shake3 = _bell(t, 0.54, 0.78); // soft left
        final yaw = (-shake1 * 0.36) + (shake2 * 0.34) - (shake3 * 0.20);
        final mag = yaw.abs();
        final active = OraPoseKinematics(
          dx: yaw * 0.11,
          dy: 0.014 + mag * 0.024,
          scaleX: 1.0 + mag * 0.052,
          scaleY: 1.0 - mag * 0.042,
          tiltRad: -yaw * 0.26,
          shearX: yaw * 0.18,
          yawRad: yaw,
          pitchRad: 0.09 + mag * 0.06,
          bottomFlatten: 0.032 + mag * 0.055,
          cheekSwell: 0.010,
          joyEnergy: 0.0,
        );
        return _settleToLivingRest(
          active: active,
          t: t,
          breathe: breathe,
          secondary: secondary,
          restDy: 0.016,
          restPitch: 0.08,
          restTilt: -0.025,
          restFlatten: 0.038,
          restCheek: 0.008,
          restJoy: 0.0,
        );

      // =====================================================================
      // 7 DISTINCT ONE-SHOT JOYFUL CELEBRATIONS -> SETTLE INTO CALM SMILING REST
      // =====================================================================

      case PandaMood.happyJump:
        double dy = 0.0;
        double sx = 1.0;
        double sy = 1.0;
        double topLift = 0.0;
        double bottomFlat = 0.025;
        double pitch = 0.0;
        double joy = 0.50;

        if (t < 0.18) {
          final c = _bell(t, 0.0, 0.20);
          dy = c * 0.052;
          sx = 1.0 + c * 0.115;
          sy = 1.0 - c * 0.105;
          bottomFlat = 0.025 + c * 0.105;
          pitch = c * 0.14;
        } else if (t < 0.66) {
          final hop = _bell(t, 0.16, 0.68);
          final eased = pow(hop, 0.75).toDouble();
          dy = -eased * 0.108;
          sx = 1.0 - eased * 0.082;
          sy = 1.0 + eased * 0.096;
          topLift = eased * 0.115;
          bottomFlat = 0.0;
          pitch = -eased * 0.16;
          joy = 0.50 + eased * 0.50;
        } else {
          final land = _bell(t, 0.64, 0.88);
          dy = land * 0.042;
          sx = 1.0 + land * 0.095;
          sy = 1.0 - land * 0.085;
          bottomFlat = 0.025 + land * 0.092;
          pitch = land * 0.12;
          joy = 0.50 + land * 0.22;
        }
        return _settleToLivingRest(
          active: OraPoseKinematics(
            dy: dy,
            scaleX: sx,
            scaleY: sy,
            tiltRad: sin(t * 2 * pi) * 0.060,
            pitchRad: pitch,
            topLift: topLift,
            bottomFlatten: bottomFlat,
            cheekSwell: 0.045 + joy * 0.04,
            joyEnergy: joy,
          ),
          t: t,
          breathe: breathe,
          secondary: secondary,
          restPitch: -0.04,
          restCheek: 0.045,
          restJoy: 0.45,
        );

      case PandaMood.happyNod:
        final beat1 = _bell(t, 0.02, 0.42);
        final beat2 = _bell(t, 0.44, 0.84);
        final nodDown = pow(beat1, 1.15).toDouble() + pow(beat2, 1.15).toDouble() * 0.90;
        final bounceUp =
            _bell(t, 0.34, 0.52) * 0.85 + _bell(t, 0.74, 0.90) * 0.55 + _bell(t, 0.0, 0.10) * 0.45;
        return _settleToLivingRest(
          active: OraPoseKinematics(
            dy: nodDown * 0.036 - bounceUp * 0.054,
            scaleX: 1.0 + nodDown * 0.082 - bounceUp * 0.050,
            scaleY: 1.0 - nodDown * 0.072 + bounceUp * 0.062,
            tiltRad: sin(t * 2 * pi) * 0.050,
            pitchRad: nodDown * 0.36 - bounceUp * 0.22,
            topLift: bounceUp * 0.070,
            bottomFlatten: 0.02 + nodDown * 0.092,
            cheekSwell: 0.052 + nodDown * 0.048,
            joyEnergy: (0.55 + nodDown * 0.45).clamp(0.0, 1.0),
          ),
          t: t,
          breathe: breathe,
          secondary: secondary,
          restPitch: -0.04,
          restCheek: 0.048,
          restJoy: 0.45,
        );

      case PandaMood.happyWiggle:
        final env = _bell(t, 0.0, 0.88);
        // Smooth silky side-to-side joyful sway (zero sharp abs-cusp hops!)
        final sway = sin(t * 2.0 * pi) * env;
        final hop = (0.5 - 0.5 * cos(t * 2.0 * pi)) * env;
        final squash = (1.0 - hop) * env;
        return _settleToLivingRest(
          active: OraPoseKinematics(
            dx: sway * 0.056,
            dy: -hop * 0.048 + 0.012 * env,
            scaleX: 1.0 + squash * 0.056 - hop * 0.036,
            scaleY: 1.0 - squash * 0.048 + hop * 0.046,
            tiltRad: sway * 0.14,
            shearX: sway * 0.075,
            yawRad: sway * 0.22,
            pitchRad: -hop * 0.08,
            topLift: hop * 0.055,
            bottomFlatten: 0.02 + squash * 0.055,
            cheekSwell: 0.048 + hop * 0.026,
            joyEnergy: 0.60 + hop * 0.40,
          ),
          t: t,
          breathe: breathe,
          secondary: secondary,
          restPitch: -0.04,
          restCheek: 0.048,
          restJoy: 0.48,
        );

      case PandaMood.happyBounceDouble:
        final hop1 = _bell(t, 0.03, 0.31);
        final hop2 = _bell(t, 0.32, 0.61);
        final bloom = _bell(t, 0.61, 0.88);
        final activeHop = max(hop1, hop2);
        final betweenSquash = _bell(t, 0.25, 0.37);
        return _settleToLivingRest(
          active: OraPoseKinematics(
            dy: -activeHop * 0.088 + betweenSquash * 0.035 - bloom * 0.015,
            scaleX: 1.0 - activeHop * 0.068 + betweenSquash * 0.105 + bloom * 0.075,
            scaleY: 1.0 + activeHop * 0.082 - betweenSquash * 0.095 + bloom * 0.035,
            tiltRad: (hop1 * 0.09 - hop2 * 0.09) + sin(t * 6 * pi) * bloom * 0.042,
            shearX: (hop1 - hop2) * 0.05,
            pitchRad: -activeHop * 0.14 - bloom * 0.08 + betweenSquash * 0.14,
            topLift: activeHop * 0.10,
            bottomFlatten: betweenSquash * 0.11 + 0.018,
            cheekSwell: 0.04 + bloom * 0.085,
            joyEnergy: (0.55 + max(activeHop, bloom) * 0.45).clamp(0.0, 1.0),
          ),
          t: t,
          breathe: breathe,
          secondary: secondary,
          restPitch: -0.04,
          restCheek: 0.050,
          restJoy: 0.48,
        );

      case PandaMood.happySpinCheer:
        double yaw = 0.0;
        double dy = 0.0;
        double sx = 1.0;
        double sy = 1.0;
        double shear = 0.0;
        double topLift = 0.0;
        double bottomFlat = 0.02;
        double tilt = 0.0;
        double joy = 0.58;

        if (t < 0.14) {
          final prep = _bell(t, 0.0, 0.16);
          dy = prep * 0.036;
          sx = 1.0 + prep * 0.085;
          sy = 1.0 - prep * 0.078;
          bottomFlat = 0.02 + prep * 0.085;
          yaw = -prep * 0.24;
          tilt = -prep * 0.08;
        } else if (t < 0.66) {
          final spinProgress = _smoothstep((t - 0.14) / 0.52);
          yaw = spinProgress * 2 * pi;
          final airtime = sin(spinProgress * pi);
          dy = -airtime * 0.088;
          sx = 1.0 - airtime * 0.055;
          sy = 1.0 + airtime * 0.072;
          topLift = airtime * 0.088;
          bottomFlat = 0.0;
          shear = sin(spinProgress * 2 * pi) * 0.068;
          tilt = sin(spinProgress * pi) * 0.095;
          joy = 0.58 + airtime * 0.42;
        } else {
          final land = _bell(t, 0.64, 0.88);
          dy = land * 0.042;
          sx = 1.0 + land * 0.098;
          sy = 1.0 - land * 0.086;
          bottomFlat = 0.02 + land * 0.096;
          joy = 0.58 + land * 0.34;
        }
        return _settleToLivingRest(
          active: OraPoseKinematics(
            dy: dy,
            scaleX: sx,
            scaleY: sy,
            tiltRad: tilt,
            shearX: shear,
            yawRad: yaw,
            pitchRad: -0.06,
            topLift: topLift,
            bottomFlatten: bottomFlat,
            cheekSwell: 0.05 + joy * 0.035,
            joyEnergy: joy,
          ),
          t: t,
          breathe: breathe,
          secondary: secondary,
          restPitch: -0.04,
          restCheek: 0.048,
          restJoy: 0.48,
        );

      case PandaMood.happyFloat:
        final lift = _bell(t, 0.0, 0.88);
        final rock = sin(t * 2.2 * pi) * lift;
        return _settleToLivingRest(
          active: OraPoseKinematics(
            dx: rock * 0.028,
            dy: -lift * 0.082,
            scaleX: 1.0 + lift * 0.052,
            scaleY: 1.0 + lift * 0.045,
            tiltRad: rock * 0.105,
            shearX: rock * 0.042,
            pitchRad: -lift * 0.16,
            yawRad: rock * 0.14,
            topLift: lift * 0.068,
            cheekSwell: 0.05 + lift * 0.065,
            joyEnergy: 0.65 + lift * 0.35,
          ),
          t: t,
          breathe: breathe,
          secondary: secondary,
          restDy: -0.012,
          restPitch: -0.05,
          restCheek: 0.052,
          restJoy: 0.52,
        );

      case PandaMood.happyPeekCheer:
        double dy = 0.0;
        double sx = 1.0;
        double sy = 1.0;
        double topLift = 0.0;
        double bottomFlat = 0.02;
        double pitch = 0.0;
        double tilt = 0.0;
        double joy = 0.50;

        if (t < 0.26) {
          final duck = _bell(t, 0.0, 0.30);
          dy = duck * 0.072;
          sx = 1.0 + duck * 0.125;
          sy = 1.0 - duck * 0.125;
          bottomFlat = 0.02 + duck * 0.12;
          pitch = duck * 0.22;
        } else if (t < 0.72) {
          final pop = _bell(t, 0.24, 0.74);
          final eased = pow(pop, 0.68).toDouble();
          dy = -eased * 0.088;
          sx = 1.0 - eased * 0.058 + sin((t - 0.26) * 2 * pi) * 0.018;
          sy = 1.0 + eased * 0.082;
          topLift = eased * 0.10;
          bottomFlat = 0.0;
          pitch = -eased * 0.16;
          tilt = sin((t - 0.26) * 2 * pi) * 0.085 * eased;
          joy = 0.55 + eased * 0.45;
        } else {
          final settle = _bell(t, 0.70, 0.88);
          dy = settle * 0.032;
          sx = 1.0 + settle * 0.075;
          sy = 1.0 - settle * 0.068;
          bottomFlat = 0.02 + settle * 0.075;
        }
        return _settleToLivingRest(
          active: OraPoseKinematics(
            dy: dy,
            scaleX: sx,
            scaleY: sy,
            tiltRad: tilt,
            shearX: tilt * 0.45,
            pitchRad: pitch,
            topLift: topLift,
            bottomFlatten: bottomFlat,
            cheekSwell: 0.045 + joy * 0.055,
            joyEnergy: joy,
          ),
          t: t,
          breathe: breathe,
          secondary: secondary,
          restPitch: -0.04,
          restCheek: 0.048,
          restJoy: 0.48,
        );

      // =====================================================================
      // 4 ADDITIONAL EMPATHETIC / REVERSE ONE-SHOT REACTIONS + noHappy
      // =====================================================================

      case PandaMood.sadSigh:
        // Soft upward inhale -> slow weighted downward exhale droop -> quiet empathetic rest
        final inhale = _bell(t, 0.02, 0.34);
        final exhale = _smoothstep((t - 0.30) / 0.42);
        final active = OraPoseKinematics(
          dy: -inhale * 0.026 + exhale * 0.052,
          scaleX: 1.0 - inhale * 0.036 + exhale * 0.072,
          scaleY: 1.0 + inhale * 0.052 - exhale * 0.078,
          tiltRad: -exhale * 0.075,
          pitchRad: -inhale * 0.12 + exhale * 0.24,
          topLift: inhale * 0.055,
          bottomFlatten: 0.02 + exhale * 0.095,
          cheekSwell: exhale * 0.025,
        );
        return _settleToLivingRest(
          active: active,
          t: t,
          breathe: breathe,
          secondary: secondary,
          restDy: 0.034,
          restPitch: 0.16,
          restTilt: -0.055,
          restFlatten: 0.078,
          restCheek: 0.012,
          restJoy: 0.0,
        );

      case PandaMood.sadDroop:
        // Gentle slow chin-drop & sympathetic head tilt -> quiet supportive rest
        final drop = _smoothstep((t - 0.05) / 0.52);
        final softRecovery = _bell(t, 0.56, 0.86) * 0.18;
        final active = OraPoseKinematics(
          dy: drop * 0.044 - softRecovery * 0.015,
          scaleX: 1.0 + drop * 0.048,
          scaleY: 1.0 - drop * 0.052,
          tiltRad: -drop * 0.125,
          shearX: -drop * 0.042,
          pitchRad: drop * 0.36 - softRecovery * 0.14,
          yawRad: -drop * 0.10,
          bottomFlatten: 0.025 + drop * 0.085,
        );
        return _settleToLivingRest(
          active: active,
          t: t,
          breathe: breathe,
          secondary: secondary,
          restDy: 0.032,
          restPitch: 0.22,
          restTilt: -0.085,
          restFlatten: 0.075,
          restCheek: 0.010,
          restJoy: 0.0,
        );

      case PandaMood.sadWobble:
        // Slow sympathetic side-to-side wobble ("ای وای، نزدیک بود!") -> calm upright settle
        final env = _bell(t, 0.02, 0.86);
        final rock = sin(t * 2.5 * pi) * env;
        final active = OraPoseKinematics(
          dx: rock * 0.046,
          dy: 0.024 * env + rock.abs() * 0.018,
          scaleX: 1.0 + env * 0.040,
          scaleY: 1.0 - env * 0.042,
          tiltRad: rock * 0.145,
          shearX: rock * 0.075,
          yawRad: rock * 0.18,
          pitchRad: 0.14 * env,
          bottomFlatten: 0.03 + env * 0.058,
        );
        return _settleToLivingRest(
          active: active,
          t: t,
          breathe: breathe,
          secondary: secondary,
          restDy: 0.022,
          restPitch: 0.11,
          restTilt: -0.035,
          restFlatten: 0.052,
          restCheek: 0.010,
          restJoy: 0.0,
        );

      case PandaMood.sadShrink:
        // Shy cushioned tuck downward + brief side glance -> rises halfway back encouragingly
        final tuck = _bell(t, 0.04, 0.62);
        final peekUp = _smoothstep((t - 0.54) / 0.32);
        final active = OraPoseKinematics(
          dy: tuck * 0.068 + (1.0 - tuck) * peekUp * 0.020,
          scaleX: 1.0 + tuck * 0.105,
          scaleY: 1.0 - tuck * 0.115,
          tiltRad: -tuck * 0.085,
          yawRad: tuck * 0.26 * (1.0 - peekUp * 0.85),
          pitchRad: tuck * 0.26 + peekUp * 0.08,
          bottomFlatten: 0.03 + tuck * 0.105,
        );
        return _settleToLivingRest(
          active: active,
          t: t,
          breathe: breathe,
          secondary: secondary,
          restDy: 0.022,
          restPitch: 0.09,
          restTilt: -0.03,
          restFlatten: 0.055,
          restCheek: 0.012,
          restJoy: 0.0,
        );

      case PandaMood.noHappy:
        // One-shot soft dip & empathetic lean -> settles into gentle calm rest
        final dip = _bell(t, 0.04, 0.64);
        final active = OraPoseKinematics(
          dy: 0.024 + dip * 0.030,
          scaleX: 1.02 + dip * 0.045,
          scaleY: 0.975 - dip * 0.045,
          tiltRad: -0.045 - dip * 0.055,
          pitchRad: 0.12 + dip * 0.14,
          bottomFlatten: 0.055 + dip * 0.055,
        );
        return _settleToLivingRest(
          active: active,
          t: t,
          breathe: breathe,
          secondary: secondary,
          restDy: 0.026,
          restPitch: 0.13,
          restTilt: -0.045,
          restFlatten: 0.062,
          restCheek: 0.008,
          restJoy: 0.0,
        );

      case PandaMood.peekingCurious:
        return OraPoseKinematics(
          dx: secondary * 0.015,
          dy: breathe * 0.010,
          scaleX: 1.0 + breathe * 0.013,
          scaleY: 1.0 - breathe * 0.009,
          tiltRad: secondary * 0.058,
          shearX: secondary * 0.024,
          yawRad: secondary * 0.16,
          pitchRad: -0.03,
          bottomFlatten: 0.018,
        );

      case PandaMood.kungFu:
        // Calm, steady heroic breathing — zero rapid pulse jitter!
        return OraPoseKinematics(
          dy: -0.006 + action * 0.008,
          scaleX: 1.014 + action * 0.014,
          scaleY: 0.992 - action * 0.012,
          tiltRad: secondary * 0.020,
          pitchRad: 0.04,
          bottomFlatten: 0.024,
        );

      case PandaMood.coolSunglasses:
        return OraPoseKinematics(
          dy: -0.004 + breathe * 0.009,
          scaleX: 1.0 + breathe * 0.011,
          scaleY: 1.0 - breathe * 0.008,
          tiltRad: secondary * 0.018,
          yawRad: secondary * 0.055,
          bottomFlatten: 0.015,
        );

      case PandaMood.chillGaming:
        // Silky C∞ weightless float groove — completely removes the sharp abs(sin) bounce!
        final groove = 0.5 - 0.5 * cos(t * 2 * pi);
        return OraPoseKinematics(
          dx: secondary * 0.015,
          dy: -groove * 0.020 + 0.008,
          scaleX: 1.0 + (1.0 - groove) * 0.022,
          scaleY: 1.0 - (1.0 - groove) * 0.018,
          tiltRad: secondary * 0.048,
          shearX: secondary * 0.022,
          pitchRad: groove * 0.045 - 0.022,
          bottomFlatten: (1.0 - groove) * 0.028,
        );

      case PandaMood.surprised:
        // One-shot crisp pop-up surprise -> settles into attentive wide-eyed rest
        final pop = _bell(t, 0.0, 0.68);
        final active = OraPoseKinematics(
          dy: -0.012 - pop * 0.050,
          scaleX: 1.01 + pop * 0.042,
          scaleY: 1.02 + pop * 0.064,
          pitchRad: -0.06 - pop * 0.10,
          topLift: pop * 0.080,
        );
        return _settleToLivingRest(
          active: active,
          t: t,
          breathe: breathe,
          secondary: secondary,
          restDy: -0.006,
          restPitch: -0.04,
          restCheek: 0.015,
          restJoy: 0.0,
        );

      case PandaMood.sleeping:
        final slowBreath = sin(t * 2 * pi);
        return OraPoseKinematics(
          dy: 0.036 + slowBreath * 0.006,
          scaleX: 1.028 + slowBreath * 0.018,
          scaleY: 0.958 - slowBreath * 0.014,
          tiltRad: 0.038,
          pitchRad: 0.12,
          bottomFlatten: 0.075 + slowBreath * 0.012,
        );
    }
  }
}
