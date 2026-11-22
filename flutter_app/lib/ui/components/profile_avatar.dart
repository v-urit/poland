import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';
import 'package:flutter/material.dart';
import '../theme/poland_colors.dart';

enum _HairStyle {
  shortParted,
  curlyAfro,
  longWavy,
  sleekBob,
  highBun,
  sideSwept,
  buzzCut,
  twinBraids,
  pompadour,
  hijabWrap,
}

enum _Accessory {
  none,
  roundGlasses,
  rectGlasses,
  sunglasses,
  beanie,
  cap,
  headphones,
  scarf,
}

enum _FacialHair {
  none,
  trimmedBeard,
  mustache,
}

enum _MouthStyle {
  warmSmile,
  cheerfulGrin,
  calmSmile,
  friendlyOpen,
  confidentSmirk,
}

enum _BgPattern {
  softHalo,
  diagonalWave,
  orbitRings,
  cornerArcs,
  starburstDots,
}

class ProfileAvatarPreset {
  final String id;
  final String labelFa;
  final Color bgTop;
  final Color bgBottom;
  final Color accentColor;
  final _BgPattern bgPattern;
  final Color skinTone;
  final Color hairColor;
  final Color shirtColor;
  final _HairStyle hairStyle;
  final _Accessory accessory;
  final _FacialHair facialHair;
  final _MouthStyle mouthStyle;
  final bool winking;
  final bool hasEarrings;

  const ProfileAvatarPreset({
    required this.id,
    required this.labelFa,
    required this.bgTop,
    required this.bgBottom,
    required this.accentColor,
    required this.bgPattern,
    required this.skinTone,
    required this.hairColor,
    required this.shirtColor,
    required this.hairStyle,
    required this.accessory,
    required this.facialHair,
    required this.mouthStyle,
    this.winking = false,
    this.hasEarrings = false,
  });
}

/// Catalog of 40 distinct built-in server-side default profile avatars.
/// Every single preset has a unique background palette and distinct face/hair/accessory design
/// with ZERO rosy-cheek blush circles.
class ProfileAvatarCatalog {
  ProfileAvatarCatalog._();

  static const int presetCount = 40;

