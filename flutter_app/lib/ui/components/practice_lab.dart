import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:permission_handler/permission_handler.dart';
import '../../system/practice_signal.dart';

class PracticeLab extends StatefulWidget {
  final String text;
  final String locale;
  const PracticeLab({super.key, required this.text, required this.locale});
  static bool get supported => !kIsWeb && defaultTargetPlatform == TargetPlatform.android;
  @override
  State<PracticeLab> createState() => _PracticeLabState();
}

class _PracticeLabState extends State<PracticeLab> with WidgetsBindingObserver {
  static const channel = MethodChannel('ir.mestra.app/practice');
  Uint8List? example, attempt;
  int rate = 16000;
  SpeechTrace? model, learner;
  String? busy, message;
  bool recording = false;
  int epoch = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  void _cancel() {
    epoch++;
    channel.invokeMethod<void>('cancel').catchError((Object _) {});
    attempt = null;
    learner = null;
    recording = false;
    busy = null;
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _cancel();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused && mounted) {
      setState(() {
        _cancel();
        message = 'تمرین متوقف شد. می‌توانی دوباره ضبط کنی.';
      });
    }
  }

  Future<void> run(String action) async {
    if (busy != null) return;
    final id = ++epoch;
    bool active() => mounted && id == epoch;
    setState(() {
      busy = action;
      message = null;
    });
    try {
      if (action == 'record') {
        final permission = await Permission.microphone.request();
        if (!active()) return;
        if (!permission.isGranted) {
          message = 'برای ضبط، دسترسی میکروفون را در تنظیمات برنامه فعال کن.';
          return;
        }
        setState(() {
          recording = true;
          attempt = null;
          learner = null;
        });
        final bytes = await channel.invokeMethod<Uint8List>('capture');
        if (!active() || bytes == null) return;
        setState(() => recording = false);
        final trace = await compute(_measure, (bytes, 16000));
        if (!active()) return;
        learner = trace;
        if (bytes.length > 3200) attempt = bytes;
        message = trace.problem;
      } else {
        if (action == 'sample' && example == null) {
          final data = await channel.invokeMapMethod<String, dynamic>('reference', {
            'text': widget.text, 'locale': widget.locale,
          });
          if (!active() || data == null) return;
          final bytes = data['pcm'] as Uint8List;
          final hz = data['rate'] as int;
          final trace = await compute(_measure, (bytes, hz));
          if (!active()) return;
          rate = hz;
          example = bytes;
          model = trace;
          if (!trace.valid) message = 'آهنگ این نمونه قابل مقایسه نیست.';
        }
        if (!active()) return;
        await channel.invokeMethod<void>('play', {
          'pcm': action == 'sample' ? example : attempt,
          'rate': action == 'sample' ? rate : 16000,
        });
      }
    } on PlatformException catch (error) {
      if (active()) {
        message = error.code == 'voice'
            ? 'صدای آفلاین این زبان در دسترس نیست. از تنظیمات تبدیل متن به گفتار گوشی نصبش کن. ضبط و بازپخش همچنان فعال است.'
            : 'عملیات صوتی انجام نشد. دوباره امتحان کن.';
      }
    } catch (_) {
      if (active()) message = 'این قابلیت روی دستگاه در دسترس نیست.';
    } finally {
      if (active()) setState(() { busy = null; recording = false; });
    }
  }

  static SpeechTrace _measure((Uint8List, int) v) => SpeechTrace.measure(v.$1, v.$2);

  Future<void> stop() async {
    setState(() => recording = false);
    try {
      await channel.invokeMethod<void>('stop');
    } on PlatformException {
      if (mounted) setState(_cancel);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final ref = model, mine = learner;
    return SafeArea(child: SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          Expanded(child: Text('تمرین ریتم و آهنگ جمله', style: theme.textTheme.titleLarge)),
          const CloseButton(),
        ]),
        Text(widget.text, textAlign: TextAlign.center, style: theme.textTheme.headlineSmall,
            textDirection: widget.locale.startsWith('ar') ? TextDirection.rtl : TextDirection.ltr),
        const SizedBox(height: 12),
        Text('نمونه را بشنو و خودت تکرار کن. این ضبط فقط روی گوشی می‌ماند و با بستن پنجره پاک می‌شود.',
            style: theme.textTheme.bodyMedium),
        const SizedBox(height: 10),
        OutlinedButton.icon(
          onPressed: busy == null ? () => run('sample') : null,
          icon: const Icon(Icons.volume_up_rounded), label: const Text('شنیدن نمونهٔ گوشی'),
        ),
        FilledButton.icon(
          onPressed: recording ? stop : busy == null ? () => run('record') : null,
          icon: Icon(recording ? Icons.stop_circle_outlined : Icons.mic_none),
          label: Text(recording ? 'پایان ضبط' : 'ضبط صدای من · حداکثر ۱۰ ثانیه'),
        ),
        if (attempt != null)
          OutlinedButton.icon(onPressed: busy == null ? () => run('replay') : null,
              icon: const Icon(Icons.replay), label: const Text('صدای من را پخش کن')),
        if (busy != null) const LinearProgressIndicator(),
        if (message != null) Text(message!, style: TextStyle(color: theme.colorScheme.error)),
        if (mine != null && mine.valid) ...[
          const SizedBox(height: 12),
          Text('صدای تو · ${mine.seconds.toStringAsFixed(1)} ثانیه',
              style: TextStyle(color: theme.colorScheme.primary, fontWeight: FontWeight.bold)),
          if (ref != null && ref.valid)
            Text('نمونه · ${ref.seconds.toStringAsFixed(1)} ثانیه',
                style: TextStyle(color: theme.colorScheme.tertiary)),
          const SizedBox(height: 8),
          SizedBox(height: 84, child: CustomPaint(painter: _Contour(mine, ref, theme.colorScheme))),
          const Text('زیر و بمی نسبی صدا از چپ به راست'),
          if (ref != null && ref.valid)
            for (final line in mine.compare(ref)) Padding(
              padding: const EdgeInsets.only(top: 6), child: Text(line)),
          const SizedBox(height: 6),
          Text('این مقایسه نمرهٔ لهجه یا صحت تک‌تک آواها را تعیین نمی‌کند.', style: theme.textTheme.bodySmall),
        ],
      ]),
    ));
  }
}

class _Contour extends CustomPainter {
  final SpeechTrace mine;
  final SpeechTrace? ref;
  final ColorScheme colors;
  _Contour(this.mine, this.ref, this.colors);
  @override
  void paint(Canvas canvas, Size size) {
    void draw(SpeechTrace trace, Color color, double width) {
      if (!trace.valid || trace.contour.length < 2) return;
      final path = Path();
      for (var i = 0; i < trace.contour.length; i++) {
        final x = size.width*i/(trace.contour.length-1);
        final y = size.height*(.5-trace.contour[i]/18);
        if (i == 0) { path.moveTo(x,y); } else { path.lineTo(x,y); }
      }
      canvas.drawPath(path, Paint()..style = PaintingStyle.stroke..strokeWidth = width
          ..strokeJoin = StrokeJoin.round..color = color);
    }
    if (ref != null) draw(ref!, colors.tertiary, 5);
    draw(mine, colors.primary, 2.5);
  }
  @override
  bool shouldRepaint(_Contour old) => mine != old.mine || ref != old.ref || colors != old.colors;
}
