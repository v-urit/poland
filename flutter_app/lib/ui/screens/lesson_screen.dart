import 'package:permission_handler/permission_handler.dart';
import '../components/tappable_gloss_text.dart';
import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:speech_to_text/speech_to_text.dart';
import '../../data/curriculum/answer_grader.dart';
import '../../data/curriculum/persian_pronunciation_engine.dart';
import '../../data/curriculum/visual_concept_catalog.dart';
import '../../data/models/models.dart';
import '../../system/audio_feedback_manager.dart';
import '../../viewmodel/poland_controller.dart';
import '../components/animated_poland_panda.dart';
import '../components/halftone_dot_ripple.dart';
import '../components/lesson_prompts.dart';
import '../components/myket_review_card.dart';
import '../components/vector_object_art.dart';
import '../components/pronunciation_text.dart';
import '../components/tactile_components.dart';
import '../theme/poland_colors.dart';

/// Full-screen interactive Lesson Player supporting all 10 exercise types,
/// live speech recognition, AI mistake explanation, timed countdown, and victory celebration.
class LessonScreen extends StatefulWidget {
  const LessonScreen({super.key});

  @override
  State<LessonScreen> createState() => _LessonScreenState();
}

class _LessonScreenState extends State<LessonScreen> with WidgetsBindingObserver {
  String _lastExerciseId = '';

  // Per-exercise local input states
  String? _selectedOption;
  final List<String> _chosenWordBank = [];
  List<String> _availableWordBank = [];
  final TextEditingController _typeCtrl = TextEditingController();

  // MatchingPairs state
  List<String> _leftItems = [];
  List<String> _rightItems = [];
  String? _pickedLeft;
  String? _pickedRight;
  final Set<String> _matchedLeft = {};
  final Set<String> _matchedRight = {};
  String? _wrongPairHint;
  String? _positivePairHint;

  // Speaking state
  final SpeechToText _stt = SpeechToText();
  bool _sttListening = false;
  String _sttHeard = '';
  bool _typingInstead = false;
  bool _startingMic = false;
  String? _micError;
  int _speechRequest = 0;
  static const _offline = MethodChannel('ir.mestra.app/offline');
  bool _local = false;
  bool _hasLocalEngine = false;
  bool _useDevice = false;
  late final Future<bool> _engineCheck;

