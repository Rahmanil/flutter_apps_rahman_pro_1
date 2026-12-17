import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../models/content.dart';
import '../../state/app_scope.dart';
import '../../state/app_state.dart';
import '../../theme/app_theme.dart';
import '../../widgets/common.dart';
import 'level_complete_screen.dart';

/// Matching game: pair each question with its answer, four pairs a round.
class MatchingGameScreen extends StatefulWidget {
  const MatchingGameScreen({super.key, required this.pool});
  final List<Question> pool;

  /// Questions whose answers are short enough to fit a matching tile.
  static List<Question> usable(List<Question> pool) => pool
      .where((q) =>
          q.correctText.length <= 42 &&
          q.text.length <= 170 &&
          q.picture == null &&
          q.type != 'Question Choices' &&
          q.type != 'Yes or No' &&
          q.type != 'True or Wrong')
      .toList();

  @override
  State<MatchingGameScreen> createState() => _MatchingGameScreenState();
}

class _MatchingGameScreenState extends State<MatchingGameScreen> {
  static const rounds = 3;
  static const pairsPerRound = 4;

  final _rnd = math.Random();
  late final List<Question> _questions;
  int _round = 0;
  late List<Question> _left;
  late List<Question> _right;
  final Set<String> _matched = {};
  String? _selectedLeft;
  String? _wrongFlash;
  int _firstTry = 0;
  final Set<String> _missed = {};

  @override
  void initState() {
    super.initState();
    final usable = MatchingGameScreen.usable(widget.pool)..shuffle(_rnd);
    // Avoid two questions sharing the same answer text in one game.
    final seen = <String>{};
    final unique = [
      for (final q in usable)
        if (seen.add(q.correctText.toLowerCase())) q,
    ];
    // Only whole rounds, so the last round isn't a lone pair.
    final whole = math.min(rounds, unique.length ~/ pairsPerRound) * pairsPerRound;
    _questions = unique.take(whole).toList();
    if (_questions.isNotEmpty) _setupRound();
  }

  int get _totalPairs => _questions.length;
  int get _roundCount => (_totalPairs / pairsPerRound).ceil();

  void _setupRound() {
    final start = _round * pairsPerRound;
    _left = _questions.sublist(start, math.min(start + pairsPerRound, _questions.length));
    _right = [..._left]..shuffle(_rnd);
    _matched.clear();
    _selectedLeft = null;
  }

  void _tapRight(Question q) {
    if (_selectedLeft == null || _matched.contains(q.id)) return;
    if (q.id == _selectedLeft) {
      HapticFeedback.mediumImpact();
      setState(() {
        _matched.add(q.id);
        if (!_missed.contains(q.id)) _firstTry++;
        _selectedLeft = null;
      });
      if (_matched.length == _left.length) {
        Future.delayed(const Duration(milliseconds: 600), _nextRound);
      }
    } else {
      HapticFeedback.heavyImpact();
      setState(() {
        _missed.add(_selectedLeft!);
        _wrongFlash = q.id;
      });
      Future.delayed(const Duration(milliseconds: 500), () {
        if (mounted) setState(() => _wrongFlash = null);
      });
    }
  }

  void _nextRound() {
    if (!mounted) return;
    if (_round + 1 >= _roundCount) {
      _finish();
      return;
    }
    setState(() {
      _round++;
      _setupRound();
    });
  }

  void _finish() {
    final s = AppScope.read(context);
    final result = s.finishSession(
      topic: null,
      correct: _firstTry,
      total: _totalPairs,
      outOfHearts: false,
      practice: true,
    );
    PowerCard? bonus;
    if (result.accuracy >= 0.8) {
      bonus = PowerCard.values[_rnd.nextInt(PowerCard.values.length)];
      s.addCard(bonus);
    }
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(
        builder: (_) => LevelCompleteScreen(
          result: result,
          outOfHearts: false,
          practice: true,
          bonusCard: bonus,
          title: 'Matching',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_questions.length < pairsPerRound) {
      return const _NotEnough(title: 'Matching');
    }
    return Scaffold(
      appBar: AppBar(
        backgroundColor: AppColors.cream,
        title: const Text('Matching', style: TextStyle(fontWeight: FontWeight.w800)),
      ),
      body: PatternBackground(
        child: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 16),
            child: Column(
              children: [
                GoldProgressBar(
                  value: (_round * pairsPerRound + _matched.length) / _totalPairs,
                  track: AppColors.line,
                ),
                const SizedBox(height: 10),
                Text(
                  'Round ${_round + 1} of $_roundCount · Tap a question, then its answer',
                  style: const TextStyle(color: AppColors.inkSoft),
                ),
                const SizedBox(height: 12),
                Expanded(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        flex: 6,
                        child: ListView(
                          children: [
                            for (final q in _left)
                              _MatchTile(
                                text: q.text.replaceAll(RegExp(r'_{3,}'), '____'),
                                small: true,
                                state: _matched.contains(q.id)
                                    ? _TileState.done
                                    : (_selectedLeft == q.id ? _TileState.selected : _TileState.idle),
                                onTap: () => setState(() => _selectedLeft = q.id),
                              ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        flex: 4,
                        child: ListView(
                          children: [
                            for (final q in _right)
                              _MatchTile(
                                text: q.correctText,
                                state: _matched.contains(q.id)
                                    ? _TileState.done
                                    : (_wrongFlash == q.id ? _TileState.wrong : _TileState.idle),
                                onTap: () => _tapRight(q),
                              ),
                          ],
                        ),
                      ),
                    ],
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

enum _TileState { idle, selected, done, wrong }

class _MatchTile extends StatelessWidget {
  const _MatchTile({
    required this.text,
    required this.state,
    required this.onTap,
    this.small = false,
  });

  final String text;
  final _TileState state;
  final VoidCallback onTap;
  final bool small;

  @override
  Widget build(BuildContext context) {
    final (bg, border) = switch (state) {
      _TileState.selected => (AppColors.goldLight, AppColors.goldDeep),
      _TileState.done => (AppColors.correctLight, AppColors.correct),
      _TileState.wrong => (AppColors.wrongLight, AppColors.wrong),
      _TileState.idle => (AppColors.creamLight, AppColors.line),
    };
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: AnimatedOpacity(
        opacity: state == _TileState.done ? 0.55 : 1,
        duration: const Duration(milliseconds: 250),
        child: Bouncy(
          onTap: state == _TileState.done ? null : onTap,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            constraints: const BoxConstraints(minHeight: 84),
            padding: const EdgeInsets.all(10),
            alignment: Alignment.centerLeft,
            decoration: BoxDecoration(
              color: bg,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: border, width: state == _TileState.idle ? 1 : 2),
              boxShadow: const [BoxShadow(color: Color(0x14000000), blurRadius: 6, offset: Offset(0, 3))],
            ),
            child: Text(
              text,
              style: TextStyle(
                fontSize: small ? 12.5 : 14.5,
                height: 1.25,
                fontWeight: small ? FontWeight.w500 : FontWeight.w800,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _NotEnough extends StatelessWidget {
  const _NotEnough({required this.title});
  final String title;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(backgroundColor: AppColors.cream, title: Text(title)),
    body: const Center(
      child: Padding(
        padding: EdgeInsets.all(32),
        child: Text(
          'Unlock more topics to play this game.',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 17),
        ),
      ),
    ),
  );
}
