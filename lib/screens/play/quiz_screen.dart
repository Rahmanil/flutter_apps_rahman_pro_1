import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../models/content.dart';
import '../../state/app_scope.dart';
import '../../state/app_state.dart';
import '../../theme/app_theme.dart';
import '../../widgets/common.dart';
import '../../widgets/confetti.dart';
import 'level_complete_screen.dart';

/// Time for one question in Timed mode, scaled to how much there is to
/// read: 15 s plus a reading allowance of 3 words a second over the
/// question and its options, rounded up to 5 s and kept within 20–60 s.
Duration questionTimeLimit(Question q) {
  final words = '${q.text} ${q.options.join(' ')}'
      .split(RegExp(r'\s+'))
      .where((w) => w.isNotEmpty)
      .length;
  final secs = (15 + words / 3).clamp(20, 60);
  return Duration(seconds: (secs / 5).ceil() * 5);
}

/// One quiz session (QUESTION PAGE), with instant answer feedback
/// (ANSWER PAGE): optional timer, hearts, Kad Kuasa power cards, read-aloud.
class QuizScreen extends StatefulWidget {
  const QuizScreen({
    super.key,
    required this.title,
    required this.subtitle,
    required this.questions,
    this.reserve = const [],
    this.topic,
    this.practice = false,
    this.mode,
    this.timed = true,
  });

  final String title;
  final String subtitle;
  final List<Question> questions;

  /// Spare questions from the same pool that the Skip card swaps in.
  final List<Question> reserve;

  /// Timed mode (Quizizz-style countdown per question) or Untimed mode
  /// (Duolingo-style, self-paced).
  final bool timed;

  /// The topic level being played, or null for mixed practice.
  final int? topic;

  /// Practice rounds cost no hearts and restore one at the end.
  final bool practice;

  /// Practice game mode name, if launched from a game card.
  final String? mode;

  @override
  State<QuizScreen> createState() => _QuizScreenState();
}

