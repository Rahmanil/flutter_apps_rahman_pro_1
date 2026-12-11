import 'package:material_ui/material_ui.dart';

import '../../data/content_repository.dart';
import '../../models/content.dart';
import '../../state/app_scope.dart';
import '../../theme/app_theme.dart';
import '../../widgets/common.dart';
import '../notes/note_reader_screen.dart';
import 'quiz_screen.dart';

/// Questions per unit level.
const unitSessionLength = 10;

/// Questions per practice round (no hearts lost; restores a heart).
const practiceSessionLength = 6;

/// Launches a unit level, or explains how to get hearts back.
Future<void> startUnitQuiz(BuildContext context, int unit, {bool replace = false}) async {
  final s = AppScope.read(context);
  if (s.hearts == 0) {
    await showOutOfHearts(context, unit: unit);
    return;
  }
  final content = AppScope.contentOf(context);
  final questions = ContentRepository.buildSession(
    content.questionsForUnit(unit),
    unitSessionLength,
  );
  final route = MaterialPageRoute<void>(
    builder: (_) => QuizScreen(
      title: 'Unit $unit',
      subtitle: unitTopics[unit]!,
      unit: unit,
      questions: questions,
    ),
  );
  final nav = Navigator.of(context);
  await (replace ? nav.pushReplacement(route) : nav.push(route));
}

/// A heart-free practice round over the unlocked units.
Future<void> startPractice(
  BuildContext context, {
  String? type,
  String? title,
  bool replace = false,
}) async {
  final s = AppScope.read(context);
  final content = AppScope.contentOf(context);
  final pool = content.questions
      .where((q) => s.isUnlocked(q.unit) && (type == null || q.type == type))
      .toList();
  final route = MaterialPageRoute<void>(
    builder: (_) => QuizScreen(
      title: title ?? 'Practice Round',
      subtitle: 'Earn back a heart',
      practice: true,
      questions: ContentRepository.buildSession(pool, practiceSessionLength),
    ),
  );
  final nav = Navigator.of(context);
  await (replace ? nav.pushReplacement(route) : nav.push(route));
}

Future<void> showOutOfHearts(BuildContext context, {int? unit}) {
  final s = AppScope.read(context);
  final wait = s.nextHeartIn;
  return showModalBottomSheet<void>(
    context: context,
    backgroundColor: AppColors.creamLight,
    showDragHandle: true,
    builder: (sheet) => Padding(
      padding: const EdgeInsets.fromLTRB(24, 0, 24, 28),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.heart_broken_rounded, color: AppColors.heart, size: 64),
          const SizedBox(height: 8),
          const Text(
            'Out of hearts',
            style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 6),
          Text(
            wait == null
                ? 'Your hearts are full.'
                : 'A heart refills in ${wait.inMinutes + 1} min. Practise now to earn one back straight away.',
            textAlign: TextAlign.center,
            style: const TextStyle(color: AppColors.inkSoft, fontSize: 15),
          ),
          const SizedBox(height: 18),
          TactileButton(
            label: 'Practice to Restore a Heart',
            icon: Icons.fitness_center_rounded,
            style: TactileStyle.green,
            onPressed: () {
              Navigator.of(sheet).pop();
              startPractice(context);
            },
          ),
          if (unit != null) ...[
            const SizedBox(height: 10),
            TactileButton(
              label: 'Review Unit $unit Notes',
              icon: Icons.menu_book_rounded,
              style: TactileStyle.cream,
              onPressed: () {
                Navigator.of(sheet).pop();
                Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => NoteReaderScreen(unit: unit)),
                );
              },
            ),
          ],
        ],
      ),
    ),
  );
}
