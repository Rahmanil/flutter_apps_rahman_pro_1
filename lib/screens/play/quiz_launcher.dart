import 'package:material_ui/material_ui.dart';

import '../../data/content_repository.dart';
import '../../models/content.dart';
import '../../state/app_scope.dart';
import '../../theme/app_theme.dart';
import '../../widgets/common.dart';
import '../notes/topic_notes_screen.dart';
import 'quiz_screen.dart';

/// Questions per topic level.
const topicSessionLength = 10;

/// Questions per practice round (no hearts lost; restores a heart).
const practiceSessionLength = 6;

/// Spare questions drawn alongside a session for the Skip card to swap in.
const skipReserve = 3;

/// Draws [count] questions from [pool] plus up to [skipReserve] spares.
({List<Question> questions, List<Question> reserve}) drawSession(
  List<Question> pool,
  int count,
) {
  final all = ContentRepository.buildSession(pool, count + skipReserve);
  final n = all.length < count ? all.length : count;
  return (questions: all.sublist(0, n), reserve: all.sublist(n));
}

/// Asks for Timed or Untimed mode, remembering the choice for next time.
/// Returns true for Timed, false for Untimed, or null if dismissed.
Future<bool?> chooseChallengeMode(BuildContext context, {required String title}) {
  final s = AppScope.read(context);
  return showModalBottomSheet<bool>(
    context: context,
    backgroundColor: AppColors.creamLight,
    showDragHandle: true,
    builder: (sheet) {
      Widget option({
        required bool timed,
        required IconData icon,
        required String name,
        required String blurb,
      }) {
        final last = s.timedMode == timed;
        return Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: CreamCard(
            key: ValueKey(timed ? 'mode-timed' : 'mode-untimed'),
            glow: last,
            borderColor: last ? AppColors.gold : AppColors.line,
            padding: const EdgeInsets.all(14),
            onTap: () {
              s.setTimedMode(timed);
              Navigator.of(sheet).pop(timed);
            },
            child: Row(
              children: [
                Icon(icon, color: AppColors.goldDeep, size: 36),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(name, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
                      const SizedBox(height: 2),
                      Text(blurb, style: const TextStyle(color: AppColors.inkSoft, fontSize: 13.5, height: 1.3)),
                    ],
                  ),
                ),
                if (last)
                  const Padding(
                    padding: EdgeInsets.only(left: 6),
                    child: Text('Last used', style: TextStyle(fontSize: 11.5, color: AppColors.inkSoft)),
                  ),
              ],
            ),
          ),
        );
      }

      return SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(title, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
              const SizedBox(height: 4),
              const Text('Choose how you want to play.', style: TextStyle(color: AppColors.inkSoft, fontSize: 14)),
              const SizedBox(height: 14),
              option(
                timed: true,
                icon: Icons.timer_rounded,
                name: 'Timed',
                blurb: 'Fast-paced. Each question has a countdown; running out of time counts as wrong.',
              ),
              option(
                timed: false,
                icon: Icons.self_improvement_rounded,
                name: 'Untimed',
                blurb: 'Self-paced. Take as long as you need on every question.',
              ),
            ],
          ),
        ),
      );
    },
  );
}

/// Launches a topic level, or explains how to get hearts back.
Future<void> startTopicQuiz(BuildContext context, int topic, {bool replace = false}) async {
  final s = AppScope.read(context);
  if (s.hearts == 0) {
    await showOutOfHearts(context, topic: topic);
    return;
  }
  final timed = await chooseChallengeMode(context, title: 'Topic $topic');
  if (timed == null || !context.mounted) return;
  final content = AppScope.contentOf(context);
  final session = drawSession(content.questionsForTopic(topic), topicSessionLength);
  final route = MaterialPageRoute<void>(
    builder: (_) => QuizScreen(
      title: 'Topic $topic',
      subtitle: topicById(topic).short,
      topic: topic,
      questions: session.questions,
      reserve: session.reserve,
      timed: timed,
    ),
  );
  final nav = Navigator.of(context);
  await (replace ? nav.pushReplacement(route) : nav.push(route));
}

/// A heart-free practice round over the unlocked topics. It is always
/// untimed: it is a recovery round, not a challenge.
Future<void> startPractice(
  BuildContext context, {
  String? type,
  String? title,
  bool replace = false,
}) async {
  final s = AppScope.read(context);
  final content = AppScope.contentOf(context);
  final pool = content.questions
      .where((q) => s.isUnlocked(q.topic) && (type == null || q.type == type))
      .toList();
  final session = drawSession(pool, practiceSessionLength);
  final route = MaterialPageRoute<void>(
    builder: (_) => QuizScreen(
      title: title ?? 'Practice Round',
      subtitle: 'Earn back a heart',
      practice: true,
      timed: false,
      questions: session.questions,
      reserve: session.reserve,
    ),
  );
  final nav = Navigator.of(context);
  await (replace ? nav.pushReplacement(route) : nav.push(route));
}

Future<void> showOutOfHearts(BuildContext context, {int? topic}) {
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
          if (topic != null) ...[
            const SizedBox(height: 10),
            TactileButton(
              label: 'Review Topic $topic Notes',
              icon: Icons.menu_book_rounded,
              style: TactileStyle.cream,
              onPressed: () {
                Navigator.of(sheet).pop();
                Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => TopicNotesScreen(topic: topic)),
                );
              },
            ),
          ],
        ],
      ),
    ),
  );
}