class _QuizScreenState extends State<QuizScreen>
    with TickerProviderStateMixin, WidgetsBindingObserver {
  late final List<Question> _questions = [...widget.questions];
  late final List<Question> _reserve = [...widget.reserve];
  int _index = 0;
  int? _picked;
  bool _answered = false;
  bool _timedOut = false;
  int _correct = 0;

  /// Questions skipped with no spare to swap in; they don't count.
  int _dropped = 0;

  /// Options faded out by 50:50 or struck by a Second Chance.
  final Set<int> _removed = {};

  /// The card played on this question (one per question).
  PowerCard? _cardUsed;
  bool _secondChanceArmed = false;
  String? _notice;
  Timer? _timer;
  int _tenths = 0;
  int _limitTenths = 300;

  /// The countdown holds while the app is in the background or a dialog is
  /// open, so time isn't lost to things that aren't the question.
  bool _paused = false;
  String? _support;
  late final AnimationController _confetti = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1600),
  );
  late final AnimationController _shake = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 420),
  );

  Question get _q => _questions[_index];
  AppState get _state => AppScope.read(context);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _startTimer();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _timer?.cancel();
    _confetti.dispose();
    _shake.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _paused = state != AppLifecycleState.resumed;
  }

  void _startTimer() {
    _timer?.cancel();
    if (!widget.timed) return;
    _limitTenths = questionTimeLimit(_q).inMilliseconds ~/ 100;
    _tenths = _limitTenths;
    _timer = Timer.periodic(const Duration(milliseconds: 100), (t) {
      if (!mounted || _paused) return;
      setState(() => _tenths--);
      if (_tenths <= 0) {
        t.cancel();
        _timedOut = true;
        _submit(null);
      }
    });
  }

  /// Clears everything that belongs to one question.
  void _resetQuestionState() {
    _answered = false;
    _picked = null;
    _timedOut = false;
    _removed.clear();
    _cardUsed = null;
    _secondChanceArmed = false;
    _notice = null;
    _support = null;
  }

  void _submit(int? option) {
    if (_answered) return;
    final s = _state;
    final correct = option == _q.answer;
    // Second Chance: a wrong pick is struck out and the learner tries again.
    // Running out of time still ends the question.
    if (!correct && option != null && _secondChanceArmed) {
      HapticFeedback.heavyImpact();
      _shake.forward(from: 0);
      setState(() {
        _secondChanceArmed = false;
        _removed.add(option);
        _notice = 'Second Chance saved you! That option is out. Pick again.';
      });
      return;
    }
    _timer?.cancel();
    setState(() {
      _answered = true;
      _picked = option;
      _support = AppScope.contentOf(context).supportingSentence(_q);
      if (correct) _correct++;
    });
    s.recordAnswer(correct: correct);
    if (s.soundOn) SystemSound.play(SystemSoundType.click);
    if (correct) {
      HapticFeedback.mediumImpact();
      _confetti.forward(from: 0);
    } else {
      HapticFeedback.heavyImpact();
      _shake.forward(from: 0);
      if (!widget.practice) s.loseHeart();
    }
  }

  void _continue() {
    final s = _state;
    final outOfHearts = !widget.practice && s.hearts == 0;
    if (outOfHearts || _index == _questions.length - 1) {
      _finish(outOfHearts: outOfHearts);
      return;
    }
    setState(() {
      _index++;
      _resetQuestionState();
    });
    _startTimer();
  }

  void _finish({required bool outOfHearts}) {
    _timer?.cancel();
    final s = _state;
    final reached = outOfHearts ? _index + 1 : _questions.length;
    final answered = reached - _dropped;
    final result = s.finishSession(
      topic: widget.topic,
      correct: _correct,
      total: answered,
      outOfHearts: outOfHearts,
      practice: widget.practice,
    );
    PowerCard? bonus;
    if (widget.mode != null && result.accuracy >= 0.8) {
      bonus = PowerCard.values[math.Random().nextInt(PowerCard.values.length)];
      s.addCard(bonus);
    }
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(
        builder: (_) => LevelCompleteScreen(
          result: result,
          outOfHearts: outOfHearts,
          practice: widget.practice,
          bonusCard: bonus,
          title: widget.title,
        ),
      ),
    );
  }

  Future<bool> _confirmQuit() async {
    if (_index == 0 && !_answered) return true;
    _paused = true;
    final quit = await showDialog<bool>(
      context: context,
      builder: (d) => AlertDialog(
        backgroundColor: AppColors.creamLight,
        title: const Text('Leave this level?'),
        content: const Text('Your answers in this session won’t be saved.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(d).pop(false),
            child: const Text('Keep playing'),
          ),
          TextButton(
            onPressed: () => Navigator.of(d).pop(true),
            child: const Text('Leave', style: TextStyle(color: AppColors.wrong)),
          ),
        ],
      ),
    );
    _paused = false;
    return quit ?? false;
  }

  // ------------------------------------------------------- power cards ---
  /// Skip either swaps in a spare question or, with none left, drops this
  /// one from the score; it is refused only if nothing would be left to
  /// score.
  bool get _canSkip =>
      _reserve.isNotEmpty || _questions.length - _dropped > 1;

  bool _canPlay(PowerCard c) =>
      !_answered &&
      _cardUsed == null &&
      (c != PowerCard.skip || _canSkip);

  void _useCard(PowerCard c) {
    if (!_canPlay(c)) return;
    final s = _state;
    if (!s.useCard(c)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No cards left. Earn more from missions and practice games!')),
      );
      return;
    }
    HapticFeedback.selectionClick();
    switch (c) {
      case PowerCard.fiftyFifty:
        final wrong = [
          for (var i = 0; i < _q.options.length; i++)
            if (i != _q.answer && !_removed.contains(i)) i,
        ]..shuffle();
        setState(() {
          _cardUsed = c;
          _removed.addAll(wrong.take(2));
        });
      case PowerCard.secondChance:
        setState(() {
          _cardUsed = c;
          _secondChanceArmed = true;
          _notice = 'Second Chance ready: if your first pick is wrong, you can try again without losing a heart.';
        });
      case PowerCard.skip:
        _skip();
    }
  }

  void _skip() {
    if (_reserve.isNotEmpty) {
      setState(() {
        _questions[_index] = _reserve.removeAt(0);
        _resetQuestionState();
        _notice = 'Skipped! Here’s a fresh question.';
      });
      _startTimer();
      return;
    }
    // No spare question: this one simply doesn't count.
    _timer?.cancel();
    _dropped++;
    if (_index == _questions.length - 1) {
      _finish(outOfHearts: false);
      return;
    }
    setState(() {
      _index++;
      _resetQuestionState();
      _notice = 'Skipped! That question won’t count toward your score.';
    });
    _startTimer();
  }

  // ------------------------------------------------------------- build ---
  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final total = _questions.length;
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        if (await _confirmQuit() && context.mounted) Navigator.of(context).pop();
      },
      child: Scaffold(
        body: PatternBackground(
          child: Stack(
            children: [
              SafeArea(
                child: Column(
                  children: [
                    _header(context),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(18, 8, 18, 0),
                      child: Row(
                        children: [
                          Expanded(
                            child: GoldProgressBar(
                              value: (_index + (_answered ? 1 : 0)) / total,
                              height: 14,
                              track: AppColors.line,
                            ),
                          ),
                          const SizedBox(width: 12),
                          if (widget.practice)
                            const Text(
                              'Practice',
                              style: TextStyle(
                                fontWeight: FontWeight.w800,
                                color: AppColors.correct,
                              ),
                            )
                          else ...[
                            const Icon(Icons.favorite_rounded, color: AppColors.heart),
                            const SizedBox(width: 3),
                            Text(
                              '${s.hearts}',
                              style: const TextStyle(
                                fontWeight: FontWeight.w800,
                                fontSize: 17,
                                color: AppColors.heart,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    Expanded(
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.fromLTRB(18, 10, 18, 24),
                        child: AnimatedSwitcher(
                          duration: const Duration(milliseconds: 300),
                          transitionBuilder: (child, a) => FadeTransition(
                            opacity: a,
                            child: SlideTransition(
                              position: Tween(
                                begin: const Offset(0.08, 0),
                                end: Offset.zero,
                              ).animate(a),
                              child: child,
                            ),
                          ),
                          child: Column(
                            key: ValueKey(_q.id),
                            children: [
                              _mascotAndCards(s),
                              _questionCard(total),
                              if (_notice != null && !_answered) _noticeCard(),
                              const SizedBox(height: 14),
                              for (var i = 0; i < _q.options.length; i++)
                                _OptionTile(
                                  letter: String.fromCharCode(65 + i),
                                  text: _q.options[i],
                                  state: _optionState(i),
                                  shake: _shake,
                                  onTap: () => _submit(i),
                                ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    AnimatedSize(
                      duration: const Duration(milliseconds: 260),
                      curve: Curves.easeOutCubic,
                      child: _answered ? _feedback() : const SizedBox(width: double.infinity),
                    ),
                  ],
                ),
              ),
              Positioned.fill(
                child: IgnorePointer(child: ConfettiOverlay(animation: _confetti)),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _header(BuildContext context) {
    final secs = (_tenths / 10).ceil().clamp(0, 999);
    final low = secs <= 5 && !_answered;
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 10, 14, 0),
      child: Row(
        children: [
          Material(
            color: AppColors.creamLight,
            shape: const CircleBorder(side: BorderSide(color: AppColors.line)),
            elevation: 2,
            shadowColor: const Color(0x33000000),
            child: IconButton(
              tooltip: 'Back',
              icon: const Icon(Icons.chevron_left_rounded, size: 30),
              onPressed: () async {
                if (await _confirmQuit() && context.mounted) Navigator.of(context).pop();
              },
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _q.type == 'Direct Question' ? widget.title : _q.type,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
                ),
                Text(
                  _q.type == 'Direct Question' ? widget.subtitle : widget.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: AppColors.inkSoft, fontSize: 14),
                ),
              ],
            ),
          ),
          if (!widget.timed)
            const _UntimedPill()
          else
          Semantics(
            label: '$secs seconds left',
            child: Container(
              width: 116,
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 10),
              decoration: BoxDecoration(
                color: AppColors.creamLight,
                borderRadius: BorderRadius.circular(22),
                border: Border.all(color: low ? AppColors.wrong : AppColors.gold, width: 1.4),
                boxShadow: [
                  BoxShadow(
                    color: (low ? AppColors.wrong : AppColors.gold).withValues(alpha: 0.25),
                    blurRadius: 10,
                  ),
                ],
              ),
              child: Column(
                children: [
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        low ? Icons.alarm_rounded : Icons.timer_outlined,
                        color: low ? AppColors.wrong : AppColors.goldDeep,
                        size: 22,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        '${secs ~/ 60}:${(secs % 60).toString().padLeft(2, '0')}',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w800,
                          color: low ? AppColors.wrong : AppColors.ink,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ],
                  ),
                  ),
                  const SizedBox(height: 5),
                  GoldProgressBar(
                    value: _tenths / _limitTenths,
                    height: 6,
                    track: AppColors.line,
                    color: low ? AppColors.wrong : null,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _mascotAndCards(AppState s) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        const SizedBox(width: 12),
        Image.asset('assets/images/mascot_pencil.png', height: 86),
        const Spacer(),
        Container(
          padding: const EdgeInsets.fromLTRB(8, 6, 8, 8),
          decoration: BoxDecoration(
            color: AppColors.creamLight,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.line),
            boxShadow: const [BoxShadow(color: Color(0x14000000), blurRadius: 8)],
          ),
          child: Column(
            children: [
              const Text(
                '✧ Kad Kuasa ✧',
                style: TextStyle(color: AppColors.inkSoft, fontSize: 12.5, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 4),
              Row(
                children: [
                  for (final c in PowerCard.values)
                    _PowerCardButton(
                      key: ValueKey('card-${c.name}'),
                      icon: switch (c) {
                        PowerCard.fiftyFifty => Icons.balance_rounded,
                        PowerCard.secondChance => Icons.shield_rounded,
                        PowerCard.skip => Icons.skip_next_rounded,
                      },
                      label: c.short,
                      name: c.label,
                      count: s.powerCards[c] ?? 0,
                      enabled: _canPlay(c),
                      active: _cardUsed == c && !_answered,
                      onTap: () => _useCard(c),
                    ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _questionCard(int total) {
    final narrator = AppScope.narratorOf(context);
    return CreamCard(
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 14),
      borderColor: AppColors.gold.withValues(alpha: 0.6),
      child: Column(
        children: [
          OrnamentLabel('Question ${_index + 1}/$total'),
          const SizedBox(height: 14),
          _BlankText(_q.text),
          if (_q.picture != null) ...[
            const SizedBox(height: 12),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.parchment,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.line),
              ),
              child: Row(
                children: [
                  const Icon(Icons.image_outlined, color: AppColors.goldDeep, size: 34),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'PICTURE',
                          style: TextStyle(
                            fontSize: 11,
                            letterSpacing: 1,
                            color: AppColors.inkSoft,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        Text(
                          _q.picture!,
                          style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 8),
          Row(
            children: [
              Flexible(
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: AppColors.goldLight,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    'Topic ${_q.topic} · ${_q.type}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                  ),
                ),
              ),
              const Spacer(),
              IconButton(
                tooltip: 'Read question aloud',
                icon: const Icon(Icons.volume_up_rounded, color: AppColors.goldDeep),
                onPressed: () {
                  final opts = [
                    for (var i = 0; i < _q.options.length; i++)
                      if (!_removed.contains(i)) '${String.fromCharCode(65 + i)}. ${_q.options[i]}',
                  ].join('. ');
                  narrator.speakOnce('${_q.text.replaceAll(RegExp(r'_{3,}'), 'blank')}. $opts');
                  if (!narrator.available) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Read-aloud isn’t available on this device.')),
                    );
                  }
                },
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _noticeCard() => Padding(
    padding: const EdgeInsets.only(top: 12),
    child: Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF6D8),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.gold),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.auto_awesome_rounded, color: AppColors.goldDeep),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              _notice!,
              style: const TextStyle(fontSize: 14, height: 1.35, fontStyle: FontStyle.italic),
            ),
          ),
        ],
      ),
    ),
  );

  _OptionState _optionState(int i) {
    if (!_answered) {
      return _removed.contains(i) ? _OptionState.removed : _OptionState.idle;
    }
    if (i == _q.answer) {
      return i == _picked ? _OptionState.correct : _OptionState.reveal;
    }
    if (i == _picked) return _OptionState.wrong;
    return _removed.contains(i) ? _OptionState.removed : _OptionState.dim;
  }

  Widget _feedback() {
    final right = _picked == _q.answer;
    final color = right ? AppColors.correct : AppColors.wrong;
    final bg = right ? AppColors.correctLight : AppColors.wrongLight;
    final letter = String.fromCharCode(65 + _q.answer);
    final praise = const ['Excellent!', 'Well done!', 'Brilliant!', 'Spot on!'];
    return Container(
      width: double.infinity,
      padding: EdgeInsets.fromLTRB(20, 16, 20, 16 + MediaQuery.paddingOf(context).bottom * 0),
      decoration: BoxDecoration(
        color: bg,
        border: Border(top: BorderSide(color: color.withValues(alpha: 0.5), width: 2)),
        boxShadow: const [BoxShadow(color: Color(0x22000000), blurRadius: 12, offset: Offset(0, -2))],
      ),
      child: SafeArea(
        top: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  right ? Icons.check_circle_rounded : (_timedOut ? Icons.timer_off_rounded : Icons.cancel_rounded),
                  color: color,
                  size: 30,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    right
                        ? praise[_index % praise.length]
                        : (_timedOut ? 'Time’s up!' : 'Not quite'),
                    style: TextStyle(color: color, fontSize: 22, fontWeight: FontWeight.w800),
                  ),
                ),
                if (right)
                  Text(
                    '+10 XP',
                    style: TextStyle(color: color, fontWeight: FontWeight.w800, fontSize: 16),
                  )
                else if (!widget.practice)
                  const Row(
                    children: [
                      Icon(Icons.heart_broken_rounded, color: AppColors.heart, size: 20),
                      Text(' −1', style: TextStyle(color: AppColors.heart, fontWeight: FontWeight.w800)),
                    ],
                  ),
              ],
            ),
            const SizedBox(height: 6),
            ConstrainedBox(
              constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * 0.26),
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text.rich(
                      TextSpan(
                        children: [
                          TextSpan(
                            text: right ? 'Answer: ' : 'Correct answer: ',
                            style: const TextStyle(fontWeight: FontWeight.w800),
                          ),
                          TextSpan(text: '$letter. ${_q.correctText}'),
                        ],
                      ),
                      style: const TextStyle(fontSize: 15, height: 1.35, color: AppColors.ink),
                    ),
                    if (_q.note != null &&
                        !_q.correctText.toLowerCase().startsWith(_q.note!.toLowerCase())) ...[
                      const SizedBox(height: 4),
                      Text(
                        _q.note!,
                        style: const TextStyle(fontSize: 14, color: AppColors.inkSoft),
                      ),
                    ],
                    if (_support != null) ...[
                      const SizedBox(height: 8),
                      Text(
                        'From the Unit ${_q.unit} notes',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                          color: AppColors.inkSoft,
                          letterSpacing: 0.4,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '“$_support”',
                        style: const TextStyle(fontSize: 14, height: 1.35, fontStyle: FontStyle.italic),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            TactileButton(
              key: const ValueKey('continue'),
              label: _index == _questions.length - 1 ||
                      (!widget.practice && AppScope.of(context).hearts == 0)
                  ? 'See Results'
                  : 'Next',
              icon: Icons.arrow_forward_rounded,
              style: right ? TactileStyle.green : TactileStyle.red,
              onPressed: _continue,
            ),
          ],
        ),
      ),
    );
  }
}

/// Renders question text with "______" blanks drawn as gold underlines.
class _BlankText extends StatelessWidget {
  const _BlankText(this.text);
  final String text;

  @override
  Widget build(BuildContext context) {
    const style = TextStyle(fontSize: 19.5, height: 1.4, fontWeight: FontWeight.w600, color: AppColors.ink);
    final parts = text.split(RegExp(r'_{3,}'));
    if (parts.length == 1) {
      return Text(text, textAlign: TextAlign.center, style: style);
    }
    return Text.rich(
      TextSpan(
        children: [
          for (var i = 0; i < parts.length; i++) ...[
            TextSpan(text: parts[i]),
            if (i < parts.length - 1)
              const TextSpan(
                text: '    ',
                style: TextStyle(
                  decoration: TextDecoration.underline,
                  decorationColor: AppColors.goldDeep,
                  decorationThickness: 2.5,
                ),
              ),
          ],
        ],
      ),
      textAlign: TextAlign.center,
      style: style,
    );
  }
}

enum _OptionState { idle, removed, correct, wrong, reveal, dim }

class _OptionTile extends StatelessWidget {
  const _OptionTile({
    required this.letter,
    required this.text,
    required this.state,
    required this.shake,
    required this.onTap,
  });

  final String letter;
  final String text;
  final _OptionState state;
  final Animation<double> shake;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final (bg, border, fg) = switch (state) {
      _OptionState.correct => (AppColors.correct, AppColors.correct, Colors.white),
      _OptionState.wrong => (AppColors.wrong, AppColors.wrong, Colors.white),
      _OptionState.reveal => (AppColors.correctLight, AppColors.correct, AppColors.ink),
      _ => (AppColors.creamLight, AppColors.line, AppColors.ink),
    };
    final faded = state == _OptionState.removed || state == _OptionState.dim;
    Widget tile = AnimatedContainer(
      duration: const Duration(milliseconds: 220),
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: border, width: state == _OptionState.idle ? 1 : 2),
        boxShadow: [
          BoxShadow(
            color: state == _OptionState.correct
                ? AppColors.correct.withValues(alpha: 0.45)
                : AppColors.cocoa.withValues(alpha: 0.10),
            blurRadius: state == _OptionState.correct ? 16 : 6,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: state == _OptionState.idle ? onTap : null,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 15),
            child: Row(
              children: [
                Text(
                  '$letter.',
                  style: TextStyle(fontSize: 19, fontWeight: FontWeight.w800, color: fg),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Text(
                    text,
                    style: TextStyle(
                      fontSize: 16.5,
                      height: 1.3,
                      color: fg,
                      fontWeight: FontWeight.w600,
                      decoration: state == _OptionState.removed ? TextDecoration.lineThrough : null,
                    ),
                  ),
                ),
                if (state == _OptionState.correct || state == _OptionState.reveal || state == _OptionState.wrong)
                  Container(
                    margin: const EdgeInsets.only(left: 8),
                    width: 30,
                    height: 30,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: state == _OptionState.wrong ? Colors.white : (state == _OptionState.correct ? Colors.white : AppColors.correct),
                    ),
                    child: Icon(
                      state == _OptionState.wrong ? Icons.close_rounded : Icons.check_rounded,
                      size: 20,
                      color: state == _OptionState.wrong
                          ? AppColors.wrong
                          : (state == _OptionState.correct ? AppColors.correct : Colors.white),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
    if (state == _OptionState.wrong) {
      tile = AnimatedBuilder(
        animation: shake,
        builder: (_, child) => Transform.translate(
          offset: Offset(math.sin(shake.value * math.pi * 6) * 8 * (1 - shake.value), 0),
          child: child,
        ),
        child: tile,
      );
    }
    return Semantics(
      button: state == _OptionState.idle,
      label: 'Option $letter: $text',
      child: AnimatedOpacity(
        opacity: faded ? 0.45 : 1,
        duration: const Duration(milliseconds: 200),
        child: tile,
      ),
    );
  }
}

/// Shown where the countdown sits in Timed mode.
class _UntimedPill extends StatelessWidget {
  const _UntimedPill();

  @override
  Widget build(BuildContext context) => Semantics(
    label: 'Untimed mode',
    child: Container(
      width: 116,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
      decoration: BoxDecoration(
        color: AppColors.creamLight,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: AppColors.line, width: 1.4),
      ),
      child: const FittedBox(
        fit: BoxFit.scaleDown,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.self_improvement_rounded, color: AppColors.goldDeep, size: 22),
            SizedBox(width: 4),
            Text(
              'Untimed',
              style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
            ),
          ],
        ),
      ),
    ),
  );
}

class _PowerCardButton extends StatelessWidget {
  const _PowerCardButton({
    super.key,
    required this.icon,
    required this.label,
    required this.name,
    required this.count,
    required this.enabled,
    required this.active,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final String name;
  final int count;
  final bool enabled;

  /// This card is the one played on the current question.
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final usable = enabled && count > 0;
    return Tooltip(
      message: '$name power card ($count left)',
      child: Bouncy(
        onTap: enabled ? onTap : null,
        child: Opacity(
          opacity: usable || active ? 1 : 0.45,
          child: Container(
            width: 50,
            height: 62,
            margin: const EdgeInsets.symmetric(horizontal: 3),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Color(0xFFFBEFD3), Color(0xFFEBD3A0)],
              ),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(
                color: active ? AppColors.correct : AppColors.goldDeep,
                width: active ? 2.4 : 1.4,
              ),
            ),
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(icon, color: AppColors.cocoaLight, size: 22),
                      Text(label, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w800)),
                    ],
                  ),
                ),
                Positioned(
                  right: -5,
                  bottom: -5,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                    decoration: BoxDecoration(
                      color: AppColors.cocoaLight,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      'x$count',
                      style: const TextStyle(color: Colors.white, fontSize: 10.5, fontWeight: FontWeight.w800),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
