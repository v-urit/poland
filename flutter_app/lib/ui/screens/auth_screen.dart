import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../../viewmodel/poland_controller.dart';
import '../components/animated_poland_panda.dart';
import '../components/tactile_components.dart';
import '../theme/poland_colors.dart';

/// Pure utility for normalizing & validating Iranian mobile numbers and OTP digits
/// (supports Persian `۰-۹`, Arabic `٠-٩`, `+98`, `0098`, `98`, `9...`, and `09...`).
class IranPhoneHelper {
  IranPhoneHelper._();

  static const _persianArabicMap = {
    '۰': '0',
    '۱': '1',
    '۲': '2',
    '۳': '3',
    '۴': '4',
    '۵': '5',
    '۶': '6',
    '۷': '7',
    '۸': '8',
    '۹': '9',
    '٠': '0',
    '١': '1',
    '٢': '2',
    '٣': '3',
    '٤': '4',
    '٥': '5',
    '٦': '6',
    '٧': '7',
    '٨': '8',
    '٩': '9',
  };

  static final RegExp _iranMobileRegex = RegExp(r'^09\d{9}$');

  static String toAsciiDigits(String raw) {
    final buf = StringBuffer();
    for (var i = 0; i < raw.length; i++) {
      final ch = raw[i];
      buf.write(_persianArabicMap[ch] ?? ch);
    }
    return buf.toString();
  }

  /// Normalizes any Iranian mobile format to `09XXXXXXXXX`, or returns empty string if invalid.
  static String normalizePhone(String raw) {
    var digits = toAsciiDigits(raw).replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.startsWith('0098')) {
      digits = '0${digits.substring(4)}';
    } else if (digits.startsWith('98') && digits.length == 12) {
      digits = '0${digits.substring(2)}';
    } else if (digits.length == 10 && digits.startsWith('9')) {
      digits = '0$digits';
    }
    return _iranMobileRegex.hasMatch(digits) ? digits : '';
  }

  static bool isValidPhone(String raw) => normalizePhone(raw).isNotEmpty;

  static String normalizeOtpDigits(String raw) =>
      toAsciiDigits(raw).replaceAll(RegExp(r'[^0-9]'), '');

  static String formatDisplay(String normalizedPhone) {
    final clean = normalizePhone(normalizedPhone);
    if (clean.isEmpty) return normalizedPhone;
    return '${clean.substring(0, 4)} ${clean.substring(4, 7)} ${clean.substring(7)}';
  }
}

