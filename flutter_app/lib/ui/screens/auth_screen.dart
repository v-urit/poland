import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../viewmodel/poland_controller.dart';
import '../components/animated_poland_panda.dart';
import '../components/tactile_components.dart';
import '../theme/poland_colors.dart';

/// Brand-compliant Sign in with Google button with crisp vector 4-color Google "G" emblem
/// and tactile Duolingo-style depth.
class GoogleSignInButton extends StatefulWidget {
  final String text;
  final bool busy;
  final VoidCallback onPressed;

  const GoogleSignInButton({
    super.key,
    required this.text,
    required this.busy,
    required this.onPressed,
  });

  @override
  State<GoogleSignInButton> createState() => _GoogleSignInButtonState();
}

class _GoogleSignInButtonState extends State<GoogleSignInButton> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final borderColor = context.polandColors.border;
    final pressOffset = (_pressed && !widget.busy) ? 4.0 : 0.0;

    return GestureDetector(
      onTapDown: widget.busy ? null : (_) => setState(() => _pressed = true),
      onTapUp: widget.busy ? null : (_) => setState(() => _pressed = false),
      onTapCancel: widget.busy ? null : () => setState(() => _pressed = false),
      onTap: widget.busy ? null : widget.onPressed,
      child: SizedBox(
        width: double.infinity,
        height: 58,
        child: Stack(
          children: [
            Positioned(
              left: 0,
              right: 0,
              top: 4,
              bottom: 0,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: borderColor,
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
            ),
            AnimatedPositioned(
              duration: const Duration(milliseconds: 70),
              curve: Curves.easeOutCubic,
              left: 0,
              right: 0,
              top: pressOffset,
              bottom: 4 - pressOffset,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                decoration: BoxDecoration(
                  color: context.cs.surface,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: borderColor, width: 2),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    if (widget.busy) ...[
                      const SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.5,
                          color: PolandColors.duoGreen,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Text(
                        'در حال اتصال به گوگل...',
                        style: context.tt.titleMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                          color: context.cs.onSurface,
                        ),
                      ),
                    ] else ...[
                      const GoogleGLogo(size: 22),
                      const SizedBox(width: 12),
                      Text(
                        widget.text,
                        style: context.tt.titleMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                          color: context.cs.onSurface,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class GoogleGLogo extends StatelessWidget {
  final double size;
  const GoogleGLogo({super.key, this.size = 22});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: const CustomPaint(painter: _GoogleGLogoPainter()),
    );
  }
}

class _GoogleGLogoPainter extends CustomPainter {
  const _GoogleGLogoPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final strokeWidth = size.shortestSide * 0.21;
    final inset = strokeWidth / 2;
    final rect = Rect.fromLTWH(inset, inset, size.width - strokeWidth, size.height - strokeWidth);

    Paint arcPaint(Color c) => Paint()
      ..color = c
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.butt;

    const deg = math.pi / 180.0;

    canvas.drawArc(rect, 215 * deg, 100 * deg, false, arcPaint(const Color(0xFFEA4335)));
    canvas.drawArc(rect, 145 * deg, 72 * deg, false, arcPaint(const Color(0xFFFBBC05)));
    canvas.drawArc(rect, 42 * deg, 105 * deg, false, arcPaint(const Color(0xFF34A853)));
    canvas.drawArc(rect, -10 * deg, 56 * deg, false, arcPaint(const Color(0xFF4285F4)));
    canvas.drawLine(
      Offset(size.width * 0.50, size.height * 0.50),
      Offset(size.width * 0.94, size.height * 0.50),
      arcPaint(const Color(0xFF4285F4)),
    );
  }

  @override
  bool shouldRepaint(covariant _GoogleGLogoPainter oldDelegate) => false;
}

Future<void> showPolandPrivacyDialog(BuildContext context) {
  return showDialog<void>(
    context: context,
    builder: (ctx) => AlertDialog(
      icon: const Icon(Icons.shield_rounded, color: PolandColors.duoGreen, size: 32),
      title: const Text(
        'سیاست حریم خصوصی پولند',
        textAlign: TextAlign.center,
        style: TextStyle(fontWeight: FontWeight.w800),
      ),
      content: const SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'اپلیکیشن پولند به حریم خصوصی شما احترام می‌گذارد و صرفاً حداقل اطلاعات لازم برای ذخیره پیشرفت یادگیری را نگهداری می‌کند:',
            ),
            SizedBox(height: 10),
            Text(
              '• ورود با گوگل، ایمیل یا شماره تلفن: صرفاً برای شناسایی امن حساب و ذخیره پیشرفت یادگیری شما استفاده می‌شود.',
              style: TextStyle(fontSize: 12.5),
            ),
            SizedBox(height: 8),
            Text(
              '• پیشرفت یادگیری: دروس تکمیل‌شده (A1 تا C2)، کارت‌های مرور اشتباهات، امتیاز تجربه (XP)، روزهای متوالی و لیست دوستان ذخیره می‌شود.',
              style: TextStyle(fontSize: 12.5),
            ),
            SizedBox(height: 8),
            Text(
              '• عکس پروفایل: در صورت حذف عکس اختصاصی، تصویر شما هم از پروفایل و هم از سرور به‌طور کامل پاک می‌شود.',
              style: TextStyle(fontSize: 12.5),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(ctx).pop(),
          child: const Text('متوجه شدم', style: TextStyle(fontWeight: FontWeight.w700)),
        ),
      ],
    ),
  );
}

enum _AltAuthMode { emailPassword, phone }

/// Auth Onboarding & Account Connection Screen supporting Google, Email & Password, and Phone Number.
class AuthScreen extends StatefulWidget {
  final bool asModal;
  const AuthScreen({super.key, this.asModal = false});

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  bool _showAltForm = false;
  _AltAuthMode _altMode = _AltAuthMode.emailPassword;
  bool _isRegisterMode = true;

  final _emailCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();

  @override
  void dispose() {
    _emailCtrl.dispose();
    _phoneCtrl.dispose();
    _passwordCtrl.dispose();
    super.dispose();
  }

  String _deriveUsernameFromEmail(String raw) {
    final clean = raw.trim().toLowerCase();
    final localPart = clean.contains('@') ? clean.split('@').first : clean;
    final safe = localPart.replaceAll(RegExp(r'[^a-z0-9._-]'), '');
    return safe.length >= 3 ? safe.substring(0, math.min(safe.length, 24)) : 'user_${DateTime.now().millisecondsSinceEpoch % 10000}';
  }

  @override
  Widget build(BuildContext context) {
    final ctrl = context.watch<PolandController>();
    final bg = Theme.of(context).scaffoldBackgroundColor;

    final canSubmitEmail = !ctrl.authBusy &&
        _emailCtrl.text.trim().length >= 3 &&
        _passwordCtrl.text.length >= 6;
    final canSubmitPhone = !ctrl.authBusy &&
        _phoneCtrl.text.trim().replaceAll(RegExp(r'\s+'), '').length >= 10 &&
        _passwordCtrl.text.length >= 6;

    return Scaffold(
      appBar: widget.asModal
          ? AppBar(
              title: const Text('اتصال حساب کاربری'),
              backgroundColor: Colors.transparent,
              elevation: 0,
            )
          : null,
      body: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              PolandColors.duoGreen.withValues(alpha: 0.14),
              bg,
              bg,
            ],
          ),
        ),
        child: SafeArea(
          child: Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 520),
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    const SizedBox(height: 10),
                    const AnimatedPolandPanda(
                      mood: PandaMood.eatingBamboo,
                      size: 156,
                    ),
                    const SizedBox(height: 14),
                    Text(
                      widget.asModal ? 'اتصال حساب کاربری پولند' : 'به پولند خوش آمدی!',
                      textAlign: TextAlign.center,
                      style: context.tt.headlineMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'یادگیری استاندارد ۹ زبان زنده دنیا (A1 تا C2) با تلفظ فارسی، گوینده اختصاصی هر زبان، لیگ هفتگی و ذخیره پیشرفت',
                      textAlign: TextAlign.center,
                      style: context.tt.bodyMedium?.copyWith(
                        color: context.cs.onSurfaceVariant,
                        height: 1.57,
                      ),
                    ),
                    const SizedBox(height: 24),

                    if (ctrl.authError != null) ...[
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(12),
                        margin: const EdgeInsets.only(bottom: 14),
                        decoration: BoxDecoration(
                          color: context.polandColors.errorContainer,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: PolandColors.heartRuby),
                        ),
                        child: Text(
                          ctrl.authError!,
                          style: context.tt.bodySmall?.copyWith(
                            color: PolandColors.heartRuby,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],

                    // Primary Hero CTA: Sign in with Google
                    GoogleSignInButton(
                      text: 'ورود و ثبت‌نام سریع با گوگل',
                      busy: ctrl.authBusy,
                      onPressed: () async {
                        await ctrl.signInWithGoogle();
                        if (widget.asModal && ctrl.settings.isSignedIn && context.mounted) {
                          Navigator.of(context).pop();
                        }
                      },
                    ),

                    const SizedBox(height: 14),

                    // Alternative Email/Password or Phone Toggle
                    Row(
                      children: [
                        Expanded(child: Divider(color: context.polandColors.border)),
                        TextButton(
                          onPressed: () => setState(() => _showAltForm = !_showAltForm),
                          child: Text(
                            _showAltForm
                                ? 'بستن ورود با ایمیل یا شماره تلفن'
                                : 'یا ورود با ایمیل و رمز عبور / شماره تلفن',
                            style: context.tt.labelMedium?.copyWith(
                              color: context.cs.onSurfaceVariant,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        Expanded(child: Divider(color: context.polandColors.border)),
                      ],
                    ),

                    AnimatedSize(
                      duration: const Duration(milliseconds: 240),
                      curve: Curves.easeOutCubic,
                      child: _showAltForm
                          ? Container(
                              margin: const EdgeInsets.only(top: 6),
                              padding: const EdgeInsets.all(14),
                              decoration: BoxDecoration(
                                color: context.cs.surface,
                                borderRadius: BorderRadius.circular(18),
                                border: Border.all(
                                  color: context.polandColors.border,
                                  width: 1.5,
                                ),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  SegmentedButton<_AltAuthMode>(
                                    segments: const [
                                      ButtonSegment(
                                        value: _AltAuthMode.emailPassword,
                                        icon: Icon(Icons.email_outlined, size: 18),
                                        label: Text('ایمیل و رمز'),
                                      ),
                                      ButtonSegment(
                                        value: _AltAuthMode.phone,
                                        icon: Icon(Icons.phone_android_rounded, size: 18),
                                        label: Text('شماره تلفن'),
                                      ),
                                    ],
                                    selected: {_altMode},
                                    onSelectionChanged: (s) => setState(() => _altMode = s.first),
                                  ),
                                  const SizedBox(height: 12),
                                  if (_altMode == _AltAuthMode.emailPassword) ...[
                                    TextField(
                                      controller: _emailCtrl,
                                      keyboardType: TextInputType.emailAddress,
                                      textDirection: TextDirection.ltr,
                                      onChanged: (_) => setState(() {}),
                                      decoration: InputDecoration(
                                        labelText: 'ایمیل (مثلاً name@example.com)',
                                        prefixIcon: const Icon(Icons.alternate_email_rounded),
                                        border: OutlineInputBorder(
                                          borderRadius: BorderRadius.circular(14),
                                        ),
                                      ),
                                    ),
                                  ] else ...[
                                    TextField(
                                      controller: _phoneCtrl,
                                      keyboardType: TextInputType.phone,
                                      textDirection: TextDirection.ltr,
                                      onChanged: (_) => setState(() {}),
                                      decoration: InputDecoration(
                                        labelText: 'شماره تلفن (مثلاً 09123456789)',
                                        prefixIcon: const Icon(Icons.phone_rounded),
                                        border: OutlineInputBorder(
                                          borderRadius: BorderRadius.circular(14),
                                        ),
                                      ),
                                    ),
                                  ],
                                  const SizedBox(height: 10),
                                  TextField(
                                    controller: _passwordCtrl,
                                    obscureText: true,
                                    onChanged: (_) => setState(() {}),
                                    decoration: InputDecoration(
                                      labelText: 'رمز عبور (حداقل ۶ کاراکتر)',
                                      prefixIcon: const Icon(Icons.lock_rounded),
                                      border: OutlineInputBorder(
                                        borderRadius: BorderRadius.circular(14),
                                      ),
                                    ),
                                  ),
                                  if (_altMode == _AltAuthMode.emailPassword)
                                    Align(
                                      alignment: AlignmentDirectional.centerStart,
                                      child: TextButton(
                                        onPressed: () => setState(
                                            () => _isRegisterMode = !_isRegisterMode),
                                        child: Text(
                                          _isRegisterMode
                                              ? 'قبلاً حساب ساختی؟ ورود'
                                              : 'حساب نداری؟ ثبت‌نام',
                                        ),
                                      ),
                                    )
                                  else
                                    const SizedBox(height: 12),
                                  TactileButton(
                                    text: _altMode == _AltAuthMode.phone
                                        ? 'ورود / ثبت‌نام با شماره تلفن'
                                        : (_isRegisterMode ? 'ثبت‌نام با ایمیل' : 'ورود با ایمیل'),
                                    loading: ctrl.authBusy,
                                    onPressed: (_altMode == _AltAuthMode.phone
                                            ? canSubmitPhone
                                            : canSubmitEmail)
                                        ? () async {
                                            if (_altMode == _AltAuthMode.phone) {
                                              await ctrl.signInWithPhone(
                                                phone: _phoneCtrl.text.trim(),
                                                password: _passwordCtrl.text,
                                                displayName: ctrl.profile.displayName,
                                              );
                                            } else if (_isRegisterMode) {
                                              final rawEmail = _emailCtrl.text.trim();
                                              await ctrl.registerWithPassword(
                                                username: _deriveUsernameFromEmail(rawEmail),
                                                email: rawEmail.contains('@') ? rawEmail : '',
                                                password: _passwordCtrl.text,
                                                displayName: ctrl.profile.displayName,
                                              );
                                            } else {
                                              await ctrl.loginWithPassword(
                                                username: _emailCtrl.text.trim(),
                                                password: _passwordCtrl.text,
                                              );
                                            }
                                            if (widget.asModal &&
                                                ctrl.settings.isSignedIn &&
                                                context.mounted) {
                                              Navigator.of(context).pop();
                                            }
                                          }
                                        : null,
                                  ),
                                ],
                              ),
                            )
                          : const SizedBox.shrink(),
                    ),

                    if (!widget.asModal) ...[
                      const SizedBox(height: 18),
                      ConstrainedBox(
                        constraints: const BoxConstraints(
                          minWidth: double.infinity,
                          minHeight: 48,
                        ),
                        child: TextButton(
                          style: TextButton.styleFrom(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 10,
                            ),
                          ),
                          onPressed: ctrl.continueAsGuest,
                          child: Text(
                            'شروع سریع به‌صورت مهمان',
                            textAlign: TextAlign.center,
                            style: context.tt.labelLarge?.copyWith(
                              fontWeight: FontWeight.w700,
                              color: PolandColors.duoSkyBlue,
                              height: 1.5,
                            ),
                          ),
                        ),
                      ),
                    ],

                    const SizedBox(height: 8),
                    TextButton(
                      onPressed: () => showPolandPrivacyDialog(context),
                      child: Text(
                        'سیاست حریم خصوصی و امنیت داده‌ها',
                        style: context.tt.labelSmall?.copyWith(
                          color: context.cs.onSurfaceVariant,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