  static final List<ProfileAvatarPreset> presets = List<ProfileAvatarPreset>.unmodifiable([
    // 01–10
    const ProfileAvatarPreset(
      id: 'preset:01', labelFa: 'آواتار ۱',
      bgTop: Color(0xFF0EA5E9), bgBottom: Color(0xFF0369A1), accentColor: Color(0xFF7DD3FC), bgPattern: _BgPattern.softHalo,
      skinTone: Color(0xFFF3CFAF), hairColor: Color(0xFF1F242D), shirtColor: Color(0xFFF8FAFC),
      hairStyle: _HairStyle.shortParted, accessory: _Accessory.none, facialHair: _FacialHair.none, mouthStyle: _MouthStyle.warmSmile,
    ),
    const ProfileAvatarPreset(
      id: 'preset:02', labelFa: 'آواتار ۲',
      bgTop: Color(0xFF10B981), bgBottom: Color(0xFF047857), accentColor: Color(0xFFA7F3D0), bgPattern: _BgPattern.orbitRings,
      skinTone: Color(0xFFE7BA92), hairColor: Color(0xFF3E2723), shirtColor: Color(0xFFFEF3C7),
      hairStyle: _HairStyle.longWavy, accessory: _Accessory.roundGlasses, facialHair: _FacialHair.none, mouthStyle: _MouthStyle.cheerfulGrin, hasEarrings: true,
    ),
    const ProfileAvatarPreset(
      id: 'preset:03', labelFa: 'آواتار ۳',
      bgTop: Color(0xFFF59E0B), bgBottom: Color(0xFFB45309), accentColor: Color(0xFFFDE68A), bgPattern: _BgPattern.diagonalWave,
      skinTone: Color(0xFF8D5524), hairColor: Color(0xFF1A1412), shirtColor: Color(0xFF1E3A8A),
      hairStyle: _HairStyle.curlyAfro, accessory: _Accessory.headphones, facialHair: _FacialHair.trimmedBeard, mouthStyle: _MouthStyle.friendlyOpen,
    ),
    const ProfileAvatarPreset(
      id: 'preset:04', labelFa: 'آواتار ۴',
      bgTop: Color(0xFF8B5CF6), bgBottom: Color(0xFF5B21B6), accentColor: Color(0xFFDDD6FE), bgPattern: _BgPattern.cornerArcs,
      skinTone: Color(0xFFFAD7BC), hairColor: Color(0xFF9A3412), shirtColor: Color(0xFF0F766E),
      hairStyle: _HairStyle.highBun, accessory: _Accessory.none, facialHair: _FacialHair.none, mouthStyle: _MouthStyle.calmSmile, hasEarrings: true,
    ),
    const ProfileAvatarPreset(
      id: 'preset:05', labelFa: 'آواتار ۵',
      bgTop: Color(0xFFEC4899), bgBottom: Color(0xFF9D174D), accentColor: Color(0xFFFBCFE8), bgPattern: _BgPattern.starburstDots,
      skinTone: Color(0xFFD6A074), hairColor: Color(0xFF1E1B18), shirtColor: Color(0xFFE0F2FE),
      hairStyle: _HairStyle.hijabWrap, accessory: _Accessory.none, facialHair: _FacialHair.none, mouthStyle: _MouthStyle.warmSmile,
    ),
    const ProfileAvatarPreset(
      id: 'preset:06', labelFa: 'آواتار ۶',
      bgTop: Color(0xFF14B8A6), bgBottom: Color(0xFF115E59), accentColor: Color(0xFF99F6E4), bgPattern: _BgPattern.softHalo,
      skinTone: Color(0xFFC68652), hairColor: Color(0xFF27211E), shirtColor: Color(0xFFF97316),
      hairStyle: _HairStyle.pompadour, accessory: _Accessory.sunglasses, facialHair: _FacialHair.mustache, mouthStyle: _MouthStyle.confidentSmirk,
    ),
    const ProfileAvatarPreset(
      id: 'preset:07', labelFa: 'آواتار ۷',
      bgTop: Color(0xFFEF4444), bgBottom: Color(0xFF991B1B), accentColor: Color(0xFFFECACA), bgPattern: _BgPattern.orbitRings,
      skinTone: Color(0xFFF7DEC8), hairColor: Color(0xFFD97706), shirtColor: Color(0xFF1F2937),
      hairStyle: _HairStyle.sleekBob, accessory: _Accessory.rectGlasses, facialHair: _FacialHair.none, mouthStyle: _MouthStyle.warmSmile,
    ),
    const ProfileAvatarPreset(
      id: 'preset:08', labelFa: 'آواتار ۸',
      bgTop: Color(0xFF6366F1), bgBottom: Color(0xFF312E81), accentColor: Color(0xFFC7D2FE), bgPattern: _BgPattern.diagonalWave,
      skinTone: Color(0xFF6F4124), hairColor: Color(0xFF141210), shirtColor: Color(0xFF22C55E),
      hairStyle: _HairStyle.buzzCut, accessory: _Accessory.beanie, facialHair: _FacialHair.trimmedBeard, mouthStyle: _MouthStyle.cheerfulGrin,
    ),
    const ProfileAvatarPreset(
      id: 'preset:09', labelFa: 'آواتار ۹',
      bgTop: Color(0xFF84CC16), bgBottom: Color(0xFF3F6212), accentColor: Color(0xFFD9F99D), bgPattern: _BgPattern.cornerArcs,
      skinTone: Color(0xFFEBC29C), hairColor: Color(0xFF4B2C20), shirtColor: Color(0xFF6D28D9),
      hairStyle: _HairStyle.twinBraids, accessory: _Accessory.none, facialHair: _FacialHair.none, mouthStyle: _MouthStyle.friendlyOpen, winking: true,
    ),
    const ProfileAvatarPreset(
      id: 'preset:10', labelFa: 'آواتار ۱۰',
      bgTop: Color(0xFF334155), bgBottom: Color(0xFF0F172A), accentColor: Color(0xFF94A3B8), bgPattern: _BgPattern.starburstDots,
      skinTone: Color(0xFFDFB086), hairColor: Color(0xFFCBD5E1), shirtColor: Color(0xFF0284C7),
      hairStyle: _HairStyle.sideSwept, accessory: _Accessory.rectGlasses, facialHair: _FacialHair.trimmedBeard, mouthStyle: _MouthStyle.calmSmile,
    ),
    // 11–20
    const ProfileAvatarPreset(
      id: 'preset:11', labelFa: 'آواتار ۱۱',
      bgTop: Color(0xFFF97316), bgBottom: Color(0xFFC2410C), accentColor: Color(0xFFFED7AA), bgPattern: _BgPattern.softHalo,
      skinTone: Color(0xFFF5D3B4), hairColor: Color(0xFF2C1E1A), shirtColor: Color(0xFF047857),
      hairStyle: _HairStyle.sideSwept, accessory: _Accessory.cap, facialHair: _FacialHair.none, mouthStyle: _MouthStyle.cheerfulGrin,
    ),
    const ProfileAvatarPreset(
      id: 'preset:12', labelFa: 'آواتار ۱۲',
      bgTop: Color(0xFF06B6D4), bgBottom: Color(0xFF155E75), accentColor: Color(0xFFA5F3FC), bgPattern: _BgPattern.orbitRings,
      skinTone: Color(0xFFA46A41), hairColor: Color(0xFF1B1615), shirtColor: Color(0xFFFDE047),
      hairStyle: _HairStyle.highBun, accessory: _Accessory.roundGlasses, facialHair: _FacialHair.none, mouthStyle: _MouthStyle.warmSmile, hasEarrings: true,
    ),
    const ProfileAvatarPreset(
      id: 'preset:13', labelFa: 'آواتار ۱۳',
      bgTop: Color(0xFFD946EF), bgBottom: Color(0xFF86198F), accentColor: Color(0xFFF5D0FE), bgPattern: _BgPattern.diagonalWave,
      skinTone: Color(0xFFF8DFCA), hairColor: Color(0xFF1E293B), shirtColor: Color(0xFFF43F5E),
      hairStyle: _HairStyle.longWavy, accessory: _Accessory.headphones, facialHair: _FacialHair.none, mouthStyle: _MouthStyle.confidentSmirk,
    ),
    const ProfileAvatarPreset(
      id: 'preset:14', labelFa: 'آواتار ۱۴',
      bgTop: Color(0xFF22C55E), bgBottom: Color(0xFF166534), accentColor: Color(0xFFBBF7D0), bgPattern: _BgPattern.cornerArcs,
      skinTone: Color(0xFFE0B289), hairColor: Color(0xFF5C3A21), shirtColor: Color(0xFF1D4ED8),
      hairStyle: _HairStyle.shortParted, accessory: _Accessory.scarf, facialHair: _FacialHair.mustache, mouthStyle: _MouthStyle.warmSmile,
    ),
    const ProfileAvatarPreset(
      id: 'preset:15', labelFa: 'آواتار ۱۵',
      bgTop: Color(0xFFEAB308), bgBottom: Color(0xFF854D0E), accentColor: Color(0xFFFEF08A), bgPattern: _BgPattern.starburstDots,
      skinTone: Color(0xFF7C4A28), hairColor: Color(0xFF120F0E), shirtColor: Color(0xFFE11D48),
      hairStyle: _HairStyle.sleekBob, accessory: _Accessory.sunglasses, facialHair: _FacialHair.none, mouthStyle: _MouthStyle.confidentSmirk, hasEarrings: true,
    ),
    const ProfileAvatarPreset(
      id: 'preset:16', labelFa: 'آواتار ۱۶',
      bgTop: Color(0xFF3B82F6), bgBottom: Color(0xFF1E3A8A), accentColor: Color(0xFFBFDBFE), bgPattern: _BgPattern.softHalo,
      skinTone: Color(0xFFEFCAAB), hairColor: Color(0xFF7C2D12), shirtColor: Color(0xFFF59E0B),
      hairStyle: _HairStyle.curlyAfro, accessory: _Accessory.rectGlasses, facialHair: _FacialHair.none, mouthStyle: _MouthStyle.friendlyOpen,
    ),
    const ProfileAvatarPreset(
      id: 'preset:17', labelFa: 'آواتار ۱۷',
      bgTop: Color(0xFFF43F5E), bgBottom: Color(0xFF881337), accentColor: Color(0xFFFECDD3), bgPattern: _BgPattern.orbitRings,
      skinTone: Color(0xFFD29B70), hairColor: Color(0xFF271B16), shirtColor: Color(0xFF0D9488),
      hairStyle: _HairStyle.hijabWrap, accessory: _Accessory.roundGlasses, facialHair: _FacialHair.none, mouthStyle: _MouthStyle.calmSmile,
    ),
    const ProfileAvatarPreset(
      id: 'preset:18', labelFa: 'آواتار ۱۸',
      bgTop: Color(0xFF059669), bgBottom: Color(0xFF064E3B), accentColor: Color(0xFF6EE7B7), bgPattern: _BgPattern.diagonalWave,
      skinTone: Color(0xFFF4D1B2), hairColor: Color(0xFFB45309), shirtColor: Color(0xFF334155),
      hairStyle: _HairStyle.pompadour, accessory: _Accessory.none, facialHair: _FacialHair.trimmedBeard, mouthStyle: _MouthStyle.warmSmile,
    ),
    const ProfileAvatarPreset(
      id: 'preset:19', labelFa: 'آواتار ۱۹',
      bgTop: Color(0xFF7C3AED), bgBottom: Color(0xFF4C1D95), accentColor: Color(0xFFC4B5FD), bgPattern: _BgPattern.cornerArcs,
      skinTone: Color(0xFFBA7E51), hairColor: Color(0xFF1F1917), shirtColor: Color(0xFF38BDF8),
      hairStyle: _HairStyle.buzzCut, accessory: _Accessory.headphones, facialHair: _FacialHair.none, mouthStyle: _MouthStyle.cheerfulGrin,
    ),
    const ProfileAvatarPreset(
      id: 'preset:20', labelFa: 'آواتار ۲۰',
      bgTop: Color(0xFFEA580C), bgBottom: Color(0xFF7C2D12), accentColor: Color(0xFFFDBA74), bgPattern: _BgPattern.starburstDots,
      skinTone: Color(0xFFFCE0C8), hairColor: Color(0xFF475569), shirtColor: Color(0xFF0F766E),
      hairStyle: _HairStyle.sleekBob, accessory: _Accessory.scarf, facialHair: _FacialHair.none, mouthStyle: _MouthStyle.warmSmile, hasEarrings: true,
    ),
    // 21–30
    const ProfileAvatarPreset(
      id: 'preset:21', labelFa: 'آواتار ۲۱',
      bgTop: Color(0xFF0284C7), bgBottom: Color(0xFF0C4A6E), accentColor: Color(0xFFBAE6FD), bgPattern: _BgPattern.softHalo,
      skinTone: Color(0xFFE6BA95), hairColor: Color(0xFF1E1B4B), shirtColor: Color(0xFFEC4899),
      hairStyle: _HairStyle.twinBraids, accessory: _Accessory.beanie, facialHair: _FacialHair.none, mouthStyle: _MouthStyle.cheerfulGrin,
    ),
    const ProfileAvatarPreset(
      id: 'preset:22', labelFa: 'آواتار ۲۲',
      bgTop: Color(0xFF65A30D), bgBottom: Color(0xFF365314), accentColor: Color(0xFFBEF264), bgPattern: _BgPattern.orbitRings,
      skinTone: Color(0xFF8C5630), hairColor: Color(0xFF181412), shirtColor: Color(0xFFF8FAFC),
      hairStyle: _HairStyle.shortParted, accessory: _Accessory.roundGlasses, facialHair: _FacialHair.mustache, mouthStyle: _MouthStyle.calmSmile,
    ),
    const ProfileAvatarPreset(
      id: 'preset:23', labelFa: 'آواتار ۲۳',
      bgTop: Color(0xFFC026D3), bgBottom: Color(0xFF701A75), accentColor: Color(0xFFF0ABFC), bgPattern: _BgPattern.diagonalWave,
      skinTone: Color(0xFFF6D4B8), hairColor: Color(0xFF78350F), shirtColor: Color(0xFF0284C7),
      hairStyle: _HairStyle.longWavy, accessory: _Accessory.sunglasses, facialHair: _FacialHair.none, mouthStyle: _MouthStyle.warmSmile,
    ),
    const ProfileAvatarPreset(
      id: 'preset:24', labelFa: 'آواتار ۲۴',
      bgTop: Color(0xFF0D9488), bgBottom: Color(0xFF134E4A), accentColor: Color(0xFF5EEAD4), bgPattern: _BgPattern.cornerArcs,
      skinTone: Color(0xFFD59D73), hairColor: Color(0xFF111827), shirtColor: Color(0xFFEAB308),
      hairStyle: _HairStyle.sideSwept, accessory: _Accessory.none, facialHair: _FacialHair.trimmedBeard, mouthStyle: _MouthStyle.friendlyOpen,
    ),
    const ProfileAvatarPreset(
      id: 'preset:25', labelFa: 'آواتار ۲۵',
      bgTop: Color(0xFFDC2626), bgBottom: Color(0xFF7F1D1D), accentColor: Color(0xFFFCA5A5), bgPattern: _BgPattern.starburstDots,
      skinTone: Color(0xFFECC5A4), hairColor: Color(0xFFD97706), shirtColor: Color(0xFF1E293B),
      hairStyle: _HairStyle.highBun, accessory: _Accessory.scarf, facialHair: _FacialHair.none, mouthStyle: _MouthStyle.warmSmile, winking: true,
    ),
    const ProfileAvatarPreset(
      id: 'preset:26', labelFa: 'آواتار ۲۶',
      bgTop: Color(0xFF4F46E5), bgBottom: Color(0xFF1E1B4B), accentColor: Color(0xFFA5B4FC), bgPattern: _BgPattern.softHalo,
      skinTone: Color(0xFF6B3E22), hairColor: Color(0xFF171413), shirtColor: Color(0xFF10B981),
      hairStyle: _HairStyle.curlyAfro, accessory: _Accessory.cap, facialHair: _FacialHair.none, mouthStyle: _MouthStyle.cheerfulGrin,
    ),
    const ProfileAvatarPreset(
      id: 'preset:27', labelFa: 'آواتار ۲۷',
      bgTop: Color(0xFFD97706), bgBottom: Color(0xFF78350F), accentColor: Color(0xFFFCD34D), bgPattern: _BgPattern.orbitRings,
      skinTone: Color(0xFFF7DBC2), hairColor: Color(0xFF3B241A), shirtColor: Color(0xFF7C3AED),
      hairStyle: _HairStyle.hijabWrap, accessory: _Accessory.none, facialHair: _FacialHair.none, mouthStyle: _MouthStyle.friendlyOpen,
    ),
    const ProfileAvatarPreset(
      id: 'preset:28', labelFa: 'آواتار ۲۸',
      bgTop: Color(0xFF0891B2), bgBottom: Color(0xFF164E63), accentColor: Color(0xFF67E8F9), bgPattern: _BgPattern.diagonalWave,
      skinTone: Color(0xFFCA8E60), hairColor: Color(0xFF292524), shirtColor: Color(0xFFEF4444),
      hairStyle: _HairStyle.pompadour, accessory: _Accessory.rectGlasses, facialHair: _FacialHair.none, mouthStyle: _MouthStyle.confidentSmirk,
    ),
    const ProfileAvatarPreset(
      id: 'preset:29', labelFa: 'آواتار ۲۹',
      bgTop: Color(0xFFBE185D), bgBottom: Color(0xFF500724), accentColor: Color(0xFFF9A8D4), bgPattern: _BgPattern.cornerArcs,
      skinTone: Color(0xFFE4B48C), hairColor: Color(0xFF94A3B8), shirtColor: Color(0xFF059669),
      hairStyle: _HairStyle.shortParted, accessory: _Accessory.beanie, facialHair: _FacialHair.trimmedBeard, mouthStyle: _MouthStyle.calmSmile,
    ),
    const ProfileAvatarPreset(
      id: 'preset:30', labelFa: 'آواتار ۳۰',
      bgTop: Color(0xFF16A34A), bgBottom: Color(0xFF14532D), accentColor: Color(0xFF86EFAC), bgPattern: _BgPattern.starburstDots,
      skinTone: Color(0xFFF1CBA9), hairColor: Color(0xFF4A2511), shirtColor: Color(0xFFF97316),
      hairStyle: _HairStyle.sleekBob, accessory: _Accessory.headphones, facialHair: _FacialHair.none, mouthStyle: _MouthStyle.warmSmile,
    ),
    // 31–40
    const ProfileAvatarPreset(
      id: 'preset:31', labelFa: 'آواتار ۳۱',
      bgTop: Color(0xFF2563EB), bgBottom: Color(0xFF172554), accentColor: Color(0xFF93C5FD), bgPattern: _BgPattern.softHalo,
      skinTone: Color(0xFFA76E46), hairColor: Color(0xFF18181B), shirtColor: Color(0xFFFACC15),
      hairStyle: _HairStyle.buzzCut, accessory: _Accessory.sunglasses, facialHair: _FacialHair.mustache, mouthStyle: _MouthStyle.confidentSmirk,
    ),
    const ProfileAvatarPreset(
      id: 'preset:32', labelFa: 'آواتار ۳۲',
      bgTop: Color(0xFF9333EA), bgBottom: Color(0xFF3B0764), accentColor: Color(0xFFD8B4FE), bgPattern: _BgPattern.orbitRings,
      skinTone: Color(0xFFF9E1CC), hairColor: Color(0xFF881337), shirtColor: Color(0xFF0EA5E9),
      hairStyle: _HairStyle.twinBraids, accessory: _Accessory.roundGlasses, facialHair: _FacialHair.none, mouthStyle: _MouthStyle.cheerfulGrin, hasEarrings: true,
    ),
    const ProfileAvatarPreset(
      id: 'preset:33', labelFa: 'آواتار ۳۳',
      bgTop: Color(0xFFCA8A04), bgBottom: Color(0xFF422006), accentColor: Color(0xFFFDE047), bgPattern: _BgPattern.diagonalWave,
      skinTone: Color(0xFFDAA57A), hairColor: Color(0xFF1E293B), shirtColor: Color(0xFF14B8A6),
      hairStyle: _HairStyle.sideSwept, accessory: _Accessory.scarf, facialHair: _FacialHair.none, mouthStyle: _MouthStyle.warmSmile,
    ),
    const ProfileAvatarPreset(
      id: 'preset:34', labelFa: 'آواتار ۳۴',
      bgTop: Color(0xFF0F766E), bgBottom: Color(0xFF042F2E), accentColor: Color(0xFF2DD4BF), bgPattern: _BgPattern.cornerArcs,
      skinTone: Color(0xFF784624), hairColor: Color(0xFF0F0D0C), shirtColor: Color(0xFFFB7185),
      hairStyle: _HairStyle.longWavy, accessory: _Accessory.none, facialHair: _FacialHair.none, mouthStyle: _MouthStyle.friendlyOpen, hasEarrings: true,
    ),
    const ProfileAvatarPreset(
      id: 'preset:35', labelFa: 'آواتار ۳۵',
      bgTop: Color(0xFFE11D48), bgBottom: Color(0xFF4C0519), accentColor: Color(0xFFFDA4AF), bgPattern: _BgPattern.starburstDots,
      skinTone: Color(0xFFEEC7A4), hairColor: Color(0xFF2E1F18), shirtColor: Color(0xFF3B82F6),
      hairStyle: _HairStyle.pompadour, accessory: _Accessory.cap, facialHair: _FacialHair.trimmedBeard, mouthStyle: _MouthStyle.cheerfulGrin,
    ),
    const ProfileAvatarPreset(
      id: 'preset:36', labelFa: 'آواتار ۳۶',
      bgTop: Color(0xFF475569), bgBottom: Color(0xFF1E293B), accentColor: Color(0xFFCBD5E1), bgPattern: _BgPattern.softHalo,
      skinTone: Color(0xFFC28458), hairColor: Color(0xFF171717), shirtColor: Color(0xFF84CC16),
      hairStyle: _HairStyle.hijabWrap, accessory: _Accessory.rectGlasses, facialHair: _FacialHair.none, mouthStyle: _MouthStyle.warmSmile,
    ),
    const ProfileAvatarPreset(
      id: 'preset:37', labelFa: 'آواتار ۳۷',
      bgTop: Color(0xFF0369A1), bgBottom: Color(0xFF082F49), accentColor: Color(0xFF38BDF8), bgPattern: _BgPattern.orbitRings,
      skinTone: Color(0xFFF4D3B6), hairColor: Color(0xFFB91C1C), shirtColor: Color(0xFF065F46),
      hairStyle: _HairStyle.curlyAfro, accessory: _Accessory.none, facialHair: _FacialHair.none, mouthStyle: _MouthStyle.warmSmile, winking: true,
    ),
    const ProfileAvatarPreset(
      id: 'preset:38', labelFa: 'آواتار ۳۸',
      bgTop: Color(0xFF4D7C0F), bgBottom: Color(0xFF1A2E05), accentColor: Color(0xFFA3E635), bgPattern: _BgPattern.diagonalWave,
      skinTone: Color(0xFFE1B189), hairColor: Color(0xFF3F2316), shirtColor: Color(0xFF9333EA),
      hairStyle: _HairStyle.highBun, accessory: _Accessory.headphones, facialHair: _FacialHair.none, mouthStyle: _MouthStyle.calmSmile,
    ),
    const ProfileAvatarPreset(
      id: 'preset:39', labelFa: 'آواتار ۳۹',
      bgTop: Color(0xFFB45309), bgBottom: Color(0xFF451A03), accentColor: Color(0xFFFBBF24), bgPattern: _BgPattern.cornerArcs,
      skinTone: Color(0xFF965E38), hairColor: Color(0xFF1C1917), shirtColor: Color(0xFF0284C7),
      hairStyle: _HairStyle.shortParted, accessory: _Accessory.sunglasses, facialHair: _FacialHair.trimmedBeard, mouthStyle: _MouthStyle.confidentSmirk,
    ),
    const ProfileAvatarPreset(
      id: 'preset:40', labelFa: 'آواتار ۴۰',
      bgTop: Color(0xFF1D4ED8), bgBottom: Color(0xFF312E81), accentColor: Color(0xFF60A5FA), bgPattern: _BgPattern.starburstDots,
      skinTone: Color(0xFFF5D5B9), hairColor: Color(0xFF1F2937), shirtColor: Color(0xFF10B981),
      hairStyle: _HairStyle.sleekBob, accessory: _Accessory.beanie, facialHair: _FacialHair.none, mouthStyle: _MouthStyle.cheerfulGrin, hasEarrings: true,
    ),
  ]);