  Future<bool> _checkEngine() async {
    try {
      final installed = await _offline.invokeMethod<bool>('available') ?? false;
      if (mounted && installed) setState(() => _hasLocalEngine = true);
      return installed;
    } on MissingPluginException {
      return false;
    } on PlatformException {
      return false;
    }
  }
  bool _finalizing = false;
  Timer? _finishTimeout;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _engineCheck = _checkEngine();
    _offline.setMethodCallHandler((call) async {
      final args = call.arguments as Map;
      if (!mounted || !_local || args['id'] != _speechRequest) return;
      setState(() {
        if (call.method == 'listening') {
          _startingMic = false;
          _sttListening = true;
        } else if (call.method == 'partial') {
          _sttHeard = args['text'] as String;
        } else {
          _finishTimeout?.cancel();
          _startingMic = _sttListening = _finalizing = false;
          _sttHeard = args['text'] as String;
          if (call.method == 'error') {
            _micError = 'ضبط آفلاین انجام نشد. دوباره تلاش کن یا بنویس.';
          } else if (_sttHeard.trim().isEmpty) {
            _micError = 'صدایی تشخیص داده نشد. دوباره بگو.';
          }
        }
      });
    });
  }

  void _cancelReader() {
    _finishTimeout?.cancel();
    if (_local) {
      unawaited(_offline.invokeMethod<void>('cancel'));
    } else if (_sttListening || _finalizing) {
      unawaited(_stt.cancel());
    }
    _local = _finalizing = _startingMic = _sttListening = false;
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused && (_startingMic || _sttListening || _finalizing)) {
      _speechRequest++;
      setState(() {
        _cancelReader();
        _sttHeard = '';
      });
    }
  }

  void _awaitFinal() {
    final request = _speechRequest;
    _finishTimeout?.cancel();
    _finishTimeout = Timer(const Duration(seconds: 6), () {
      if (!mounted || request != _speechRequest || !_finalizing) return;
      _speechRequest++;
      setState(() {
        _cancelReader();
        _micError = 'نتیجهٔ نهایی نرسید. یک بار دیگر بگو.';
        _sttHeard = '';
      });
    });
    setState(() {
      _sttListening = false;
      _finalizing = true;
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _offline.setMethodCallHandler(null);
    _typeCtrl.dispose();
    _speechRequest++;
    _cancelReader();
    super.dispose();
  }

  void _resetForExercise(Exercise ex) {
    _speechRequest++;
    _cancelReader();
    _micError = null;
    _typingInstead = false;
    _startingMic = false;
    _lastExerciseId = ex.id;
    _selectedOption = null;
    _chosenWordBank.clear();
    _typeCtrl.clear();
    _pickedLeft = null;
    _pickedRight = null;
    _matchedLeft.clear();
    _matchedRight.clear();
    _wrongPairHint = null;
    _positivePairHint = null;
    _sttHeard = '';
    _sttListening = false;

    if (ex is WordBankExercise) {
      _availableWordBank = [...ex.orderedTokens, ...ex.distractors]..shuffle(Random(ex.id.hashCode));
    } else if (ex is MatchingPairsExercise) {
      _leftItems = ex.pairs.map((p) => p.$1).toList();
      _rightItems = ex.pairs.map((p) => p.$2).toList()..shuffle(Random(ex.id.hashCode + 3));
    }
  }

  void _speak(String text, String langTag, {bool slow = false}) {
    if (_startingMic || _sttListening || _finalizing) return;
    AudioFeedbackManager.instance.speak(text, languageTag: langTag, slow: slow);
  }

  Future<void> _toggleMic(String langTag) async {
    if (_startingMic || _finalizing) return;
    if (_sttListening) {
      final active = _speechRequest;
      _awaitFinal();
      try {
        if (_local) {
          await _offline.invokeMethod<void>('stop');
        } else {
          await _stt.stop();
        }
      } catch (_) {
        if (mounted && active == _speechRequest) {
          setState(() {
            _cancelReader();
            _sttHeard = '';
            _micError = 'ضبط متوقف نشد. دوباره تلاش کن.';
          });
        }
      }
      return;
    }
    final request = ++_speechRequest;
    bool current() => mounted && request == _speechRequest;
    const unavailable = 'میکروفون در دسترس نیست. دسترسی را بررسی کن یا پاسخ را بنویس.';
    setState(() {
      _startingMic = true;
      _micError = null;
      _sttHeard = '';
    });
    try {
      await AudioFeedbackManager.instance.stopSpeaking();
      if (!current()) return;
      final local = await _engineCheck && !_useDevice;
      if (!current()) return;
      if (local) {
        final permission = await Permission.microphone.request();
        if (!current()) return;
        if (!permission.isGranted) {
          setState(() => _micError = unavailable);
          return;
        }
        _local = true;
        await _offline.invokeMethod<void>('start', {
          'id': request,
          'lang': langTag.toLowerCase().split(RegExp('[-_]')).first,
        });
        return;
      }
      final ok = await _stt.initialize(
        onError: (_) {
          if (mounted && !_local && (_sttListening || _finalizing)) {
            setState(() {
              _finalizing = _sttListening = false;
              _micError = unavailable;
              _sttHeard = '';
            });
          }
        },
        onStatus: (status) {
          if (mounted && !_local && _sttListening && (status == 'done' || status == 'notListening')) {
            _awaitFinal();
          }
        },
      );
      if (!current()) return;
      if (!ok) {
        setState(() => _micError = unavailable);
        return;
      }
      final locales = await _stt.locales();
      if (!current()) return;
      final tag = langTag.toLowerCase().replaceAll('-', '_');
      final supported = locales.map((l) => l.localeId)
          .where((id) => id.toLowerCase().split(RegExp('[-_]')).first == tag.split('_').first);
      if (supported.isEmpty) {
        setState(() => _micError = 'تشخیص این زبان روی دستگاه فعال نیست. پاسخ را بنویس.');
        return;
      }
      final locale = supported.firstWhere((id) => id.toLowerCase().replaceAll('-', '_') == tag,
          orElse: () => supported.first);
      setState(() => _sttListening = true);
      await _stt.listen(
        listenOptions: SpeechListenOptions(localeId: locale, partialResults: true),
        onResult: (res) {
          if (!current() || !(_sttListening || _finalizing)) return;
          setState(() {
            _sttHeard = res.recognizedWords;
            if (res.finalResult) {
              _finishTimeout?.cancel();
              _finalizing = _sttListening = false;
              if (_sttHeard.trim().isEmpty) _micError = 'صدایی تشخیص داده نشد. دوباره بگو.';
            }
          });
        },
      );
    } catch (_) {
      if (!current()) return;
      setState(() {
        _cancelReader();
        _sttHeard = '';
        _micError = unavailable;
      });
    } finally {
      if (current() && !_local) setState(() => _startingMic = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final ctrl = context.watch<PolandController>();
    final session = ctrl.activeSession;
    if (session == null) return const SizedBox.shrink();

    // Terminal overlays: Victory, Timed Out, Out of Hearts
    if (session.finishOutcome != null) {
      return _VictoryView(
        session: session,
        onDone: ctrl.exitSession,
        takeMyketReviewTrigger: ctrl.takePendingMyketReviewPrompt,
      );
    }
    if (session.timedOut) {
      return _TerminalNoticeView(
        mood: PandaMood.pickDefeatMood(session.victoryPoseSeed),
        title: 'زمان تموم شد!',
        subtitle: 'اشکالی نداره، یه بار دیگه با آرامش امتحان کن تا بهتر بشه.',
        primaryLabel: 'برگشت به مسیر',
        onPrimary: ctrl.exitSession,
      );
    }
    if (session.outOfHearts && session.feedback == null) {
      return _TerminalNoticeView(
        mood: PandaMood.pickDefeatMood(session.victoryPoseSeed),
        title: 'جانت تموم شد!',
        subtitle: 'می‌تونی با یه تمرین کوتاه رایگان دوباره جان بگیری و برگردی.',
        primaryLabel: 'تمرین رایگان برای ۱ جان',
        onPrimary: () {
          ctrl.exitSession();
          ctrl.startHeartRecoveryPractice();
        },
        secondaryLabel: 'برگشت به مسیر',
        onSecondary: ctrl.exitSession,
      );
    }

    final ex = session.currentExercise;
    if (ex == null) return const SizedBox.shrink();
    if (_lastExerciseId != ex.id) {
      _resetForExercise(ex);
    }

    final feedback = session.feedback;
    final previousMistake = switch (ex) {
      MultipleChoiceExercise() => ex.isPreviousMistake,
      WordBankExercise() => ex.isPreviousMistake,
      TypeTranslationExercise() => ex.isPreviousMistake,
      _ => false,
    };
    final reduced = MediaQuery.disableAnimationsOf(context);

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _showQuitConfirmSheet(context, ctrl);
      },
      child: Scaffold(
        body: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 720),
              child: Column(
                children: [
                  // Top Bar
                  Padding(
                    padding: const EdgeInsets.fromLTRB(12, 10, 12, 6),
                    child: Row(
                      children: [
                        IconButton(
                          onPressed: () => _showQuitConfirmSheet(context, ctrl),
                          icon: const Icon(Icons.close_rounded, size: 28),
                        ),
                        Expanded(
                          child: DuolingoProgressBar(
                            progress: session.progress,
                            color: session.roundNumber >= 4
                                ? PolandColors.duoGold
                                : context.cs.primary,
                          ),
                        ),
                        const SizedBox(width: 10),
                        if (session.timedSecondsLeft != null)
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                            decoration: BoxDecoration(
                              color: session.timedSecondsLeft! <= 15
                                  ? PolandColors.heartRuby
                                  : context.cs.primary,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(
                              '${session.timedSecondsLeft}s ⏱️',
                              style: context.tt.labelMedium?.copyWith(
                                color: session.timedSecondsLeft! <= 15
                                    ? Colors.white
                                    : context.cs.onPrimary,
                              ),
                            ),
                          )
                        else
                          Row(
                            children: [
                              const Icon(Icons.favorite_rounded,
                                  color: PolandColors.heartRuby, size: 22),
                              const SizedBox(width: 4),
                              Text(
                                ctrl.unlimitedHearts ? '∞' : '${ctrl.profile.hearts}',
                                style: context.tt.titleSmall
                                    ?.copyWith(color: PolandColors.heartRuby),
                              ),
                            ],
                          ),
                      ],
                    ),
                  ),

                  // Round subtitle badge (responsive: never overflows on narrow viewports)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            session.subtitleFa,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: context.tt.labelSmall?.copyWith(
                              color: session.roundNumber >= 4
                                  ? context.polandColors.idleInk
                                  : context.cs.onSurfaceVariant,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Text(
                          'تمرین ${session.currentIndex + 1} از ${session.exercises.length}',
                          style: context.tt.labelSmall?.copyWith(fontWeight: FontWeight.w700),
                        ),
                      ],
                    ),
                  ),

                  // Exercise Content
                  Expanded(
                    child: Align(
                      // Use some of the free space on tall screens. Typing and
                      // word selection stay top-aligned as the answer changes.
                      alignment: ex is ImageSelectExercise || ex is ChatCompleteExercise
                          ? const Alignment(0, -0.48)
                          : Alignment.topCenter,
                      child: SingleChildScrollView(
                        key: ValueKey('exercise-${session.currentIndex}-${ex.id}'),
                        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
                        padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
                        child: TweenAnimationBuilder<double>(
                          tween: Tween(begin: 0.0, end: 1.0),
                          duration: reduced ? Duration.zero : const Duration(milliseconds: 220),
                          curve: Curves.easeOutCubic,
                          builder: (_, t, child) => Transform.translate(
                            offset: Offset(0, 8 * (1 - t)),
                            child: Opacity(opacity: 0.80 + 0.20 * t, child: child),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              if (previousMistake)
                                Align(
                                  alignment: AlignmentDirectional.centerStart,
                                  child: Chip(
                                    avatar: Icon(Icons.replay_rounded, color: context.polandColors.idleInk),
                                    backgroundColor: context.polandColors.idleTint,
                                    label: const Text('اشتباه قبلی'),
                                  ),
                                ),
                              _buildExerciseBody(context, session, ex, feedback != null, ctrl),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),

                  // Bottom Check Button OR Animated Slide-Up Feedback Banner
                  ConstrainedBox(
                    constraints: BoxConstraints(
                      maxHeight: max(86.0,
                          (MediaQuery.sizeOf(context).height -
                              MediaQuery.viewInsetsOf(context).bottom -
                              MediaQuery.paddingOf(context).vertical) * 0.53),
                    ),
                    child: SingleChildScrollView(
                      primary: false,
                      child: feedback != null && feedback.isSoClose
                          ? NearMissCard(hint: feedback.positiveNoteFa, onRetry: ctrl.retryCurrentExercise)
                          : AnimatedSwitcher(
                            duration: reduced ? Duration.zero : const Duration(milliseconds: 220),
                            layoutBuilder: (current, previous) => Stack(
                              alignment: Alignment.bottomCenter,
                              children: [
                                for (final old in previous)
                                  ExcludeSemantics(child: IgnorePointer(child: old)),
                                if (current != null) current,
                              ],
                            ),
                            switchInCurve: Curves.easeOutCubic,
                            switchOutCurve: Curves.easeInCubic,
                            transitionBuilder: (child, anim) => SlideTransition(
                              position: Tween<Offset>(
                                begin: const Offset(0, 0.35),
                                end: Offset.zero,
                              ).animate(anim),
                              child: FadeTransition(opacity: anim, child: child),
                            ),
                            child: feedback != null
                                ? _FeedbackBanner(
                                    key: ValueKey('fb_${ex.id}_${feedback.isCorrect}'),
                                    feedback: feedback,
                                    showUserComparison:
                                        ex is TypeTranslationExercise || ex is WordBankExercise,
                                    canSpeakCorrect: ex is! ImageSelectExercise && !feedback.isCorrect &&
                                        PersianPronunciationEngine.looksLikeForeignText(
                                          feedback.correctAnswer,
                                          session.courseId,
                                        ),
                                    onSpeakCorrect: () =>
                                        _speak(feedback.correctAnswer, session.ttsLanguageTag),
                                    onAskPanda: ctrl.askAiWhy,
                                    onContinue: () {
                                      if (session.outOfHearts) {
                                        ctrl.exitSession();
                                      } else {
                                        ctrl.advanceExercise();
                                      }
                                    },
                                  )
                                : Padding(
                                    key: ValueKey('act_${ex.id}'),
                                    padding: const EdgeInsets.fromLTRB(20, 8, 20, 18),
                                    child: _buildPrimaryActionButton(context, session, ex, ctrl),
                                  ),
                          ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildExerciseBody(
    BuildContext context,
    ActiveLessonSession session,
    Exercise ex,
    bool locked,
    PolandController ctrl,
  ) {
    switch (ex) {
      case ImageSelectExercise():
        return ImageSelectionPrompt(
          exercise: ex,
          courseId: session.courseId,
          selected: _selectedOption,
          onListen: () => _speak(ex.targetText, session.ttsLanguageTag),
          onSelect: locked
              ? null
              : (key) {
                  AudioFeedbackManager.instance.playSoftTap();
                  setState(() => _selectedOption = key);
                },
        );
      case ChatCompleteExercise():
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            DialoguePrompt(
              exercise: ex,
              courseId: session.courseId,
              reply: _selectedOption,
              onListen: () => _speak(ex.speakerLineTarget, session.ttsLanguageTag),
            ),
            for (final option in ex.options) ...[
              _OptionTile(
                text: option,
                courseId: session.courseId,
                showForeignPron: true,
                selected: option == _selectedOption,
                revealState: _optionRevealState(session, ex, option),
                onTap: locked
                    ? null
                    : () {
                        AudioFeedbackManager.instance.playSoftTap();
                        setState(() => _selectedOption = option);
                      },
              ),
              const SizedBox(height: 12),
            ],
          ],
        );
      case VocabIntroExercise():
        final concept = VisualConceptCatalog.fromKey(ex.visualConceptKey);
        return Column(
          children: [
            if (ex.indexLabelFa.isNotEmpty)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                decoration: BoxDecoration(
                  color: context.cs.surfaceContainerHighest,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: context.polandColors.border),
                ),
                child: Text(
                  ex.indexLabelFa,
                  style: context.tt.labelMedium?.copyWith(
                    color: context.cs.onSurface,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            const SizedBox(height: 12),
            Text(ex.promptFa, style: context.tt.titleLarge, textAlign: TextAlign.center),
            const SizedBox(height: 18),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: context.cs.surfaceContainerHighest,
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: context.polandColors.border, width: 1.8),
              ),
              child: Column(
                children: [
                  if (concept != null) ...[
                    VectorObjectArt(concept: concept, size: 106),
                    const SizedBox(height: 12),
                  ],
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      IconButton.filled(
                        onPressed: () => _speak(ex.targetText, session.ttsLanguageTag),
                        style: IconButton.styleFrom(
                          backgroundColor: context.cs.primary,
                          foregroundColor: context.cs.onPrimary,
                        ),
                        icon: const Icon(Icons.volume_up_rounded, size: 28),
                      ),
                      const SizedBox(width: 12),
                      IconButton.outlined(
                        onPressed: () => _speak(ex.targetText, session.ttsLanguageTag, slow: true),
                        icon: const Icon(Icons.slow_motion_video_rounded),
                        tooltip: 'تلفظ آهسته',
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  PronunciationText(
                    showHints: true,
                    text: ex.targetText,
                    courseId: session.courseId,
                    textStyle: context.tt.displaySmall,
                  ),
                  const SizedBox(height: 18),
                  const Divider(),
                  const SizedBox(height: 12),
                  Text(
                    ex.meaningFa,
                    style: context.tt.headlineSmall?.copyWith(color: context.polandColors.onlineInk),
                    textAlign: TextAlign.center,
                  ),
                  if (ex.grammarTipFa.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    Text(
                      '💡 ${ex.grammarTipFa}',
                      style: context.tt.bodySmall,
                      textAlign: TextAlign.center,
                    ),
                  ],
                ],
              ),
            ),
          ],
        );

      case MultipleChoiceExercise():
        final showTargetPron = !ex.isReverseFaToEn &&
            PersianPronunciationEngine.looksLikeForeignText(ex.targetText, session.courseId);
        final promptPandaMood = session.feedback?.isCorrect == true
            ? PandaMood.approvingNod
            : (session.feedback?.isCorrect == false
                ? PandaMood.disapprovingShake
                : (session.unitIdForTimedBoss != null
                    ? PandaMood.kungFu
                    : PandaMood.peekingCurious));
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(ex.promptFa, style: context.tt.titleLarge),
            const SizedBox(height: 14),
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                AnimatedPolandPanda(mood: promptPandaMood, size: 88),
                const SizedBox(width: 10),
                Expanded(
                  child: Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: context.cs.surface,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: context.polandColors.border, width: 2),
                    ),
                    child: Row(
                      children: [
                        if (ex.speakTarget && !ex.isReverseFaToEn) ...[
                          IconButton.filled(
                            onPressed: () => _speak(ex.targetText, session.ttsLanguageTag),
                            style: IconButton.styleFrom(
                              backgroundColor: context.cs.primary,
                              foregroundColor: context.cs.onPrimary,
                            ),
                            icon: const Icon(Icons.volume_up_rounded),
                          ),
                          const SizedBox(width: 6),
                          IconButton.outlined(
                            onPressed: () =>
                                _speak(ex.targetText, session.ttsLanguageTag, slow: true),
                            icon: const Icon(Icons.slow_motion_video_rounded, size: 20),
                            tooltip: 'تلفظ آهسته',
                          ),
                          const SizedBox(width: 10),
                        ],
                        Expanded(
                          child: showTargetPron
                              ? PronunciationText(
                    showHints: true,
                                  text: ex.targetText,
                                  courseId: session.courseId,
                                  textStyle: context.tt.titleLarge,
                                  textAlign: TextAlign.start,
                                )
                              : Text(ex.targetText, style: context.tt.titleLarge),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),
            for (final opt in ex.options) ...[
              _OptionTile(
                text: opt,
                courseId: session.courseId,
                showForeignPron: ex.isReverseFaToEn,
                selected: _selectedOption == opt,
                revealState: _optionRevealState(session, ex, opt),
                onTap: locked
                    ? null
                    : () {
                        AudioFeedbackManager.instance.playSoftTap();
                        if (ex.isReverseFaToEn) {
                          _speak(opt, session.ttsLanguageTag);
                        }
                        setState(() => _selectedOption = opt);
                      },
              ),
              const SizedBox(height: 10),
            ],
          ],
        );

      case ListeningExercise():
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(ex.promptFa, style: context.tt.titleLarge),
            const SizedBox(height: 20),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const AnimatedPolandPanda(mood: PandaMood.speaking, size: 78),
                const SizedBox(width: 12),
                GestureDetector(
                  onTap: () => _speak(ex.targetText, session.ttsLanguageTag),
                  child: Container(
                    width: 96,
                    height: 96,
                    decoration: BoxDecoration(
                      color: context.cs.primary,
                      borderRadius: BorderRadius.circular(28),
                      boxShadow: [
                        BoxShadow(
                          color: context.isDark
                              ? const Color(0xFFD4D4D8)
                              : const Color(0xFF09090B),
                          offset: const Offset(0, 5),
                        ),
                      ],
                    ),
                    child: Icon(Icons.volume_up_rounded, color: context.cs.onPrimary, size: 48),
                  ),
                ),
                const SizedBox(width: 16),
                GestureDetector(
                  onTap: () => _speak(ex.targetText, session.ttsLanguageTag, slow: true),
                  child: Container(
                    width: 68,
                    height: 68,
                    decoration: BoxDecoration(
                      color: context.cs.surfaceContainerHighest,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: context.polandColors.border, width: 1.8),
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.speed_rounded, color: context.cs.onSurface, size: 24),
                        Text(
                          'آهسته',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                            color: context.cs.onSurface,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),
            for (final opt in ex.options) ...[
              _OptionTile(
                text: opt,
                courseId: session.courseId,
                showForeignPron:
                    PersianPronunciationEngine.looksLikeForeignText(opt, session.courseId),
                selected: _selectedOption == opt,
                revealState: _optionRevealState(session, ex, opt),
                onTap: locked
                    ? null
                    : () {
                        AudioFeedbackManager.instance.playSoftTap();
                        setState(() => _selectedOption = opt);
                      },
              ),
              const SizedBox(height: 10),
            ],
          ],
        );

      case FillBlankExercise():
        final concept = VisualConceptCatalog.fromKey(ex.visualConceptKey);
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(ex.promptFa, style: context.tt.titleLarge),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: context.cs.surfaceContainerHighest,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: context.polandColors.border, width: 1.5),
              ),
              child: Column(
                children: [
                  if (concept != null) ...[
                    VectorObjectArt(concept: concept),
                    const SizedBox(height: 10),
                  ],
                  PronunciationText(
                    showHints: true,
                    text: ex.sentenceWithBlank.replaceAll('___', _selectedOption ?? '_____'),
                    courseId: session.courseId,
                    showPronunciation: _selectedOption != null,
                    textStyle: context.tt.headlineSmall,
                  ),
                  if (ex.translationFa.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Text(ex.translationFa, style: context.tt.bodySmall, textAlign: TextAlign.center),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 18),
            for (final opt in ex.options) ...[
              _OptionTile(
                text: opt,
                courseId: session.courseId,
                showForeignPron:
                    PersianPronunciationEngine.looksLikeForeignText(opt, session.courseId),
                selected: _selectedOption == opt,
                revealState: _optionRevealState(session, ex, opt),
                onTap: locked
                    ? null
                    : () {
                        AudioFeedbackManager.instance.playSoftTap();
                        setState(() => _selectedOption = opt);
                      },
              ),
              const SizedBox(height: 10),
            ],
          ],
        );

      case WordBankExercise():
        final isSpelling = ex.isLetterSpelling;
        final displayPromptTarget =
            ex.targetText.trim().toLowerCase() == ex.correctAnswer.trim().toLowerCase()
                ? (RegExp(r'«([^»]+)»').firstMatch(ex.promptFa)?.group(1) ?? ex.promptFa)
                : ex.targetText;
        final isRtlTarget = session.courseId == 'ar';
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(child: Text(ex.promptFa, style: context.tt.titleLarge)),
                if (isSpelling)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: context.cs.surfaceContainerHighest,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: context.polandColors.border),
                    ),
                    child: Text(
                      'چیدن حروف',
                      style: context.tt.labelSmall?.copyWith(
                        color: context.cs.onSurface,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              decoration: BoxDecoration(
                color: context.cs.surfaceContainerHighest,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: context.polandColors.border, width: 1.5),
              ),
              child: Row(
                children: [
                  IconButton.filled(
                    onPressed: () => _speak(ex.correctAnswer, session.ttsLanguageTag),
                    style: IconButton.styleFrom(
                      backgroundColor: context.cs.primary,
                      foregroundColor: context.cs.onPrimary,
                    ),
                    tooltip: 'شنیدن تلفظ',
                    icon: const Icon(Icons.volume_up_rounded),
                  ),
                  if (ex.isListeningWordBank)
                    IconButton(
                      tooltip: 'پخش آهسته',
                      icon: const Icon(Icons.slow_motion_video_rounded),
                      onPressed: () => _speak(ex.correctAnswer, session.ttsLanguageTag, slow: true),
                    ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: !ex.isListeningWordBank && PersianPronunciationEngine.looksLikeForeignText(displayPromptTarget, session.courseId)
                        ? TappableGlossText(text: displayPromptTarget, courseId: session.courseId, textStyle: context.tt.titleLarge)
                        : Text(
                      ex.isListeningWordBank ? 'برای شنیدن دوباره بزن' : displayPromptTarget,
                      style: context.tt.titleLarge,
                      textAlign: TextAlign.start,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            // Answer tray
            Container(
              constraints: const BoxConstraints(minHeight: 78),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: context.cs.surface,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(
                  color: context.cs.primary,
                  width: 1.8,
                ),
              ),
              child: _chosenWordBank.isEmpty
                  ? Center(
                      child: Text(
                        isSpelling
                            ? 'حروف پایین رو به ترتیب درست بچین...'
                            : 'کلمه‌های پایین رو به ترتیب درست انتخاب کن...',
                        style: context.tt.bodySmall,
                        textAlign: TextAlign.center,
                      ),
                    )
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Directionality(
                          textDirection: isRtlTarget ? TextDirection.rtl : TextDirection.ltr,
                          child: Wrap(
                            spacing: isSpelling ? 6 : 8,
                            runSpacing: 8,
                            alignment: isSpelling ? WrapAlignment.center : WrapAlignment.start,
                            children: [
                              for (var i = 0; i < _chosenWordBank.length; i++)
                                _SpellingTileChip(
                                  label: _chosenWordBank[i],
                                  compact: isSpelling,
                                  selected: true,
                                  onTap: locked
                                      ? null
                                      : () {
                                          AudioFeedbackManager.instance.playSoftTap();
                                          setState(() {
                                            final token = _chosenWordBank.removeAt(i);
                                            _availableWordBank.add(token);
                                          });
                                        },
                                ),
                            ],
                          ),
                        ),
                        if (isSpelling) ...[
                          const SizedBox(height: 10),
                          Directionality(
                            textDirection: isRtlTarget ? TextDirection.rtl : TextDirection.ltr,
                            child: Text(
                              _chosenWordBank.join(''),
                              textAlign: TextAlign.center,
                              style: context.tt.titleMedium?.copyWith(
                                color: context.cs.onSurface,
                                letterSpacing: 1.2,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
            ),
            const SizedBox(height: 18),
            Directionality(
              textDirection: isRtlTarget ? TextDirection.rtl : TextDirection.ltr,
              child: Wrap(
                spacing: isSpelling ? 8 : 8,
                runSpacing: 10,
                alignment: WrapAlignment.center,
                children: [
                  for (var i = 0; i < _availableWordBank.length; i++)
                    _SpellingTileChip(
                      label: _availableWordBank[i],
                      compact: isSpelling,
                      selected: false,
                      onTap: locked
                          ? null
                          : () {
                              final token = _availableWordBank[i];
                              AudioFeedbackManager.instance.playSoftTap();
                              if (!isSpelling) {
                                _speak(token, session.ttsLanguageTag);
                              }
                              setState(() {
                                _availableWordBank.removeAt(i);
                                _chosenWordBank.add(token);
                              });
                            },
                    ),
                ],
              ),
            ),
          ],
        );

      case MatchingPairsExercise():
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(ex.promptFa, style: context.tt.titleLarge),
            const SizedBox(height: 14),
            if (_wrongPairHint != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Text(
                  _wrongPairHint!,
                  style: context.tt.bodySmall?.copyWith(color: context.polandColors.busyInk),
                  textAlign: TextAlign.center,
                ),
              )
            else if (_positivePairHint != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Text(
                  _positivePairHint!,
                  style: context.tt.bodySmall?.copyWith(
                    color: context.polandColors.onlineInk,
                    fontWeight: FontWeight.w700,
                  ),
                  textAlign: TextAlign.center,
                ),
              ),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    children: _leftItems.map((left) {
                      final done = _matchedLeft.contains(left);
                      final sel = _pickedLeft == left;
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: _PairCard(
                          text: left,
                          matched: done,
                          selected: sel,
                          onTap: (done || locked)
                              ? null
                              : () {
                                  _speak(left, session.ttsLanguageTag);
                                  setState(() {
                                    _pickedLeft = left;
                                    _wrongPairHint = null;
                                    _positivePairHint = null;
                                  });
                                  _tryMatchPair(ex, ctrl);
                                },
                        ),
                      );
                    }).toList(),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    children: _rightItems.map((right) {
                      final done = _matchedRight.contains(right);
                      final sel = _pickedRight == right;
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: _PairCard(
                          text: right,
                          matched: done,
                          selected: sel,
                          onTap: (done || locked)
                              ? null
                              : () {
                                  setState(() {
                                    _pickedRight = right;
                                    _wrongPairHint = null;
                                    _positivePairHint = null;
                                  });
                                  _tryMatchPair(ex, ctrl);
                                },
                        ),
                      );
                    }).toList(),
                  ),
                ),
              ],
            ),
          ],
        );

      case TypeTranslationExercise():
        final cleanHintBody = ex.hintFa
            .replaceFirst(RegExp(r'^راهنما\s*:\s*'), '')
            .trim();
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(ex.promptFa, style: context.tt.titleLarge),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: context.cs.surfaceContainerHighest,
                borderRadius: BorderRadius.circular(18),
              ),
              child: Column(
                children: [
                  Text(ex.targetText, style: context.tt.headlineSmall, textAlign: TextAlign.center),
                  if (cleanHintBody.isNotEmpty) ...[
                    const SizedBox(height: 10),
                    Wrap(
                      alignment: WrapAlignment.center,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: 6,
                      children: [
                        Text(
                          'راهنما:',
                          style: context.tt.bodySmall?.copyWith(
                            color: context.cs.onSurfaceVariant,
                          ),
                        ),
                        Directionality(
                          textDirection:
                              session.courseId == 'ar' ? TextDirection.rtl : TextDirection.ltr,
                          child: Text(
                            cleanHintBody,
                            style: context.tt.bodyMedium?.copyWith(
                              color: context.cs.onSurface,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 1.0,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ] else if (session.roundNumber >= 4) ...[
                    const SizedBox(height: 8),
                    Text(
                      'دور طلایی · بدون راهنمای املا',
                      style: context.tt.labelSmall?.copyWith(
                        color: context.polandColors.idleInk,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 18),
            TextField(
              controller: _typeCtrl,
              enabled: !locked,
              textInputAction: TextInputAction.done,
              textDirection: session.courseId == 'ar' ? TextDirection.rtl : TextDirection.ltr,
              onChanged: (_) => setState(() {}),
              onSubmitted: (val) {
                if (!locked && val.trim().isNotEmpty) {
                  ctrl.submitAnswer(val.trim());
                }
              },
              decoration: InputDecoration(
                hintText: 'پاسخ رو اینجا بنویس...',
                filled: true,
                fillColor: context.cs.surface,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(18),
                  borderSide: BorderSide(color: context.polandColors.border, width: 2),
                ),
              ),
            ),
          ],
        );

      case SpeakingExercise():
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(ex.promptFa, style: context.tt.titleLarge, textAlign: TextAlign.center),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(22),
              decoration: BoxDecoration(
                color: context.cs.surfaceContainerHighest,
                borderRadius: BorderRadius.circular(22),
                border: Border.all(color: context.polandColors.border, width: 1.5),
              ),
              child: Column(
                children: [
                  AnimatedPolandPanda(
                    mood: _sttListening ? PandaMood.listening : PandaMood.eatingBamboo,
                    size: 74,
                  ),
                  const SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      IconButton.filled(
                        onPressed: () => _speak(ex.targetText, session.ttsLanguageTag),
                        style: IconButton.styleFrom(
                          backgroundColor: context.cs.primary,
                          foregroundColor: context.cs.onPrimary,
                        ),
                        icon: const Icon(Icons.volume_up_rounded),
                      ),
                      const SizedBox(width: 12),
                      IconButton.outlined(
                        onPressed: () =>
                            _speak(ex.targetText, session.ttsLanguageTag, slow: true),
                        icon: const Icon(Icons.slow_motion_video_rounded),
                        tooltip: 'تلفظ آهسته',
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  PronunciationText(
                    showHints: true,
                    text: ex.targetText,
                    courseId: session.courseId,
                    textStyle: context.tt.headlineMedium,
                    transcript: _sttHeard,
                  ),
                  const SizedBox(height: 10),
                  Text(ex.meaningFa, style: context.tt.bodyMedium),
                ],
              ),
            ),
            const SizedBox(height: 22),
            if (_typingInstead)
              TextField(
                controller: _typeCtrl,
                enabled: !locked,
                autofocus: true,
                onChanged: (_) => setState(() {}),
                textDirection: session.courseId == 'ar' ? TextDirection.rtl : TextDirection.ltr,
                decoration: const InputDecoration(hintText: 'عبارت بالا را بنویس'),
              )
            else ...[
            Center(
              child: GestureDetector(
                onTap: locked || _startingMic ? null : () => _toggleMic(session.ttsLanguageTag),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 220),
                  width: 92,
                  height: 92,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: _sttListening ? PolandColors.heartRuby : context.cs.primary,
                    boxShadow: [
                      BoxShadow(
                        color: _sttListening
                            ? PolandColors.heartRubyShadow
                            : (context.isDark
                                ? const Color(0xFFD4D4D8)
                                : const Color(0xFF09090B)),
                        offset: const Offset(0, 5),
                      ),
                    ],
                  ),
                  child: Icon(
                    _sttListening ? Icons.stop_rounded : Icons.mic_rounded,
                    semanticLabel: _sttListening ? 'پایان ضبط' : 'شروع ضبط تلفظ',
                    color: _sttListening ? Colors.white : context.cs.onPrimary,
                    size: 42,
                  ),
                ),
              ),
            ),
            if (_hasLocalEngine)
              SwitchListTile.adaptive(
                key: const Key('speech_engine'),
                title: Text(_useDevice ? 'تشخیص گفتار گوشی' : 'تشخیص آفلاین TinyASR'),
                subtitle: Text(_useDevice
                    ? 'بسته به تنظیمات گوشی ممکن است صدا برای پردازش آنلاین ارسال شود.'
                    : 'صدا روی دستگاه پردازش می‌شود. برای امتحان موتور گوشی، این گزینه را خاموش کن.'),
                value: !_useDevice,
                onChanged: locked || _startingMic || _sttListening || _finalizing ? null : (offline) {
                  _speechRequest++;
                  _cancelReader();
                  setState(() {
                    _useDevice = !offline;
                    _sttHeard = '';
                    _micError = null;
                  });
                },
              ),
            const SizedBox(height: 12),
            Text(
              _startingMic ? 'آماده‌سازی میکروفون…' :
              _finalizing ? 'بررسی صدای ضبط‌شده…' :
              _sttListening
                  ? (_sttHeard.isEmpty ? (_local ? 'آفلاین · برای پایان دوباره بزن' : 'دارم گوش می‌دم…') : _sttHeard)
                  : _micError ?? (_sttHeard.isNotEmpty ? 'شنیده شد: $_sttHeard' : 'روی میکروفون بزن و تکرار کن'),
              textAlign: TextAlign.center,
              style: context.tt.bodyMedium,
            ),
            ],
            const SizedBox(height: 10),
            Center(
              child: TextButton(
                onPressed: locked || _startingMic ? null : () {
                  _speechRequest++;
                  _cancelReader();
                  setState(() {
                    _typingInstead = !_typingInstead;
                    _sttListening = false;
                    _sttHeard = '';
                    _micError = null;
                    _typeCtrl.clear();
                  });
                },
                child: Text(_typingInstead ? 'با میکروفون تمرین کن' : 'الان نمی‌تونم صحبت کنم، می‌نویسم'),
              ),
            ),
          ],
        );
    }
  }

  _OptionRevealState _optionRevealState(
    ActiveLessonSession session,
    Exercise ex,
    String option,
  ) {
    final fb = session.feedback;
    if (fb == null) return _OptionRevealState.none;
    if (AnswerGrader.isOptionValidForExercise(ex, option, session.courseId)) {
      return _OptionRevealState.correct;
    }
    if (_selectedOption == option && !fb.isCorrect) {
      return _OptionRevealState.wrong;
    }
    return _OptionRevealState.none;
  }

  void _tryMatchPair(MatchingPairsExercise ex, PolandController ctrl) {
    if (_pickedLeft == null || _pickedRight == null) return;
    final left = _pickedLeft!;
    final right = _pickedRight!;
    final outcome = AnswerGrader.canMatchPair(
      pairs: ex.pairs,
      matchedLeft: _matchedLeft,
      matchedRight: _matchedRight,
      pickedLeft: left,
      pickedRight: right,
    );
    if (outcome.isMatch) {
      AudioFeedbackManager.instance.playPairMatch();
      setState(() {
        _matchedLeft.add(left);
        _matchedRight.add(right);
        _pickedLeft = null;
        _pickedRight = null;
        _wrongPairHint = null;
        _positivePairHint = outcome.noteFa;
      });
      if (_matchedLeft.length == ex.pairs.length) {
        ctrl.submitAnswer(ex.correctAnswer, forceCorrect: true);
      }
    } else {
      AudioFeedbackManager.instance.playWrong();
      setState(() {
        _pickedLeft = null;
        _pickedRight = null;
        _positivePairHint = null;
        _wrongPairHint = 'این دو تا به هم نمی‌خورن — یه بار دیگه امتحان کن!';
      });
    }
  }

  Widget _buildPrimaryActionButton(
    BuildContext context,
    ActiveLessonSession session,
    Exercise ex,
    PolandController ctrl,
  ) {
    switch (ex) {
      case VocabIntroExercise():
        return TactileButton(
          text: 'یاد گرفتم! ادامه بده ✨',
          onPressed: () => ctrl.submitAnswer(ex.meaningFa, forceCorrect: true),
        );
      case MatchingPairsExercise():
        return TactileButton(
          text: '${_matchedLeft.length} از ${ex.pairs.length} جفت پیدا شد',
          onPressed: null,
        );
      case WordBankExercise():
        return TactileButton(
          text: ex.isLetterSpelling ? 'بررسی املا' : 'بررسی پاسخ',
          onPressed: _chosenWordBank.isEmpty
              ? null
              : () => ctrl.submitAnswer(_chosenWordBank.join(ex.isLetterSpelling ? '' : ' ')),
        );
      case TypeTranslationExercise():
        return TactileButton(
          text: 'بررسی املا',
          onPressed: _typeCtrl.text.trim().isEmpty
              ? null
              : () => ctrl.submitAnswer(_typeCtrl.text.trim()),
        );
      case SpeakingExercise():
        final answer = (_typingInstead ? _typeCtrl.text : _sttHeard).trim();
        return TactileButton(
          text: _typingInstead ? 'بررسی نوشته' : 'بررسی گفتار',
          onPressed: _startingMic || _sttListening || _finalizing || (!_typingInstead && _micError != null) || answer.isEmpty
              ? null
              : () {
                  _speechRequest++;
                  if (!_typingInstead) {
                    final retry = ctrl.speechRetryHint(answer);
                    if (retry != null) {
                      setState(() => _micError = 'شنیده شد: $answer\n$retry\nجانی کم نشد. برای تکرار روی میکروفون بزن.');
                      return;
                    }
                  }
                  ctrl.submitAnswer(answer);
                },
        );
      case ImageSelectExercise():
      case ChatCompleteExercise():
      case MultipleChoiceExercise():
      case ListeningExercise():
      case FillBlankExercise():
        return TactileButton(
          text: 'بررسی پاسخ',
          onPressed: _selectedOption == null ? null : () => ctrl.submitAnswer(_selectedOption!),
        );
    }
  }

  void _showQuitConfirmSheet(BuildContext context, PolandController ctrl) {
    showModalBottomSheet(
      context: context,
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const AnimatedPolandPanda(
                mood: PandaMood.noHappy,
                size: 112,
              ),
              const SizedBox(height: 12),
              Text('مطمئنی می‌خوای وسط درس بری؟ 😢', style: context.tt.titleLarge),
              const SizedBox(height: 6),
              Text(
                'اگر الان خارج بشی، پیشرفت این مرحله ذخیره نمی‌شه!',
                style: context.tt.bodyMedium?.copyWith(color: context.polandColors.onMuted),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 20),
              TactileButton(
                text: 'ادامه می‌دم! 💪',
                onPressed: () => Navigator.of(ctx).pop(),
              ),
              const SizedBox(height: 10),
              TextButton(
                onPressed: () {
                  Navigator.of(ctx).pop();
                  ctrl.exitSession();
                },
                child: const Text(
                  'خروج از درس',
                  style: TextStyle(color: PolandColors.heartRuby, fontWeight: FontWeight.w800),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

enum _OptionRevealState { none, correct, wrong }

class _OptionTile extends StatelessWidget {
  final String text;
  final String courseId;
  final bool showForeignPron;
  final bool selected;
  final _OptionRevealState revealState;
  final VoidCallback? onTap;

  const _OptionTile({
    required this.text,
    required this.courseId,
    required this.showForeignPron,
    required this.selected,
    this.revealState = _OptionRevealState.none,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final Color bg;
    final Color border;
    final Color shadow;
    switch (revealState) {
      case _OptionRevealState.correct:
        bg = context.polandColors.successContainer;
        border = PolandColors.duoGreen;
        shadow = PolandColors.duoGreenShadow;
      case _OptionRevealState.wrong:
        bg = context.polandColors.errorContainer;
        border = PolandColors.heartRuby;
        shadow = PolandColors.heartRubyShadow;
      case _OptionRevealState.none:
        bg = selected ? context.cs.surfaceContainerHighest : context.cs.surface;
        border = selected ? context.cs.primary : context.polandColors.border;
        shadow = selected
            ? (context.isDark ? const Color(0xFFD4D4D8) : const Color(0xFF09090B))
            : context.polandColors.borderShadow;
    }

    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: MediaQuery.disableAnimationsOf(context)
            ? Duration.zero
            : const Duration(milliseconds: 160),
        curve: Curves.easeOutCubic,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: border,
            width: (selected || revealState != _OptionRevealState.none) ? 2.4 : 1.8,
          ),
          boxShadow: [
            BoxShadow(
              color: shadow,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Row(
          children: [
            Expanded(
              child: showForeignPron
                  ? PronunciationText(
                      text: text,
                      courseId: courseId,
                      textStyle: context.tt.titleMedium,
                      textAlign: TextAlign.start,
                    )
                  : Text(text, style: context.tt.titleMedium),
            ),
            if (revealState == _OptionRevealState.correct)
              const Padding(
                padding: EdgeInsetsDirectional.only(start: 8),
                child: Icon(Icons.check_circle_rounded, color: PolandColors.duoGreen, size: 22),
              )
            else if (revealState == _OptionRevealState.wrong)
              const Padding(
                padding: EdgeInsetsDirectional.only(start: 8),
                child: Icon(Icons.cancel_rounded, color: PolandColors.heartRuby, size: 22),
              ),
          ],
        ),
      ),
    );
  }
}

class _PairCard extends StatelessWidget {
  final String text;
  final bool matched;
  final bool selected;
  final VoidCallback? onTap;

  const _PairCard({
    required this.text,
    required this.matched,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedOpacity(
        duration: const Duration(milliseconds: 220),
        opacity: matched ? 0.35 : 1.0,
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
          decoration: BoxDecoration(
            color: matched
                ? context.polandColors.successContainer
                : (selected ? context.cs.surfaceContainerHighest : context.cs.surface),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: matched
                  ? PolandColors.duoGreen
                  : (selected ? context.cs.primary : context.polandColors.border),
              width: 2,
            ),
          ),
          child: Text(
            text,
            textAlign: TextAlign.center,
            style: context.tt.titleSmall,
          ),
        ),
      ),
    );
  }
}

class _FeedbackBanner extends StatelessWidget {
  final AnswerFeedback feedback;
  final bool showUserComparison;
  final bool canSpeakCorrect;
  final VoidCallback? onSpeakCorrect;
  final VoidCallback onAskPanda;
  final VoidCallback onContinue;

  const _FeedbackBanner({
    super.key,
    required this.feedback,
    this.showUserComparison = false,
    this.canSpeakCorrect = false,
    this.onSpeakCorrect,
    required this.onAskPanda,
    required this.onContinue,
  });

  @override
  Widget build(BuildContext context) {
    final bg = feedback.isCorrect
        ? context.polandColors.successContainer
        : context.polandColors.errorContainer;
    final accent =
        feedback.isCorrect ? context.polandColors.onlineInk : context.polandColors.busyInk;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              AnimatedPolandPanda(
                mood: feedback.isCorrect
                    ? PandaMood.approvingNod
                    : PandaMood.disapprovingShake,
                size: 46,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  feedback.isCorrect
                      ? _naturalCorrectHeadline(feedback.correctAnswer)
                      : 'اشکالی نداره، پاسخ درست اینه:',
                  style: context.tt.titleLarge?.copyWith(color: accent),
                ),
              ),
            ],
          ),
          if (feedback.isCorrect &&
              feedback.positiveNoteFa != null &&
              feedback.positiveNoteFa!.trim().isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              '✨ ${feedback.positiveNoteFa!}',
              style: context.tt.bodyMedium?.copyWith(
                color: context.polandColors.onlineInk,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
          if (!feedback.isCorrect) ...[
            const SizedBox(height: 6),
            Row(
              children: [
                Expanded(
                  child: Text(
                    feedback.correctAnswer,
                    style: context.tt.titleMedium?.copyWith(fontWeight: FontWeight.w800),
                  ),
                ),
                if (canSpeakCorrect && onSpeakCorrect != null)
                  IconButton.filledTonal(
                    onPressed: onSpeakCorrect,
                    tooltip: 'شنیدن تلفظ پاسخ درست',
                    icon: const Icon(Icons.volume_up_rounded, size: 20),
                  ),
              ],
            ),
            if (showUserComparison && feedback.userAnswer.trim().isNotEmpty) ...[
              const SizedBox(height: 4),
              Text(
                'پاسخ شما: ${feedback.userAnswer}',
                style: context.tt.bodySmall?.copyWith(
                  color: context.polandColors.busyInk,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ],
          if (feedback.grammarTipFa.isNotEmpty && feedback.aiExplanation == null) ...[
            const SizedBox(height: 6),
            Text('💡 ${feedback.grammarTipFa}', style: context.tt.bodySmall),
          ],
          if (feedback.aiExplanation != null) ...[
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: context.cs.surface,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Text(feedback.aiExplanation!, style: context.tt.bodySmall),
            ),
          ] else if (!feedback.isCorrect) ...[
            const SizedBox(height: 8),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: TextButton.icon(
                onPressed: feedback.isLoadingAi ? null : onAskPanda,
                icon: feedback.isLoadingAi
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.auto_awesome_rounded, size: 18),
                label: const Text('از مربی اُرا بپرس چرا؟ ✨'),
              ),
            ),
          ],
          const SizedBox(height: 12),
          TactileButton(
            text: 'ادامه',
            backgroundColor: feedback.isCorrect ? PolandColors.duoGreen : PolandColors.heartRuby,
            shadowColor: feedback.isCorrect
                ? PolandColors.duoGreenShadow
                : PolandColors.heartRubyShadow,
            onPressed: onContinue,
          ),
        ],
      ),
    );
  }
}

