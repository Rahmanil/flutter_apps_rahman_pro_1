import 'package:material_ui/material_ui.dart';

import '../../state/app_scope.dart';
import 'matching_game_screen.dart';
import 'quiz_launcher.dart';
import 'quiz_screen.dart';
import 'scrabble_game_screen.dart';

/// The four practice games from the home page design. They draw on
/// questions from every unit the learner has unlocked.
enum GameMode {
  matching(
    'Matching',
    'Pair each question with its answer',
    'assets/images/icon_matching.png',
  ),
  puzzle(
    'Puzzle',
    'Solve i–iv statement puzzles',
    'assets/images/icon_puzzle.png',
  ),
  scrabble(
    'Scrabble',
    'Spell the answer from letter tiles',
    'assets/images/icon_scrabble.png',
  ),
  fillBlank(
    'Fill in the Blank',
    'Complete the missing word',
    'assets/images/icon_fill.png',
  );

  const GameMode(this.title, this.subtitle, this.icon);
  final String title;
  final String subtitle;
  final String icon;
}

Future<void> startGameMode(BuildContext context, GameMode mode) async {
  final s = AppScope.read(context);
  final content = AppScope.contentOf(context);
  final unlocked = content.questions.where((q) => s.isUnlocked(q.topic)).toList();
  final type = switch (mode) {
    GameMode.puzzle => 'Question Choices',
    GameMode.fillBlank => 'Fill in the Blank',
    _ => null,
  };
  if (type != null && !unlocked.any((q) => q.type == type)) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Unlock more topics to play ${mode.title}.')),
    );
    return;
  }
  // Puzzle and Fill in the Blank run in the quiz screen, so they offer Timed
  // and Untimed like unit levels. Matching and Scrabble have no timer.
  var timed = false;
  if (type != null) {
    final picked = await chooseChallengeMode(context, title: mode.title);
    if (picked == null || !context.mounted) return;
    timed = picked;
  }
  final Widget screen;
  switch (mode) {
    case GameMode.matching:
      screen = MatchingGameScreen(pool: unlocked);
    case GameMode.scrabble:
      screen = ScrabbleGameScreen(pool: unlocked);
    case GameMode.puzzle:
      final session = drawSession(
        unlocked.where((q) => q.type == 'Question Choices').toList(),
        6,
      );
      screen = QuizScreen(
        title: 'Puzzle',
        subtitle: 'Statement puzzles (i, ii, iii, iv)',
        practice: true,
        mode: mode.name,
        timed: timed,
        questions: session.questions,
        reserve: session.reserve,
      );
    case GameMode.fillBlank:
      final session = drawSession(
        unlocked.where((q) => q.type == 'Fill in the Blank').toList(),
        8,
      );
      screen = QuizScreen(
        title: 'Fill in the Blank',
        subtitle: 'OrienQuest',
        practice: true,
        mode: mode.name,
        timed: timed,
        questions: session.questions,
        reserve: session.reserve,
      );
  }
  await Navigator.of(context).push(MaterialPageRoute(builder: (_) => screen));
}