Future<void> showPolandPrivacyDialog(BuildContext context) {
  return showDialog<void>(
    context: context,
    builder: (ctx) => AlertDialog(
      icon: Icon(Icons.shield_rounded, color: ctx.polandColors.onlineInk, size: 32),
      title: const Text(
        'سیاست حریم خصوصی مِسترا',
        textAlign: TextAlign.center,
        style: TextStyle(fontWeight: FontWeight.w800),
      ),
      content: const SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'اپلیکیشن مِسترا به حریم خصوصی شما احترام می‌گذارد و صرفاً حداقل اطلاعات لازم برای ذخیره پیشرفت یادگیری را نگهداری می‌کند:',
            ),
            SizedBox(height: 10),
            Text(
              '• ورود با شماره موبایل (کد تأیید پیامکی): صرفاً برای شناسایی امن حساب کاربری و ذخیره پیشرفت یادگیری شما استفاده می‌شود و شماره شما هرگز در اختیار دیگران قرار نمی‌گیرد.',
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

enum _OtpFlowStep { enterPhone, enterCode }

/// Phone authentication and local guest entry.
class AuthScreen extends StatefulWidget {
  final bool asModal;
  const AuthScreen({super.key, this.asModal = false});

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  _OtpFlowStep _step = _OtpFlowStep.enterPhone;
  String _normalizedPhone = '';
  String _maskedPhone = '';
  final _resendSecondsLeft = ValueNotifier<int>(0);
  String _cooldownPhone = '';
  int _codeLength = 6;
  Timer? _resendTimer;

  final _phoneCtrl = TextEditingController();
  final _otpCtrl = TextEditingController();

  @override
  void dispose() {
    _resendTimer?.cancel();
    _resendSecondsLeft.dispose();
    _phoneCtrl.dispose();
    _otpCtrl.dispose();
    super.dispose();
  }

  void _startResendCountdown(String phone, int seconds) {
    _resendTimer?.cancel();
    _cooldownPhone = phone;
    _resendSecondsLeft.value = seconds;
    if (seconds <= 0) return;
    final deadline = DateTime.now().add(Duration(seconds: seconds));
    _resendTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      // Reconcile skipped ticks when returning from the SMS app.
      final remaining = deadline.difference(DateTime.now()).inMilliseconds;
      final left = (remaining / 1000).ceil().clamp(0, seconds - timer.tick.clamp(0, seconds));
      _resendSecondsLeft.value = left;
      if (left == 0) timer.cancel();
    });
  }

  Future<void> _requestOtp(PolandController ctrl) async {
    final normalized = IranPhoneHelper.normalizePhone(_phoneCtrl.text);
    if (normalized.isEmpty || ctrl.authBusy) return;
    if (normalized == _cooldownPhone && _resendSecondsLeft.value > 0) return;
    final res = await ctrl.sendPhoneOtp(phone: normalized);
    if (!mounted) return;
    if (res == null) {
      final wait = ctrl.otpRetryAfterSeconds ?? 0;
      if (wait > 0) _startResendCountdown(normalized, wait);
      return;
    }

    _otpCtrl.clear();
    setState(() {
      _normalizedPhone = res.phone.isNotEmpty ? res.phone : normalized;
      _maskedPhone = res.maskedPhone.isNotEmpty
          ? res.maskedPhone
          : IranPhoneHelper.formatDisplay(_normalizedPhone);
      _codeLength = res.codeLength.clamp(4, 8);
      _step = _OtpFlowStep.enterCode;
    });
    _startResendCountdown(normalized, res.resendAfterSeconds > 0 ? res.resendAfterSeconds : 60);
  }

  Future<void> _submitOtpCode(PolandController ctrl) async {
    final cleanCode = IranPhoneHelper.normalizeOtpDigits(_otpCtrl.text);
    if (ctrl.authBusy || cleanCode.length != _codeLength || _normalizedPhone.isEmpty) return;

    final ok = await ctrl.verifyPhoneOtp(
      phone: _normalizedPhone,
      code: cleanCode,
      displayName: ctrl.profile.displayName,
    );
    if (!mounted) return;
    if (ok && widget.asModal && ctrl.settings.isSignedIn) {
      Navigator.of(context).pop();
    }
  }

  void _editPhoneNumber(PolandController ctrl) {
    ctrl.clearAuthError();
    setState(() {
      _step = _OtpFlowStep.enterPhone;
      _otpCtrl.clear();
    });
  }

  @override
  Widget build(BuildContext context) {
    final ctrl = context.watch<PolandController>();
    final bg = Theme.of(context).scaffoldBackgroundColor;
    final compact = MediaQuery.viewInsetsOf(context).bottom > 0 ||
        MediaQuery.sizeOf(context).height < 640;
    final motion = !MediaQuery.disableAnimationsOf(context);
    final transition = motion ? const Duration(milliseconds: 240) : Duration.zero;

    final phoneValid = IranPhoneHelper.isValidPhone(_phoneCtrl.text);
    final cleanOtp = IranPhoneHelper.normalizeOtpDigits(_otpCtrl.text);
    final otpValid = cleanOtp.length == _codeLength;

    return PopScope(
      canPop: _step == _OtpFlowStep.enterPhone && !ctrl.authBusy,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && !ctrl.authBusy && _step == _OtpFlowStep.enterCode) {
          _editPhoneNumber(ctrl);
        }
      },
      child: Scaffold(
        appBar: widget.asModal
            ? AppBar(
                title: const Text('ورود با شماره موبایل'),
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
                context.cs.surfaceContainerHighest.withValues(alpha: 0.7),
                bg,
                bg,
              ],
            ),
          ),
          child: SafeArea(
            child: AnimatedAlign(
              duration: transition,
              curve: Curves.easeOutCubic,
              alignment: compact ? Alignment.topCenter : const Alignment(0, -0.40),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 520),
                child: SingleChildScrollView(
                  keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
                  padding: EdgeInsets.symmetric(horizontal: 20, vertical: compact ? 8 : 24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      AnimatedContainer(
                        duration: transition,
                        curve: Curves.easeOutCubic,
                        width: compact ? 68 : 146,
                        height: compact ? 68 : 146,
                        child: AnimatedPolandPanda(
                          mood: _step == _OtpFlowStep.enterPhone
                              ? PandaMood.eatingBamboo
                              : PandaMood.peekingCurious,
                        ),
                      ),
                      if (!compact) ...[
                        const SizedBox(height: 8),
                        Text(
                          widget.asModal ? 'اتصال حساب کاربری مِسترا' : 'به مِسترا خوش آمدی!',
                          textAlign: TextAlign.center,
                          style: context.tt.headlineMedium?.copyWith(fontWeight: FontWeight.w800),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          '۹ زبان، درس‌های کوتاه و تمرین با اُرا',
                          textAlign: TextAlign.center,
                          style: context.tt.bodyMedium?.copyWith(color: context.cs.onSurfaceVariant),
                        ),
                      ],
                      const SizedBox(height: 16),
                      Semantics(
                        label: _step == _OtpFlowStep.enterPhone
                            ? 'مرحله اول از دو، شماره موبایل'
                            : 'مرحله دوم از دو، تأیید شماره',
                        child: SizedBox(
                          width: 92,
                          child: DuolingoProgressBar(
                            progress: _step == _OtpFlowStep.enterPhone ? 0.5 : 1,
                            height: 5,
                            color: context.polandColors.onlineInk,
                          ),
                        ),
                      ),
                      const SizedBox(height: 14),

                      if (ctrl.authError != null) ...[
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(12),
                          margin: const EdgeInsets.only(bottom: 14),
                          decoration: BoxDecoration(
                            color: context.polandColors.errorContainer,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: context.polandColors.busyInk.withValues(alpha: 0.55),
                            ),
                          ),
                          child: Semantics(
                            liveRegion: true,
                            child: Text(
                              ctrl.authError!,
                              style: context.tt.bodySmall?.copyWith(
                                color: context.polandColors.busyInk,
                                fontWeight: FontWeight.w700,
                                height: 1.5,
                              ),
                            ),
                          ),
                        ),
                      ],

                      AnimatedSize(
                        alignment: Alignment.topCenter,
                        duration: transition,
                        curve: Curves.easeOutCubic,
                        child: Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(18),
                          decoration: BoxDecoration(
                            color: context.cs.surface,
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                              color: context.polandColors.border,
                              width: 1.5,
                            ),
                          ),
                          child: AnimatedSwitcher(
                            duration: transition,
                            switchInCurve: Curves.easeOutCubic,
                            switchOutCurve: Curves.easeInCubic,
                            layoutBuilder: (current, previous) => Stack(
                              alignment: Alignment.topCenter,
                              children: [
                                for (final old in previous)
                                  ExcludeSemantics(child: IgnorePointer(child: old)),
                                if (current != null) current,
                              ],
                            ),
                            child: _step == _OtpFlowStep.enterPhone
                                ? _buildPhoneEntryStep(context, ctrl, phoneValid)
                                : _buildOtpVerifyStep(context, ctrl, otpValid),
                          ),
                        ),
                      ),

                      const SizedBox(height: 12),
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
      ),
    );
  }

  Widget _buildPhoneEntryStep(
    BuildContext context,
    PolandController ctrl,
    bool phoneValid,
  ) {
    return Column(
      key: const ValueKey('otp_step_phone'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (!widget.asModal) ...[
          const SizedBox(height: 8),
          OutlinedButton.icon(
            key: const Key('guest_entry'),
            onPressed: ctrl.authBusy ? null : ctrl.enterGuest,
            icon: const Icon(Icons.person_outline_rounded),
            label: const Text('ورود به عنوان مهمان'),
          ),
        ],
        const SizedBox(height: 12),
        Row(
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: context.cs.surfaceContainerHighest,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: context.polandColors.border),
              ),
              child: Icon(
                Icons.sms_outlined,
                size: 20,
                color: context.cs.onSurface,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                'ورود و ثبت‌نام با شماره موبایل',
                style: context.tt.titleSmall?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        TextField(
          key: const Key('auth_phone_input'),
          controller: _phoneCtrl,
          readOnly: ctrl.authBusy,
          textInputAction: TextInputAction.done,
          keyboardType: TextInputType.phone,
          textDirection: TextDirection.ltr,
          textAlign: TextAlign.left,
          autofillHints: const [AutofillHints.telephoneNumber],
          inputFormatters: [
            FilteringTextInputFormatter.allow(RegExp(r'[0-9۰-۹٠-٩+() -]')),
            LengthLimitingTextInputFormatter(24),
          ],
          onChanged: (_) {
            if (ctrl.authError != null) ctrl.clearAuthError();
            setState(() {});
          },
          onSubmitted: (_) {
            if (phoneValid && !ctrl.authBusy) _requestOtp(ctrl);
          },
          decoration: InputDecoration(
            labelText: 'شماره موبایل',
            floatingLabelBehavior: FloatingLabelBehavior.always,
            errorText: !phoneValid && IranPhoneHelper.normalizeOtpDigits(_phoneCtrl.text).length >= 11
                ? 'شماره موبایل را بررسی کن'
                : null,
            hintText: '09123456789',
            hintStyle: TextStyle(color: context.cs.onSurfaceVariant.withValues(alpha: 0.65)),
            prefixIcon: const Icon(Icons.phone_android_rounded),
            suffixIcon: !ctrl.authBusy && _phoneCtrl.text.isNotEmpty
                ? IconButton(
                    tooltip: 'پاک کردن شماره',
                    icon: const Icon(Icons.close_rounded, size: 18),
                    onPressed: () {
                      _phoneCtrl.clear();
                      setState(() {});
                    },
                  )
                : null,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
            ),
          ),
        ),
        const SizedBox(height: 14),
        ValueListenableBuilder<int>(
          valueListenable: _resendSecondsLeft,
          builder: (_, seconds, __) {
            final waiting = seconds > 0 &&
                _cooldownPhone == IranPhoneHelper.normalizePhone(_phoneCtrl.text);
            return TactileButton(
              key: const Key('auth_send_otp_btn'),
              text: waiting ? 'دریافت کد تا $seconds ثانیه دیگر' : 'دریافت کد تأیید',
              loading: ctrl.authBusy,
              onPressed: !waiting && !ctrl.authBusy && phoneValid ? () => _requestOtp(ctrl) : null,
            );
          },
        ),

      ],
    );
  }

  Widget _buildOtpVerifyStep(
    BuildContext context,
    PolandController ctrl,
    bool otpValid,
  ) {
    return Column(
      key: const ValueKey('otp_step_verify'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: context.cs.surfaceContainerHighest,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: context.polandColors.border),
              ),
              child: Icon(
                Icons.verified_user_outlined,
                size: 20,
                color: context.cs.onSurface,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'کد تأیید را وارد کنید',
                    style: context.tt.titleSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'کد $_codeLength رقمی به شماره \u2066$_maskedPhone\u2069 پیامک شد',
                    style: context.tt.bodySmall?.copyWith(
                      color: context.cs.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: TextButton.icon(
            style: TextButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              minimumSize: const Size(0, 44),
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            onPressed: ctrl.authBusy ? null : () => _editPhoneNumber(ctrl),
            icon: const Icon(Icons.edit_outlined, size: 15),
            label: const Text(
              'تغییر شماره',
              style: TextStyle(fontWeight: FontWeight.w700, fontSize: 12.5),
            ),
          ),
        ),
        const SizedBox(height: 12),
        TextField(
          key: const Key('auth_otp_input'),
          controller: _otpCtrl,
          readOnly: ctrl.authBusy,
          enableSuggestions: false,
          autocorrect: false,
          textInputAction: TextInputAction.done,
          inputFormatters: [
            FilteringTextInputFormatter.allow(RegExp(r'[0-9۰-۹٠-٩]')),
          ],
          keyboardType: TextInputType.number,
          textDirection: TextDirection.ltr,
          textAlign: TextAlign.center,
          autofocus: true,
          autofillHints: const [AutofillHints.oneTimeCode],
          maxLength: _codeLength,
          style: context.tt.headlineSmall?.copyWith(
            fontWeight: FontWeight.w800,
            letterSpacing: _codeLength > 6 ? 4 : 7,
          ),
          onChanged: (_) {
            if (ctrl.authError != null) ctrl.clearAuthError();
            setState(() {});
          },
          onSubmitted: (_) {
            if (otpValid && !ctrl.authBusy) _submitOtpCode(ctrl);
          },
          decoration: InputDecoration(
            counterText: '',
            labelText: 'کد تأیید',
            floatingLabelBehavior: FloatingLabelBehavior.always,
            hintText: List.filled(_codeLength, '•').join(' '),
            hintStyle: TextStyle(
              letterSpacing: 6,
              color: context.cs.onSurfaceVariant.withValues(alpha: 0.5),
            ),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
            ),
          ),
        ),
        const SizedBox(height: 14),
        TactileButton(
          key: const Key('auth_verify_otp_btn'),
          text: 'تأیید و ورود',
          loading: ctrl.authBusy,
          backgroundColor: context.cs.primary,
          shadowColor:
              context.isDark ? const Color(0xFFD4D4D8) : const Color(0xFF09090B),
          textColor: context.cs.onPrimary,
          onPressed: (!ctrl.authBusy && otpValid) ? () => _submitOtpCode(ctrl) : null,
        ),
        const SizedBox(height: 10),
        Center(
          child: ValueListenableBuilder<int>(
            valueListenable: _resendSecondsLeft,
            builder: (_, seconds, __) => seconds > 0
                ? Text(
                    'ارسال مجدد کد تا $seconds ثانیه دیگر',
                    style: context.tt.labelMedium?.copyWith(
                      color: context.cs.onSurfaceVariant,
                      fontWeight: FontWeight.w600,
                    ),
                  )
                : TextButton.icon(
                    onPressed: ctrl.authBusy ? null : () => _requestOtp(ctrl),
                    icon: const Icon(Icons.refresh_rounded, size: 18),
                    label: const Text(
                      'ارسال مجدد کد تأیید',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
          ),
        ),
      ],
    );
  }
}