class _VictoryView extends StatefulWidget {
  final ActiveLessonSession session;
  final VoidCallback onDone;
  final bool Function() takeMyketReviewTrigger;

  const _VictoryView({
    required this.session,
    required this.onDone,
    required this.takeMyketReviewTrigger,
  });

  @override
  State<_VictoryView> createState() => _VictoryViewState();
}

class _VictoryViewState extends State<_VictoryView>
    with TickerProviderStateMixin {
  static const List<String> _regularHeadlines = [
    'دمت گرم! این درس تموم شد',
    'عالی بود! یه قدم دیگه رفتی جلو',
    'آفرین! این بخش هم حل شد',
    'خسته نباشی! کارت درست بود',
  ];

  static const List<String> _goldenSubtitles = [
    'هر ۴ دورش رو عالی رد کردی؛ دیگه این درس کامل تو ذهنت مونده.',
    'تمام مراحلش رو با دقت تموم کردی و حالا این درس طلایی شده.',
    'عالی جمعش کردی؛ این بخش دیگه کاملاً مال خودته.',
  ];

  late final AnimationController _enterCtrl;
  late final AnimationController _ambientCtrl;
  final List<bool> _cardPopFired = [false, false, false];
  Timer? _myketPromptTimer;

  @override
  void initState() {
    super.initState();
    _enterCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1120),
    )..addListener(_onEntranceTick);

    _ambientCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2600),
    )..repeat();

    _enterCtrl.forward();
    _scheduleMyketIfNeeded();
  }

  @override
  void didUpdateWidget(covariant _VictoryView oldWidget) {
    super.didUpdateWidget(oldWidget);
    final oldOutcome = oldWidget.session.finishOutcome;
    final newOutcome = widget.session.finishOutcome;
    if (oldWidget.session.lessonId != widget.session.lessonId ||
        oldWidget.session.victoryPoseSeed != widget.session.victoryPoseSeed ||
        oldOutcome?.justBecameGolden != newOutcome?.justBecameGolden ||
        oldOutcome?.xpEarned != newOutcome?.xpEarned) {
      _cardPopFired.fillRange(0, _cardPopFired.length, false);
      _enterCtrl.forward(from: 0.0);
    }
  }

  void _scheduleMyketIfNeeded() {
    if (widget.takeMyketReviewTrigger()) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        _myketPromptTimer = Timer(const Duration(milliseconds: 1150), () {
          if (!mounted) return;
          showMyketReviewDialog(context);
        });
      });
    }
  }

  void _onEntranceTick() {
    final v = _enterCtrl.value;
    const triggers = [0.27, 0.43, 0.59];
    for (var i = 0; i < triggers.length; i++) {
      if (!_cardPopFired[i] && v >= triggers[i]) {
        _cardPopFired[i] = true;
        HapticFeedback.selectionClick();
        AudioFeedbackManager.instance.playStatCardPop(i);
      }
    }
  }

  double _interval(double value, double begin, double end) {
    if (value <= begin) return 0.0;
    if (value >= end) return 1.0;
    return ((value - begin) / (end - begin)).clamp(0.0, 1.0);
  }

  @override
  void dispose() {
    _myketPromptTimer?.cancel();
    _enterCtrl.removeListener(_onEntranceTick);
    _enterCtrl.dispose();
    _ambientCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final session = widget.session;
    final onDone = widget.onDone;
    final outcome = session.finishOutcome!;
    final isGolden = outcome.justBecameGolden;
    final isDark = context.isDark;
    final seed = session.victoryPoseSeed.abs();

    final headline = isGolden
        ? 'این درس طلایی شد!'
        : _regularHeadlines[seed % _regularHeadlines.length];
    final subtitle = isGolden
        ? '${session.titleFa} — ${_goldenSubtitles[seed % _goldenSubtitles.length]}'
        : session.titleFa;

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        body: SafeArea(
          child: LayoutBuilder(
            builder: (context, constraints) {
              final isLandscapeCompact = constraints.maxHeight < 460;
              final isCompactHeight = constraints.maxHeight < 600;
              final isNarrowWidth = constraints.maxWidth < 370;
              final orbSize = isLandscapeCompact
                  ? (constraints.maxHeight * 0.22).clamp(72.0, 96.0)
                  : (constraints.maxHeight * 0.26).clamp(116.0, 184.0);
              final horizontalPad = isNarrowWidth ? 16.0 : 24.0;
              final verticalPad =
                  isLandscapeCompact ? 10.0 : (isCompactHeight ? 14.0 : 24.0);

              return HalftoneDotRippleOverlay(
                playOnMount: true,
                origin: Alignment.bottomCenter,
                borderRadius: BorderRadius.zero,
                duration: const Duration(milliseconds: 980),
                dotSpacing: 11.0,
                palette: isGolden
                    ? HalftoneWavePalette.amberVictory
                    : HalftoneWavePalette.emeraldConfirm,
                child: AnimatedBuilder(
                  animation: Listenable.merge([_enterCtrl, _ambientCtrl]),
                  builder: (context, _) {
                    final v = _enterCtrl.value;
                    final ambient = _ambientCtrl.value;

                    // Beat 1 (0.00..0.30): Badge + Ora spring + Confetti burst
                    final badgeT = Curves.easeOutBack.transform(
                      _interval(v, 0.00, 0.24),
                    );
                    final oraT = Curves.easeOutBack.transform(
                      _interval(v, 0.00, 0.28),
                    );
                    final burstT = Curves.easeOutCubic.transform(
                      _interval(v, 0.04, 0.88),
                    );
                    final ambientPulse = sin(ambient * 2 * pi);

                    // Beat 2 (0.10..0.30): Headline & subtitle settled cleanly by <= 340ms
                    final headlineT = Curves.easeOutCubic.transform(
                      _interval(v, 0.10, 0.30),
                    );
                    final subtitleT = Curves.easeOutCubic.transform(
                      _interval(v, 0.15, 0.34),
                    );

                    // Beat 3 (0.26..0.86): Staggered stat cards + rolling integers
                    final card1Spring = Curves.easeOutBack.transform(
                      _interval(v, 0.26, 0.48),
                    );
                    final card1CountT = Curves.easeOutCubic.transform(
                      _interval(v, 0.28, 0.56),
                    );

                    final card2Spring = Curves.easeOutBack.transform(
                      _interval(v, 0.42, 0.64),
                    );
                    final card2CountT = Curves.easeOutCubic.transform(
                      _interval(v, 0.44, 0.72),
                    );

                    final card3Spring = Curves.easeOutBack.transform(
                      _interval(v, 0.58, 0.80),
                    );
                    final card3CountT = Curves.easeOutCubic.transform(
                      _interval(v, 0.60, 0.88),
                    );

                    // Beat 4 (0.18..0.38): CTA button settles cleanly into crisp full opacity
                    final ctaT = Curves.easeOutCubic.transform(
                      _interval(v, 0.18, 0.38),
                    );

                    final displayXp = (outcome.xpEarned * card1CountT).round();
                    final displayAcc =
                        (outcome.accuracyPercent * card2CountT).round();
                    final displaySec =
                        (outcome.elapsedSeconds * card3CountT).round();

                    return Stack(
                      children: [
                        if (isGolden)
                          Positioned.fill(
                            child: IgnorePointer(
                              child: DecoratedBox(
                                decoration: BoxDecoration(
                                  gradient: RadialGradient(
                                    center: const Alignment(0, -0.35),
                                    radius: 0.95 + 0.04 * ambientPulse,
                                    colors: [
                                      PolandColors.duoGoldHighlight.withValues(
                                        alpha: isDark ? 0.15 : 0.25,
                                      ),
                                      PolandColors.duoGold.withValues(
                                        alpha: isDark ? 0.05 : 0.06,
                                      ),
                                      Colors.transparent,
                                    ],
                                    stops: const [0.0, 0.45, 1.0],
                                  ),
                                ),
                              ),
                            ),
                          ),
                        SingleChildScrollView(
                          physics: const BouncingScrollPhysics(),
                          padding: EdgeInsets.symmetric(
                            horizontal: horizontalPad,
                            vertical: verticalPad,
                          ),
                          child: ConstrainedBox(
                            constraints: BoxConstraints(
                              minHeight: max(
                                0.0,
                                constraints.maxHeight - verticalPad * 2,
                              ),
                            ),
                            child: Center(
                              child: ConstrainedBox(
                                constraints: const BoxConstraints(maxWidth: 460),
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    if (isGolden) ...[
                                      Opacity(
                                        opacity: badgeT.clamp(0.0, 1.0),
                                        child: Transform.scale(
                                          scale: (0.72 + 0.28 * badgeT).clamp(0.5, 1.12),
                                          child: Container(
                                            padding: EdgeInsets.symmetric(
                                              horizontal: 14,
                                              vertical: isLandscapeCompact ? 4 : 6,
                                            ),
                                            decoration: BoxDecoration(
                                              color: context.polandColors.goldGlow,
                                              borderRadius: BorderRadius.circular(12),
                                              border: Border.all(
                                                color: PolandColors.duoGold.withValues(
                                                  alpha: 0.55,
                                                ),
                                                width: 1.4,
                                              ),
                                            ),
                                            child: Text(
                                              'تسلط کامل (۴ از ۴)',
                                              style: context.tt.labelMedium?.copyWith(
                                                color: context.polandColors.idleInk,
                                                fontWeight: FontWeight.w800,
                                              ),
                                            ),
                                          ),
                                        ),
                                      ),
                                      SizedBox(
                                        height: isLandscapeCompact
                                            ? 6
                                            : (isCompactHeight ? 10 : 14),
                                      ),
                                    ],

                                    // Ora celebration stage with bursting confetti ribbons & sparkles
                                    SizedBox(
                                      width: (orbSize * 1.95).clamp(160.0, 320.0),
                                      height: orbSize * 1.18,
                                      child: Stack(
                                        alignment: Alignment.center,
                                        clipBehavior: Clip.none,
                                        children: [
                                          Positioned.fill(
                                            child: IgnorePointer(
                                              child: CustomPaint(
                                                key: const Key('victory_confetti_canvas'),
                                                painter: _VictoryConfettiPainter(
                                                  burstProgress: burstT,
                                                  ambientPhase: ambient,
                                                  isGolden: isGolden,
                                                  isDark: isDark,
                                                  seed: seed,
                                                ),
                                              ),
                                            ),
                                          ),
                                          Transform.translate(
                                            offset: Offset(
                                              0,
                                              (1 - oraT.clamp(0.0, 1.2)) * 18 -
                                                  ambientPulse * 2.5,
                                            ),
                                            child: Transform.scale(
                                              scale: (0.62 +
                                                      0.38 * oraT +
                                                      0.018 * ambientPulse)
                                                  .clamp(0.5, 1.14),
                                              child: AnimatedPolandPanda(
                                                mood: PandaMood.pickCelebrationMood(
                                                  seed,
                                                ),
                                                size: orbSize,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),

                                    SizedBox(
                                      height: isLandscapeCompact
                                          ? 6
                                          : (isCompactHeight ? 8 : 12),
                                    ),
                                    Opacity(
                                      opacity: headlineT.clamp(0.0, 1.0),
                                      child: Transform.translate(
                                        offset: Offset(0, 14 * (1 - headlineT)),
                                        child: Text(
                                          headline,
                                          style: ((isNarrowWidth ||
                                                      isLandscapeCompact)
                                                  ? context.tt.headlineSmall
                                                  : context.tt.displaySmall)
                                              ?.copyWith(
                                            color: isGolden
                                                ? context.polandColors.idleInk
                                                : context.cs.onSurface,
                                            fontWeight: FontWeight.w800,
                                          ),
                                          textAlign: TextAlign.center,
                                        ),
                                      ),
                                    ),
                                    SizedBox(height: isLandscapeCompact ? 4 : 8),
                                    Opacity(
                                      opacity: subtitleT.clamp(0.0, 1.0),
                                      child: Transform.translate(
                                        offset: Offset(0, 10 * (1 - subtitleT)),
                                        child: Text(
                                          subtitle,
                                          style: context.tt.bodyMedium?.copyWith(
                                            color: context.cs.onSurfaceVariant,
                                            height: 1.45,
                                          ),
                                          textAlign: TextAlign.center,
                                        ),
                                      ),
                                    ),
                                    SizedBox(
                                      height: isLandscapeCompact
                                          ? 10
                                          : (isCompactHeight ? 18 : 26),
                                    ),

                                    // Staggered trio of stat cards with spring pop + live counter roll-up
                                    Row(
                                      children: [
                                        Expanded(
                                          child: _AnimatedStatReveal(
                                            springT: card1Spring,
                                            child: _LessonStatCard(
                                              headerLabel: 'امتیاز کل',
                                              icon: Icons.bolt_rounded,
                                              value: '\u200E+$displayXp',
                                              accentColor: const Color(0xFFA855F7),
                                              compact: isNarrowWidth ||
                                                  isLandscapeCompact,
                                            ),
                                          ),
                                        ),
                                        SizedBox(width: isNarrowWidth ? 7 : 10),
                                        Expanded(
                                          child: _AnimatedStatReveal(
                                            springT: card2Spring,
                                            child: _LessonStatCard(
                                              headerLabel: LessonPerformanceFormatter
                                                  .accuracyLabelFa(
                                                outcome.accuracyPercent,
                                              ),
                                              icon: Icons.track_changes_rounded,
                                              value: '$displayAcc٪',
                                              accentColor: PolandColors.duoGreen,
                                              compact: isNarrowWidth ||
                                                  isLandscapeCompact,
                                            ),
                                          ),
                                        ),
                                        SizedBox(width: isNarrowWidth ? 7 : 10),
                                        Expanded(
                                          child: _AnimatedStatReveal(
                                            springT: card3Spring,
                                            child: _LessonStatCard(
                                              headerLabel: LessonPerformanceFormatter
                                                  .speedLabelFa(
                                                outcome.elapsedSeconds,
                                              ),
                                              icon: Icons.timer_rounded,
                                              value: LessonPerformanceFormatter
                                                  .formatDurationMmSs(
                                                displaySec,
                                              ),
                                              accentColor: const Color(0xFF0EA5E9),
                                              compact: isNarrowWidth ||
                                                  isLandscapeCompact,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                    SizedBox(
                                      height: isLandscapeCompact
                                          ? 12
                                          : (isCompactHeight ? 20 : 28),
                                    ),
                                    Opacity(
                                      opacity: ctaT.clamp(0.0, 1.0),
                                      child: Transform.translate(
                                        offset: Offset(0, 14 * (1 - ctaT)),
                                        child: SizedBox(
                                          width: double.infinity,
                                          child: TactileButton(
                                            text: 'برگشت به مسیر',
                                            backgroundColor: isGolden
                                                ? PolandColors.duoGold
                                                : null,
                                            shadowColor: isGolden
                                                ? PolandColors.duoGoldShadow
                                                : null,
                                            textColor: isGolden
                                                ? const Color(0xFF2B1D00)
                                                : null,
                                            onPressed: onDone,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    );
                  },
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

class _AnimatedStatReveal extends StatelessWidget {
  final double springT;
  final Widget child;

  const _AnimatedStatReveal({
    required this.springT,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    final opacity = (springT / 0.65).clamp(0.0, 1.0);
    final scale = (0.76 + 0.24 * springT).clamp(0.65, 1.12);
    final dy = 14.0 * (1.0 - springT.clamp(0.0, 1.0));
    return Opacity(
      opacity: opacity,
      child: Transform.translate(
        offset: Offset(0, dy),
        child: Transform.scale(
          scale: scale,
          child: child,
        ),
      ),
    );
  }
}

class _VictoryConfettiPainter extends CustomPainter {
  final double burstProgress;
  final double ambientPhase;
  final bool isGolden;
  final bool isDark;
  final int seed;

  const _VictoryConfettiPainter({
    required this.burstProgress,
    required this.ambientPhase,
    required this.isGolden,
    required this.isDark,
    required this.seed,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width * 0.5, size.height * 0.52);
    final maxR = min(size.width * 0.49, size.height * 0.56);

    // 1. Soft breathing radial celebration halo behind Ora
    final haloAlpha = (isGolden ? 0.28 : 0.20) * (0.45 + 0.55 * burstProgress.clamp(0.0, 1.0));
    final haloColor = isGolden ? PolandColors.duoGoldHighlight : PolandColors.duoGreen;
    canvas.drawCircle(
      center,
      maxR * 0.88,
      Paint()
        ..shader = RadialGradient(
          colors: [
            haloColor.withValues(alpha: isDark ? haloAlpha * 0.85 : haloAlpha),
            Colors.transparent,
          ],
        ).createShader(Rect.fromCircle(center: center, radius: maxR * 0.88)),
    );

    // 2. Expanding celebration shockwave ring in early burst
    if (burstProgress > 0.02 && burstProgress < 0.72) {
      final ringT = (burstProgress / 0.72).clamp(0.0, 1.0);
      final ringR = maxR * (0.28 + 0.78 * ringT);
      canvas.drawCircle(
        center,
        ringR,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = (1.0 - ringT) * 3.5 + 0.6
          ..color = (isGolden ? PolandColors.duoGold : PolandColors.duoGreen)
              .withValues(alpha: (1.0 - ringT) * 0.42),
      );
    }

    // 3. Radial confetti ribbons + 4-point sparkles + festive dots
    final palette = isGolden
        ? const [
            Color(0xFFFFD43B),
            Color(0xFFFFA94D),
            Color(0xFF58CC02),
            Color(0xFFA855F7),
            Color(0xFF38BDF8),
          ]
        : const [
            Color(0xFF58CC02),
            Color(0xFF22C55E),
            Color(0xFFA855F7),
            Color(0xFF0EA5E9),
            Color(0xFFFFC800),
          ];

    const count = 16;
    for (var i = 0; i < count; i++) {
      final rngAngle = (i / count) * 2 * pi + ((seed % 7) * 0.19) + (i.isEven ? 0.08 : -0.06);
      final speedScale = 0.72 + ((i * 37) % 10) * 0.038;
      final dist = maxR * (0.34 + 0.74 * burstProgress) * speedScale;
      final gravityY = 14.0 * burstProgress * burstProgress;
      final drift = sin(ambientPhase * 2 * pi + i) * 3.5;

      final pos = Offset(
        center.dx + cos(rngAngle) * dist + drift * 0.5,
        center.dy + sin(rngAngle) * dist * 0.82 + gravityY + drift * 0.35,
      );

      final fadeOut = burstProgress < 0.78
          ? (burstProgress / 0.18).clamp(0.0, 1.0)
          : (1.0 - ((burstProgress - 0.78) / 0.22)).clamp(
              i % 3 == 0 ? 0.62 : 0.38,
              1.0,
            );
      final twinkle = 0.72 + 0.28 * sin(ambientPhase * 2 * pi + i * 1.1);
      final color = palette[i % palette.length].withValues(
        alpha: (fadeOut * twinkle * (isDark ? 0.92 : 0.88)).clamp(0.0, 1.0),
      );

      if (i % 3 == 0) {
        // 4-point diamond sparkle
        _drawSparkle(canvas, pos, 5.2 + (i % 2) * 2.2, color);
      } else if (i % 3 == 1) {
        // Spinning crisp confetti pill/ribbon
        canvas.save();
        canvas.translate(pos.dx, pos.dy);
        canvas.rotate(rngAngle + burstProgress * 2.4 + ambientPhase * 0.9);
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            const Rect.fromLTWH(-5.0, -2.1, 10.0, 4.2),
            const Radius.circular(2.1),
          ),
          Paint()..color = color,
        );
        canvas.restore();
      } else {
        // Festive glowing dot
        canvas.drawCircle(pos, 3.0 + (i % 2) * 1.2, Paint()..color = color);
      }
    }
  }

  void _drawSparkle(Canvas canvas, Offset c, double r, Color color) {
    final p = Path()
      ..moveTo(c.dx, c.dy - r)
      ..quadraticBezierTo(c.dx, c.dy, c.dx + r, c.dy)
      ..quadraticBezierTo(c.dx, c.dy, c.dx, c.dy + r)
      ..quadraticBezierTo(c.dx, c.dy, c.dx - r, c.dy)
      ..quadraticBezierTo(c.dx, c.dy, c.dx, c.dy - r)
      ..close();
    canvas.drawPath(p, Paint()..color = color);
  }

  @override
  bool shouldRepaint(covariant _VictoryConfettiPainter oldDelegate) =>
      oldDelegate.burstProgress != burstProgress ||
      oldDelegate.ambientPhase != ambientPhase ||
      oldDelegate.isGolden != isGolden ||
      oldDelegate.isDark != isDark ||
      oldDelegate.seed != seed;
}

String _naturalCorrectHeadline(String key) {
  const phrases = [
    'درست گفتی!',
    'عالیه!',
    'دقیقاً!',
    'آفرین، درسته!',
  ];
  return phrases[key.hashCode.abs() % phrases.length];
}

class _LessonStatCard extends StatelessWidget {
  final String headerLabel;
  final IconData icon;
  final String value;
  final Color accentColor;
  final bool compact;

  const _LessonStatCard({
    required this.headerLabel,
    required this.icon,
    required this.value,
    required this.accentColor,
    this.compact = false,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDark;
    final innerSurface = isDark ? PolandColors.surfaceDark : PolandColors.surfaceLight;

    return Container(
      decoration: BoxDecoration(
        color: accentColor,
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: accentColor.withValues(alpha: isDark ? 0.25 : 0.20),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      padding: const EdgeInsets.all(2.2),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Padding(
            padding: EdgeInsets.symmetric(
              vertical: compact ? 4 : 6,
              horizontal: 6,
            ),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                headerLabel,
                maxLines: 1,
                style: context.tt.labelSmall?.copyWith(
                  color: Colors.white,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 0.2,
                ),
              ),
            ),
          ),
          Container(
            width: double.infinity,
            padding: EdgeInsets.symmetric(
              vertical: compact ? 10 : 14,
              horizontal: compact ? 4 : 8,
            ),
            decoration: BoxDecoration(
              color: innerSurface,
              borderRadius: BorderRadius.circular(15.5),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, color: accentColor, size: compact ? 20 : 24),
                SizedBox(height: compact ? 4 : 6),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    value,
                    maxLines: 1,
                    style: (compact ? context.tt.titleMedium : context.tt.titleLarge)?.copyWith(
                      color: accentColor,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _TerminalNoticeView extends StatelessWidget {
  final PandaMood mood;
  final String title;
  final String subtitle;
  final String primaryLabel;
  final VoidCallback onPrimary;
  final String? secondaryLabel;
  final VoidCallback? onSecondary;

  const _TerminalNoticeView({
    required this.mood,
    required this.title,
    required this.subtitle,
    required this.primaryLabel,
    required this.onPrimary,
    this.secondaryLabel,
    this.onSecondary,
  });

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        body: SafeArea(
          child: LayoutBuilder(
            builder: (context, constraints) {
              final isCompact = constraints.maxHeight < 520;
              final orbSize = (constraints.maxHeight * (isCompact ? 0.24 : 0.26))
                  .clamp(92.0, 176.0);
              final vPad = isCompact ? 14.0 : 28.0;

              return SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                padding: EdgeInsets.symmetric(horizontal: 24, vertical: vPad),
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    minHeight: max(0.0, constraints.maxHeight - vPad * 2),
                  ),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 440),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          AnimatedPolandPanda(mood: mood, size: orbSize),
                          SizedBox(height: isCompact ? 10 : 14),
                          Text(
                            title,
                            style: (isCompact
                                    ? context.tt.headlineSmall
                                    : context.tt.headlineMedium)
                                ?.copyWith(fontWeight: FontWeight.w800),
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 8),
                          Text(
                            subtitle,
                            style: context.tt.bodyMedium?.copyWith(
                              color: context.cs.onSurfaceVariant,
                              height: 1.5,
                            ),
                            textAlign: TextAlign.center,
                          ),
                          SizedBox(height: isCompact ? 16 : 24),
                          SizedBox(
                            width: double.infinity,
                            child: TactileButton(text: primaryLabel, onPressed: onPrimary),
                          ),
                          if (secondaryLabel != null && onSecondary != null) ...[
                            const SizedBox(height: 10),
                            TextButton(onPressed: onSecondary, child: Text(secondaryLabel!)),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

class _SpellingTileChip extends StatelessWidget {
  final String label;
  final bool compact;
  final bool selected;
  final VoidCallback? onTap;

  const _SpellingTileChip({
    required this.label,
    required this.compact,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final borderColor = selected ? context.cs.primary : context.polandColors.border;
    final shadowColor = selected
        ? (context.isDark ? const Color(0xFFD4D4D8) : const Color(0xFF09090B))
        : context.polandColors.borderShadow;
    final bgColor = selected ? context.cs.surfaceContainerHighest : context.cs.surface;

    return Semantics(
      button: true,
      selected: selected,
      enabled: onTap != null,
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: MediaQuery.disableAnimationsOf(context) ? Duration.zero : const Duration(milliseconds: 110),
          constraints: BoxConstraints(
            minWidth: compact ? 44 : 56,
            minHeight: 46,
          ),
          padding: EdgeInsets.symmetric(
            horizontal: compact ? 12 : 14,
            vertical: 9,
          ),
          decoration: BoxDecoration(
            color: bgColor,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: borderColor, width: 2),
            boxShadow: [
              BoxShadow(color: shadowColor, offset: const Offset(0, 3)),
            ],
          ),
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: compact
                ? context.tt.titleMedium?.copyWith(fontWeight: FontWeight.w800)
                : context.tt.titleSmall?.copyWith(fontWeight: FontWeight.w700),
          ),
        ),
      ),
    );
  }
}