  static final Map<String, ProfileAvatarPreset> _byIdMap = {
    for (final p in presets) p.id: p,
  };

  static bool isPresetAvatar(String avatarUrl) => _byIdMap.containsKey(avatarUrl.trim());

  static bool isCustomAvatar(String avatarUrl) {
    final v = avatarUrl.trim();
    return v.isNotEmpty && !isPresetAvatar(v);
  }

  static ProfileAvatarPreset? byId(String id) => _byIdMap[id.trim()];
}

/// Renders the user's profile avatar:
/// - Built-in 40 server presets (`preset:01`..`preset:40`)
/// - User-uploaded custom photo (`data:image/...` base64 or server `/api/v1/avatars/custom/...` URL)
/// - Clean default initial placeholder when no photo is set
class PolandProfileAvatar extends StatelessWidget {
  final String avatarUrl;
  final String displayName;
  final String apiBaseUrl;
  final double size;
  final Color? borderColor;
  final bool showEditBadge;
  final VoidCallback? onTap;

  const PolandProfileAvatar({
    super.key,
    required this.avatarUrl,
    this.displayName = '',
    this.apiBaseUrl = '',
    this.size = 96,
    this.borderColor,
    this.showEditBadge = false,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final trimmed = avatarUrl.trim();
    final preset = ProfileAvatarCatalog.byId(trimmed);
    final ringColor = borderColor ?? context.polandColors.border;

    Widget content;
    if (preset != null) {
      content = CustomPaint(
        size: Size.square(size),
        painter: _AvatarPortraitPainter(preset),
      );
    } else if (trimmed.startsWith('data:image/')) {
      final bytes = _decodeDataUri(trimmed);
      content = bytes != null
          ? Image.memory(
              bytes,
              width: size,
              height: size,
              fit: BoxFit.cover,
              errorBuilder: (_, __, ___) => _EmptyAvatarFallback(displayName: displayName, size: size),
            )
          : _EmptyAvatarFallback(displayName: displayName, size: size);
    } else if (trimmed.isNotEmpty) {
      final resolvedUrl = _resolveAvatarUrl(trimmed, apiBaseUrl);
      content = resolvedUrl.isNotEmpty
          ? Image.network(
              resolvedUrl,
              width: size,
              height: size,
              fit: BoxFit.cover,
              errorBuilder: (_, __, ___) => _EmptyAvatarFallback(displayName: displayName, size: size),
            )
          : _EmptyAvatarFallback(displayName: displayName, size: size);
    } else {
      content = _EmptyAvatarFallback(displayName: displayName, size: size);
    }

    final avatarCircle = Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: ringColor, width: size >= 72 ? 3.5 : 2.2),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.10),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: ClipOval(child: content),
    );

    final widget = showEditBadge
        ? Stack(
            clipBehavior: Clip.none,
            children: [
              avatarCircle,
              PositionedDirectional(
                bottom: 0,
                end: 0,
                child: Container(
                  width: size * 0.31,
                  height: size * 0.31,
                  decoration: BoxDecoration(
                    color: PolandColors.duoSkyBlue,
                    shape: BoxShape.circle,
                    border: Border.all(color: context.cs.surface, width: 2.5),
                    boxShadow: const [
                      BoxShadow(color: PolandColors.duoSkyBlueShadow, offset: Offset(0, 2)),
                    ],
                  ),
                  child: Icon(
                    Icons.camera_alt_rounded,
                    color: Colors.white,
                    size: size * 0.16,
                  ),
                ),
              ),
            ],
          )
        : avatarCircle;

    if (onTap == null) return widget;
    return GestureDetector(onTap: onTap, child: widget);
  }

  static Uint8List? _decodeDataUri(String dataUri) {
    final idx = dataUri.indexOf(',');
    if (idx < 0 || idx + 1 >= dataUri.length) return null;
    try {
      return base64Decode(dataUri.substring(idx + 1));
    } catch (_) {
      return null;
    }
  }

  static String _resolveAvatarUrl(String url, String apiBaseUrl) {
    if (url.startsWith('http://') || url.startsWith('https://')) return url;
    if (url.startsWith('/')) {
      final base = apiBaseUrl.trim().replaceAll(RegExp(r'/+$'), '');
      if (base.isEmpty) return '';
      return '$base$url';
    }
    return '';
  }
}

