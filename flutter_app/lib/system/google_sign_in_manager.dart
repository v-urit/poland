import 'dart:convert';
import 'dart:math';
import 'package:crypto/crypto.dart';
import 'package:google_sign_in/google_sign_in.dart';
import '../data/local/app_preferences.dart';

class GoogleSignInPayload {
  final String idToken;
  final String rawNonce;
  final String? email;
  final String? displayName;

  const GoogleSignInPayload({
    required this.idToken,
    required this.rawNonce,
    this.email,
    this.displayName,
  });
}

class GoogleSignInManager {
  GoogleSignInManager._();

  static final GoogleSignInManager instance = GoogleSignInManager._();

  static String generateRawNonce([int length = 32]) {
    const charset = '0123456789ABCDEFGHIJKLMNOPQRSTUVXYZabcdefghijklmnopqrstuvwxyz-._';
    final rng = Random.secure();
    return List.generate(length, (_) => charset[rng.nextInt(charset.length)]).join();
  }

  static String sha256Hex(String input) => sha256.convert(utf8.encode(input)).toString();

  bool get isConfigured => AppPreferences.googleWebClientId.isNotEmpty;

  Future<GoogleSignInPayload> signIn() async {
    final webClientId = AppPreferences.googleWebClientId;
    if (webClientId.isEmpty) {
      throw Exception(
        'شناسه Google Web Client ID تنظیم نشده است. برنامه را با --dart-define=GOOGLE_WEB_CLIENT_ID=... اجرا کنید.',
      );
    }

    final rawNonce = generateRawNonce();
    final googleSignIn = GoogleSignIn(
      scopes: const ['email', 'profile'],
      serverClientId: webClientId,
    );

    try {
      await googleSignIn.signOut();
    } catch (_) {}

    final account = await googleSignIn.signIn();
    if (account == null) {
      throw Exception('ورود با گوگل توسط کاربر لغو شد.');
    }

    final auth = await account.authentication;
    final idToken = auth.idToken;
    if (idToken == null || idToken.trim().isEmpty) {
      throw Exception('توکن احراز هویت گوگل دریافت نشد. لطفاً تنظیمات OAuth را بررسی کنید.');
    }

    return GoogleSignInPayload(
      idToken: idToken,
      rawNonce: rawNonce,
      email: account.email,
      displayName: account.displayName,
    );
  }
}
