import 'package:material_ui/material_ui.dart';

import '../../data/content_repository.dart';
import '../../state/app_scope.dart';
import 'matching_game_screen.dart';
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
  final unlocked = content.questions.where((q) => s.isUnlocked(q.unit)).toList();
  final type = switch (mode) {
    GameMode.puzzle => 'Question Choices',
    GameMode.fillBlank => 'Fill in the Blank',
    _ => null,
  };
  if (type != null && !unlocked.any((q) => q.type == type)) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Unlock more units to play ${mode.title}.')),
    );
    return;
  }
  final Widget screen;
  switch (mode) {
    case GameMode.matching:
      screen = MatchingGameScreen(pool: unlocked);
    case GameMode.scrabble:
      screen = ScrabbleGameScreen(pool: unlocked);
    case GameMode.puzzle:
      screen = QuizScreen(
        title: 'Puzzle',
        subtitle: 'Statement puzzles (i, ii, iii, iv)',
        practice: true,
        mode: mode.name,
        questions: ContentRepository.buildSession(
          unlocked.where((q) => q.type == 'Question Choices').toList(),
          6,
        ),
      );
    case GameMode.fillBlank:
      screen = QuizScreen(
        title: 'Fill in the Blank',
        subtitle: 'OrienQuest',
        practice: true,
        mode: mode.name,
        questions: ContentRepository.buildSession(
          unlocked.where((q) => q.type == 'Fill in the Blank').toList(),
          8,
        ),
      );
  }
  await Navigator.of(context).push(MaterialPageRoute(builder: (_) => screen));
}
