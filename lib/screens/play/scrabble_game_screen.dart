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

/// Scrabble game: spell a one-word answer from shuffled letter tiles.
class ScrabbleGameScreen extends StatefulWidget {
  const ScrabbleGameScreen({super.key, required this.pool});
  final List<Question> pool;

  static final _word = RegExp(r'^[\p{L}]{3,12}$', unicode: true);

  static List<Question> usable(List<Question> pool) =>
      pool.where((q) => _word.hasMatch(q.correctText) && q.picture == null).toList();

  @override
  State<ScrabbleGameScreen> createState() => _ScrabbleGameScreenState();
}

class _ScrabbleGameScreenState extends State<ScrabbleGameScreen>
    with SingleTickerProviderStateMixin {
  static const words = 5;
  final _rnd = math.Random();
  late final List<Question> _questions;
  int _index = 0;
  late List<String> _tiles;
  final List<int> _placed = [];
  bool? _result;
  int _correct = 0;
  late final AnimationController _confetti = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1500),
  );

  @override
  void initState() {
    super.initState();
    final seen = <String>{};
    _questions = [
      for (final q in ScrabbleGameScreen.usable(widget.pool)..shuffle(_rnd))
        if (seen.add(q.correctText.toLowerCase())) q,
    ].take(words).toList();
    if (_questions.isNotEmpty) _setup();
  }

  @override
  void dispose() {
    _confetti.dispose();
    super.dispose();
  }

  String get _answer => _questions[_index].correctText.toUpperCase();

  void _setup() {
    const extras = 'AEIOUNRSTL';
    _tiles = [
      ..._answer.split(''),
      for (var i = 0; i < 2; i++) extras[_rnd.nextInt(extras.length)],
    ]..shuffle(_rnd);
    _placed.clear();
    _result = null;
  }

  void _place(int tile) {
    if (_result != null || _placed.contains(tile) || _placed.length >= _answer.length) return;
    HapticFeedback.selectionClick();
    setState(() => _placed.add(tile));
  }

  void _unplace(int slot) {
    if (_result != null || slot >= _placed.length) return;
    setState(() => _placed.removeAt(slot));
  }

  void _check() {
    final guess = _placed.map((i) => _tiles[i]).join();
    final ok = guess == _answer;
    AppScope.read(context).recordAnswer(correct: ok);
    setState(() {
      _result = ok;
      if (ok) _correct++;
    });
    if (ok) {
      HapticFeedback.mediumImpact();
      _confetti.forward(from: 0);
    } else {
      HapticFeedback.heavyImpact();
    }
  }

  void _next() {
    if (_index + 1 >= _questions.length) {
      _finish();
      return;
    }
    setState(() {
      _index++;
      _setup();
    });
  }

  void _finish() {
    final s = AppScope.read(context);
    final result = s.finishSession(
      topic: null,
      correct: _correct,
      total: _questions.length,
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
          title: 'Scrabble',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_questions.length < 2) {
      return Scaffold(
        appBar: AppBar(backgroundColor: AppColors.cream, title: const Text('Scrabble')),
        body: const Center(
          child: Padding(
            padding: EdgeInsets.all(32),
            child: Text(
              'Unlock more topics to play Scrabble.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 17),
            ),
          ),
        ),
      );
    }
    final q = _questions[_index];
    final full = _placed.length == _answer.length;
    return Scaffold(
      appBar: AppBar(
        backgroundColor: AppColors.cream,
        title: const Text('Scrabble', style: TextStyle(fontWeight: FontWeight.w800)),
      ),
      body: PatternBackground(
        child: Stack(
          children: [
            SafeArea(
              top: false,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(18, 10, 18, 24),
                children: [
                  GoldProgressBar(
                    value: (_index + (_result != null ? 1 : 0)) / _questions.length,
                    track: AppColors.line,
                  ),
                  const SizedBox(height: 14),
                  CreamCard(
                    child: Column(
                      children: [
                        OrnamentLabel('Word ${_index + 1}/${_questions.length}'),
                        const SizedBox(height: 12),
                        Text(
                          q.text,
                          textAlign: TextAlign.center,
                          style: const TextStyle(fontSize: 17, height: 1.4, fontWeight: FontWeight.w600),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Topic ${q.topic} · ${_answer.length} letters',
                          style: const TextStyle(color: AppColors.inkSoft, fontSize: 13),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),
                  Wrap(
                    alignment: WrapAlignment.center,
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      for (var i = 0; i < _answer.length; i++)
                        GestureDetector(
                          onTap: () => _unplace(i),
                          child: _Tile(
                            letter: i < _placed.length ? _tiles[_placed[i]] : '',
                            slot: true,
                            color: _result == null
                                ? null
                                : (_result! ? AppColors.correct : AppColors.wrong),
                          ),
                        ),
                    ],
                  ),
                  if (_result == false) ...[
                    const SizedBox(height: 10),
                    Text(
                      'Answer: ${q.correctText}',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: AppColors.wrong,
                        fontWeight: FontWeight.w800,
                        fontSize: 16,
                      ),
                    ),
                  ],
                  const SizedBox(height: 22),
                  Wrap(
                    alignment: WrapAlignment.center,
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (var i = 0; i < _tiles.length; i++)
                        AnimatedOpacity(
                          duration: const Duration(milliseconds: 150),
                          opacity: _placed.contains(i) ? 0.25 : 1,
                          child: Bouncy(
                            onTap: () => _place(i),
                            child: _Tile(letter: _tiles[i]),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 26),
                  if (_result == null)
                    Row(
                      children: [
                        Expanded(
                          child: TactileButton(
                            label: 'Clear',
                            style: TactileStyle.cream,
                            onPressed: _placed.isEmpty ? null : () => setState(_placed.clear),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: TactileButton(
                            label: 'Check',
                            style: TactileStyle.green,
                            onPressed: full ? _check : null,
                          ),
                        ),
                      ],
                    )
                  else
                    TactileButton(
                      label: _index + 1 >= _questions.length ? 'See Results' : 'Next Word',
                      icon: Icons.arrow_forward_rounded,
                      style: _result! ? TactileStyle.green : TactileStyle.red,
                      onPressed: _next,
                    ),
                ],
              ),
            ),
            Positioned.fill(child: IgnorePointer(child: ConfettiOverlay(animation: _confetti))),
          ],
        ),
      ),
    );
  }
}

class _Tile extends StatelessWidget {
  const _Tile({required this.letter, this.slot = false, this.color});
  final String letter;
  final bool slot;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final empty = letter.isEmpty;
    return Container(
      width: 40,
      height: 46,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: slot && empty ? AppColors.parchment : const Color(0xFFF3DDB0),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color ?? AppColors.goldDeep, width: color != null ? 2.4 : 1.2),
        boxShadow: empty
            ? null
            : const [BoxShadow(color: Color(0xFF9C7034), offset: Offset(0, 3))],
      ),
      child: Text(
        letter,
        style: const TextStyle(
          fontSize: 22,
          fontWeight: FontWeight.w800,
          fontFamily: AppText.serif,
          color: AppColors.ink,
        ),
      ),
    );
  }
}