class _EmptyAvatarFallback extends StatelessWidget {
  final String displayName;
  final double size;

  const _EmptyAvatarFallback({required this.displayName, required this.size});

  @override
  Widget build(BuildContext context) {
    final initial = displayName.trim().isNotEmpty ? displayName.trim().characters.first.toUpperCase() : '';
    return Container(
      width: size,
      height: size,
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFE2E8F0), Color(0xFFCBD5E1)],
        ),
      ),
      child: Center(
        child: initial.isNotEmpty
            ? Text(
                initial,
                style: TextStyle(
                  fontSize: size * 0.38,
                  fontWeight: FontWeight.w800,
                  color: const Color(0xFF475569),
                ),
              )
            : Icon(
                Icons.person_rounded,
                size: size * 0.48,
                color: const Color(0xFF64748B),
              ),
      ),
    );
  }
}

/// High-DPI vector portrait painter for all 40 curated preset avatars.
/// Strictly clean facial rendering with zero rosy cheek circles.
class _AvatarPortraitPainter extends CustomPainter {
  final ProfileAvatarPreset preset;

  const _AvatarPortraitPainter(this.preset);

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final cx = w * 0.5;
    final cy = h * 0.5;

    // 1. Distinct background gradient
    final bgPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [preset.bgTop, preset.bgBottom],
      ).createShader(Rect.fromLTWH(0, 0, w, h));
    canvas.drawRect(Rect.fromLTWH(0, 0, w, h), bgPaint);

    // 2. Subtle geometric background accent
    _paintBgPattern(canvas, w, h);

    // 3. Back hair (for long hair / afro / braids / hijab)
    _paintBackHair(canvas, w, h, cx, cy);

    // 4. Shoulders & shirt
    final shirtPaint = Paint()..color = preset.shirtColor;
    final shoulderPath = Path()
      ..moveTo(w * 0.14, h * 1.04)
      ..quadraticBezierTo(w * 0.22, h * 0.74, cx, h * 0.74)
      ..quadraticBezierTo(w * 0.78, h * 0.74, w * 0.86, h * 1.04)
      ..close();
    canvas.drawPath(shoulderPath, shirtPaint);

    // Collar V highlight
    final collarPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.24)
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * 0.025
      ..strokeCap = StrokeCap.round;
    canvas.drawPath(
      Path()
        ..moveTo(cx - w * 0.12, h * 0.76)
        ..lineTo(cx, h * 0.85)
        ..lineTo(cx + w * 0.12, h * 0.76),
      collarPaint,
    );

    // Neck
    final neckShadow = Color.lerp(preset.skinTone, Colors.black, 0.14)!;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset(cx, h * 0.71), width: w * 0.18, height: h * 0.16),
        Radius.circular(w * 0.06),
      ),
      Paint()..color = neckShadow,
    );

    // Optional Scarf
    if (preset.accessory == _Accessory.scarf) {
      final scarfPaint = Paint()..color = preset.accentColor;
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(center: Offset(cx, h * 0.76), width: w * 0.36, height: h * 0.11),
          Radius.circular(w * 0.05),
        ),
        scarfPaint,
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(cx + w * 0.06, h * 0.77, w * 0.11, h * 0.22),
          Radius.circular(w * 0.04),
        ),
        Paint()..color = Color.lerp(preset.accentColor, Colors.black, 0.12)!,
      );
    }

    // 5. Ears (hidden under hijab)
    if (preset.hairStyle != _HairStyle.hijabWrap) {
      final earPaint = Paint()..color = preset.skinTone;
      canvas.drawOval(Rect.fromCenter(center: Offset(cx - w * 0.24, h * 0.50), width: w * 0.10, height: h * 0.13), earPaint);
      canvas.drawOval(Rect.fromCenter(center: Offset(cx + w * 0.24, h * 0.50), width: w * 0.10, height: h * 0.13), earPaint);
      if (preset.hasEarrings) {
        final ringPaint = Paint()..color = const Color(0xFFFDE047);
        canvas.drawCircle(Offset(cx - w * 0.24, h * 0.57), w * 0.025, ringPaint);
        canvas.drawCircle(Offset(cx + w * 0.24, h * 0.57), w * 0.025, ringPaint);
      }
    }

    // 6. Head / Face oval
    final faceRect = Rect.fromCenter(center: Offset(cx, h * 0.49), width: w * 0.48, height: h * 0.52);
    canvas.drawOval(faceRect, Paint()..color = preset.skinTone);

    // Subtle nose bridge
    final nosePaint = Paint()
      ..color = Color.lerp(preset.skinTone, Colors.black, 0.18)!
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * 0.020
      ..strokeCap = StrokeCap.round;
    canvas.drawPath(
      Path()
        ..moveTo(cx, h * 0.49)
        ..quadraticBezierTo(cx + w * 0.02, h * 0.54, cx - w * 0.015, h * 0.555),
      nosePaint,
    );

    // 7. Facial Hair (beard / mustache)
    _paintFacialHair(canvas, w, h, cx);

    // 8. Eyes & Eyebrows
    _paintEyesAndBrows(canvas, w, h, cx);

    // 9. Mouth (clean expression, zero rosy cheeks)
    _paintMouth(canvas, w, h, cx);

    // 10. Front Hair & Hijab Wrap
    _paintFrontHair(canvas, w, h, cx);

    // 11. Accessories (glasses, sunglasses, hat, beanie, headphones)
    _paintAccessory(canvas, w, h, cx);
  }

  void _paintBgPattern(Canvas canvas, double w, double h) {
    final p = Paint()..color = preset.accentColor.withValues(alpha: 0.18);
    switch (preset.bgPattern) {
      case _BgPattern.softHalo:
        canvas.drawCircle(Offset(w * 0.5, h * 0.44), w * 0.39, p);
      case _BgPattern.diagonalWave:
        final path = Path()
          ..moveTo(0, h * 0.28)
          ..quadraticBezierTo(w * 0.5, h * 0.08, w, h * 0.34)
          ..lineTo(w, 0)
          ..lineTo(0, 0)
          ..close();
        canvas.drawPath(path, p);
      case _BgPattern.orbitRings:
        final ring = Paint()
          ..color = preset.accentColor.withValues(alpha: 0.24)
          ..style = PaintingStyle.stroke
          ..strokeWidth = w * 0.028;
        canvas.drawCircle(Offset(w * 0.5, h * 0.5), w * 0.41, ring);
        canvas.drawCircle(Offset(w * 0.5, h * 0.5), w * 0.31, ring);
      case _BgPattern.cornerArcs:
        canvas.drawCircle(Offset(w * 0.12, h * 0.14), w * 0.26, p);
        canvas.drawCircle(Offset(w * 0.90, h * 0.84), w * 0.24, p);
      case _BgPattern.starburstDots:
        for (var i = 0; i < 6; i++) {
          final ang = (i * math.pi / 3) - 0.3;
          canvas.drawCircle(
            Offset(w * 0.5 + math.cos(ang) * w * 0.38, h * 0.46 + math.sin(ang) * h * 0.35),
            w * 0.036,
            p,
          );
        }
    }
  }

  void _paintBackHair(Canvas canvas, double w, double h, double cx, double cy) {
    final paint = Paint()..color = preset.hairColor;
    switch (preset.hairStyle) {
      case _HairStyle.curlyAfro:
        for (final off in const [
          Offset(-0.22, -0.08), Offset(0.22, -0.08),
          Offset(-0.24, 0.06), Offset(0.24, 0.06),
          Offset(-0.14, -0.22), Offset(0.14, -0.22),
          Offset(0.0, -0.25),
        ]) {
          canvas.drawCircle(Offset(cx + w * off.dx, h * 0.46 + h * off.dy), w * 0.17, paint);
        }
      case _HairStyle.longWavy:
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(center: Offset(cx, h * 0.57), width: w * 0.62, height: h * 0.64),
            Radius.circular(w * 0.24),
          ),
          paint,
        );
      case _HairStyle.sleekBob:
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(center: Offset(cx, h * 0.49), width: w * 0.60, height: h * 0.50),
            Radius.circular(w * 0.24),
          ),
          paint,
        );
      case _HairStyle.highBun:
        canvas.drawCircle(Offset(cx, h * 0.17), w * 0.15, paint);
        canvas.drawOval(Rect.fromCenter(center: Offset(cx, h * 0.42), width: w * 0.54, height: h * 0.42), paint);
      case _HairStyle.twinBraids:
        canvas.drawOval(Rect.fromCenter(center: Offset(cx, h * 0.43), width: w * 0.54, height: h * 0.40), paint);
        for (var i = 0; i < 3; i++) {
          canvas.drawCircle(Offset(cx - w * 0.27, h * (0.58 + i * 0.11)), w * 0.075, paint);
          canvas.drawCircle(Offset(cx + w * 0.27, h * (0.58 + i * 0.11)), w * 0.075, paint);
        }
      case _HairStyle.hijabWrap:
        final wrapColor = preset.shirtColor;
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(center: Offset(cx, h * 0.54), width: w * 0.66, height: h * 0.68),
            Radius.circular(w * 0.30),
          ),
          Paint()..color = Color.lerp(wrapColor, Colors.black, 0.16)!,
        );
      default:
        break;
    }
  }

  void _paintFrontHair(Canvas canvas, double w, double h, double cx) {
    final paint = Paint()..color = preset.hairColor;
    switch (preset.hairStyle) {
      case _HairStyle.shortParted:
        final path = Path()
          ..moveTo(cx - w * 0.25, h * 0.43)
          ..quadraticBezierTo(cx - w * 0.27, h * 0.20, cx, h * 0.21)
          ..quadraticBezierTo(cx + w * 0.27, h * 0.20, cx + w * 0.25, h * 0.43)
          ..quadraticBezierTo(cx + w * 0.10, h * 0.30, cx - w * 0.08, h * 0.34)
          ..quadraticBezierTo(cx - w * 0.18, h * 0.36, cx - w * 0.25, h * 0.43)
          ..close();
        canvas.drawPath(path, paint);
      case _HairStyle.sideSwept:
        final path = Path()
          ..moveTo(cx - w * 0.26, h * 0.45)
          ..quadraticBezierTo(cx - w * 0.25, h * 0.18, cx + w * 0.04, h * 0.19)
          ..quadraticBezierTo(cx + w * 0.28, h * 0.22, cx + w * 0.25, h * 0.43)
          ..quadraticBezierTo(cx + w * 0.06, h * 0.36, cx - w * 0.26, h * 0.45)
          ..close();
        canvas.drawPath(path, paint);
      case _HairStyle.pompadour:
        canvas.drawOval(Rect.fromCenter(center: Offset(cx + w * 0.02, h * 0.24), width: w * 0.50, height: h * 0.22), paint);
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(cx - w * 0.25, h * 0.28, w * 0.07, h * 0.16),
            Radius.circular(w * 0.03),
          ),
          paint,
        );
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(cx + w * 0.18, h * 0.28, w * 0.07, h * 0.16),
            Radius.circular(w * 0.03),
          ),
          paint,
        );
      case _HairStyle.buzzCut:
        final path = Path()
          ..moveTo(cx - w * 0.23, h * 0.40)
          ..quadraticBezierTo(cx - w * 0.22, h * 0.22, cx, h * 0.22)
          ..quadraticBezierTo(cx + w * 0.22, h * 0.22, cx + w * 0.23, h * 0.40)
          ..quadraticBezierTo(cx, h * 0.31, cx - w * 0.23, h * 0.40)
          ..close();
        canvas.drawPath(path, paint);
      case _HairStyle.longWavy:
      case _HairStyle.sleekBob:
      case _HairStyle.highBun:
      case _HairStyle.twinBraids:
        final bangs = Path()
          ..moveTo(cx - w * 0.25, h * 0.44)
          ..quadraticBezierTo(cx - w * 0.25, h * 0.20, cx, h * 0.21)
          ..quadraticBezierTo(cx + w * 0.25, h * 0.20, cx + w * 0.25, h * 0.44)
          ..quadraticBezierTo(cx + w * 0.08, h * 0.31, cx, h * 0.33)
          ..quadraticBezierTo(cx - w * 0.10, h * 0.31, cx - w * 0.25, h * 0.44)
          ..close();
        canvas.drawPath(bangs, paint);
      case _HairStyle.curlyAfro:
        for (var i = -2; i <= 2; i++) {
          canvas.drawCircle(Offset(cx + i * w * 0.09, h * 0.27), w * 0.075, paint);
        }
      case _HairStyle.hijabWrap:
        final wrapPaint = Paint()
          ..color = preset.shirtColor
          ..style = PaintingStyle.stroke
          ..strokeWidth = w * 0.095;
        canvas.drawOval(Rect.fromCenter(center: Offset(cx, h * 0.49), width: w * 0.56, height: h * 0.58), wrapPaint);
        // Inner dark under-scarf band
        canvas.drawArc(
          Rect.fromCenter(center: Offset(cx, h * 0.48), width: w * 0.47, height: h * 0.48),
          math.pi * 1.12,
          math.pi * 0.76,
          false,
          Paint()
            ..color = Color.lerp(preset.shirtColor, Colors.black, 0.30)!
            ..style = PaintingStyle.stroke
            ..strokeWidth = w * 0.045,
        );
    }
  }

  void _paintEyesAndBrows(Canvas canvas, double w, double h, double cx) {
    final eyeY = h * 0.48;
    final dx = w * 0.105;
    final eyePaint = Paint()..color = const Color(0xFF1F242D);
    final glintPaint = Paint()..color = Colors.white;

    // Left eye
    canvas.drawCircle(Offset(cx - dx, eyeY), w * 0.031, eyePaint);
    canvas.drawCircle(Offset(cx - dx - w * 0.008, eyeY - w * 0.009), w * 0.010, glintPaint);

    // Right eye (or wink)
    if (preset.winking) {
      final wink = Paint()
        ..color = const Color(0xFF1F242D)
        ..style = PaintingStyle.stroke
        ..strokeWidth = w * 0.025
        ..strokeCap = StrokeCap.round;
      canvas.drawArc(
        Rect.fromCenter(center: Offset(cx + dx, eyeY + h * 0.005), width: w * 0.075, height: h * 0.045),
        math.pi * 1.1,
        math.pi * 0.8,
        false,
        wink,
      );
    } else {
      canvas.drawCircle(Offset(cx + dx, eyeY), w * 0.031, eyePaint);
      canvas.drawCircle(Offset(cx + dx - w * 0.008, eyeY - w * 0.009), w * 0.010, glintPaint);
    }

    // Eyebrows
    final browPaint = Paint()
      ..color = preset.hairColor == const Color(0xFFCBD5E1)
          ? const Color(0xFF64748B)
          : preset.hairColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * 0.023
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(Offset(cx - dx - w * 0.042, eyeY - h * 0.065), Offset(cx - dx + w * 0.040, eyeY - h * 0.072), browPaint);
    canvas.drawLine(Offset(cx + dx - w * 0.040, eyeY - h * 0.072), Offset(cx + dx + w * 0.042, eyeY - h * 0.065), browPaint);
  }

  void _paintFacialHair(Canvas canvas, double w, double h, double cx) {
    if (preset.facialHair == _FacialHair.none) return;
    final fhPaint = Paint()..color = preset.hairColor.withValues(alpha: 0.90);
    if (preset.facialHair == _FacialHair.trimmedBeard) {
      final beard = Path()
        ..moveTo(cx - w * 0.22, h * 0.56)
        ..quadraticBezierTo(cx - w * 0.21, h * 0.74, cx, h * 0.75)
        ..quadraticBezierTo(cx + w * 0.21, h * 0.74, cx + w * 0.22, h * 0.56)
        ..quadraticBezierTo(cx + w * 0.14, h * 0.64, cx, h * 0.64)
        ..quadraticBezierTo(cx - w * 0.14, h * 0.64, cx - w * 0.22, h * 0.56)
        ..close();
      canvas.drawPath(beard, fhPaint);
    }
    if (preset.facialHair == _FacialHair.mustache || preset.facialHair == _FacialHair.trimmedBeard) {
      final stache = Paint()
        ..color = preset.hairColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = w * 0.028
        ..strokeCap = StrokeCap.round;
      canvas.drawArc(
        Rect.fromCenter(center: Offset(cx, h * 0.60), width: w * 0.16, height: h * 0.04),
        math.pi * 1.15,
        math.pi * 0.7,
        false,
        stache,
      );
    }
  }

  void _paintMouth(Canvas canvas, double w, double h, double cx) {
    final mouthY = h * 0.615;
    final stroke = Paint()
      ..color = const Color(0xFF4A251B)
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * 0.024
      ..strokeCap = StrokeCap.round;

    switch (preset.mouthStyle) {
      case _MouthStyle.warmSmile:
        canvas.drawArc(
          Rect.fromCenter(center: Offset(cx, mouthY - h * 0.015), width: w * 0.15, height: h * 0.075),
          0.20,
          math.pi - 0.40,
          false,
          stroke,
        );
      case _MouthStyle.cheerfulGrin:
        final fill = Paint()..color = Colors.white;
        final rect = Rect.fromCenter(center: Offset(cx, mouthY), width: w * 0.16, height: h * 0.075);
        canvas.drawArc(rect, 0, math.pi, true, fill);
        canvas.drawArc(rect, 0, math.pi, true, stroke..strokeWidth = w * 0.018);
      case _MouthStyle.calmSmile:
        canvas.drawArc(
          Rect.fromCenter(center: Offset(cx, mouthY - h * 0.01), width: w * 0.12, height: h * 0.04),
          0.25,
          math.pi - 0.50,
          false,
          stroke,
        );
      case _MouthStyle.friendlyOpen:
        final fill = Paint()..color = const Color(0xFF9F1239);
        final rect = Rect.fromCenter(center: Offset(cx, mouthY), width: w * 0.14, height: h * 0.075);
        canvas.drawArc(rect, 0, math.pi, true, fill);
        canvas.drawArc(rect, 0, math.pi, false, stroke..strokeWidth = w * 0.018);
      case _MouthStyle.confidentSmirk:
        final p = Path()
          ..moveTo(cx - w * 0.06, mouthY + h * 0.005)
          ..quadraticBezierTo(cx + w * 0.02, mouthY + h * 0.015, cx + w * 0.08, mouthY - h * 0.015);
        canvas.drawPath(p, stroke);
    }
  }

  void _paintAccessory(Canvas canvas, double w, double h, double cx) {
    final eyeY = h * 0.48;
    final dx = w * 0.105;
    switch (preset.accessory) {
      case _Accessory.none:
      case _Accessory.scarf:
        break;
      case _Accessory.roundGlasses:
        final frame = Paint()
          ..color = const Color(0xFF1E293B)
          ..style = PaintingStyle.stroke
          ..strokeWidth = w * 0.022;
        canvas.drawCircle(Offset(cx - dx, eyeY), w * 0.075, frame);
        canvas.drawCircle(Offset(cx + dx, eyeY), w * 0.075, frame);
        canvas.drawLine(Offset(cx - dx + w * 0.075, eyeY), Offset(cx + dx - w * 0.075, eyeY), frame);
      case _Accessory.rectGlasses:
        final frame = Paint()
          ..color = const Color(0xFF0F172A)
          ..style = PaintingStyle.stroke
          ..strokeWidth = w * 0.023;
        canvas.drawRRect(
          RRect.fromRectAndRadius(Rect.fromCenter(center: Offset(cx - dx, eyeY), width: w * 0.16, height: h * 0.11), Radius.circular(w * 0.025)),
          frame,
        );
        canvas.drawRRect(
          RRect.fromRectAndRadius(Rect.fromCenter(center: Offset(cx + dx, eyeY), width: w * 0.16, height: h * 0.11), Radius.circular(w * 0.025)),
          frame,
        );
        canvas.drawLine(Offset(cx - dx + w * 0.08, eyeY), Offset(cx + dx - w * 0.08, eyeY), frame);
      case _Accessory.sunglasses:
        final lens = Paint()..color = const Color(0xFF0F172A);
        final rim = Paint()
          ..color = const Color(0xFF334155)
          ..style = PaintingStyle.stroke
          ..strokeWidth = w * 0.02;
        final left = RRect.fromRectAndRadius(Rect.fromCenter(center: Offset(cx - dx, eyeY), width: w * 0.17, height: h * 0.11), Radius.circular(w * 0.035));
        final right = RRect.fromRectAndRadius(Rect.fromCenter(center: Offset(cx + dx, eyeY), width: w * 0.17, height: h * 0.11), Radius.circular(w * 0.035));
        canvas.drawRRect(left, lens);
        canvas.drawRRect(right, lens);
        canvas.drawRRect(left, rim);
        canvas.drawRRect(right, rim);
        canvas.drawLine(Offset(cx - dx + w * 0.085, eyeY - h * 0.01), Offset(cx + dx - w * 0.085, eyeY - h * 0.01), rim);
      case _Accessory.beanie:
        final beaniePaint = Paint()..color = preset.accentColor;
        canvas.drawArc(
          Rect.fromCenter(center: Offset(cx, h * 0.34), width: w * 0.54, height: h * 0.36),
          math.pi,
          math.pi,
          true,
          beaniePaint,
        );
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(center: Offset(cx, h * 0.33), width: w * 0.56, height: h * 0.085),
            Radius.circular(w * 0.04),
          ),
          Paint()..color = Color.lerp(preset.accentColor, Colors.black, 0.18)!,
        );
      case _Accessory.cap:
        final capPaint = Paint()..color = preset.shirtColor;
        canvas.drawArc(
          Rect.fromCenter(center: Offset(cx, h * 0.34), width: w * 0.54, height: h * 0.32),
          math.pi,
          math.pi,
          true,
          capPaint,
        );
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(cx - w * 0.28, h * 0.30, w * 0.62, h * 0.065),
            Radius.circular(w * 0.03),
          ),
          Paint()..color = Color.lerp(preset.shirtColor, Colors.black, 0.22)!,
        );
      case _Accessory.headphones:
        final band = Paint()
          ..color = const Color(0xFF1E293B)
          ..style = PaintingStyle.stroke
          ..strokeWidth = w * 0.048
          ..strokeCap = StrokeCap.round;
        canvas.drawArc(
          Rect.fromCenter(center: Offset(cx, h * 0.45), width: w * 0.58, height: h * 0.54),
          math.pi * 1.05,
          math.pi * 0.90,
          false,
          band,
        );
        final cup = Paint()..color = preset.accentColor;
        canvas.drawRRect(
          RRect.fromRectAndRadius(Rect.fromCenter(center: Offset(cx - w * 0.28, h * 0.50), width: w * 0.10, height: h * 0.19), Radius.circular(w * 0.04)),
          cup,
        );
        canvas.drawRRect(
          RRect.fromRectAndRadius(Rect.fromCenter(center: Offset(cx + w * 0.28, h * 0.50), width: w * 0.10, height: h * 0.19), Radius.circular(w * 0.04)),
          cup,
        );
    }
  }

  @override
  bool shouldRepaint(covariant _AvatarPortraitPainter oldDelegate) =>
      oldDelegate.preset.id != preset.id;
}
