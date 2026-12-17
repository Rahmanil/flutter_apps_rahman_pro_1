import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../models/content.dart';
import '../../state/app_scope.dart';
import '../../theme/app_theme.dart';
import '../../widgets/app_logo.dart';
import '../../widgets/common.dart';
import 'quiz_launcher.dart';

/// Level selection (GAME PAGE): a winding path through the 9 topics. It is
/// the Game tab ([embedded]) and can also be pushed as its own page.
class GameMapScreen extends StatefulWidget {
  const GameMapScreen({super.key, this.initialTopic, this.embedded = false});
  final int? initialTopic;

  /// Shown as a tab: no back button.
  final bool embedded;

  @override
  State<GameMapScreen> createState() => _GameMapScreenState();
}

class _GameMapScreenState extends State<GameMapScreen>
    with SingleTickerProviderStateMixin {
  late int _selected = widget.initialTopic ?? AppScope.read(context).currentTopic;
  late final AnimationController _pulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1600),
  )..repeat(reverse: true);
  late final ScrollController _scroll = ScrollController(
    initialScrollOffset: math.max(0, _PathMap.offsetFor(_selected)),
  );

  @override
  void dispose() {
    _scroll.dispose();
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final pct = (s.courseProgress * 100).round();
    final unlocked = s.isUnlocked(_selected);
    return Scaffold(
      body: PatternBackground(
        child: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 8, 16, 0),
                child: GlassPanel(
                  padding: const EdgeInsets.fromLTRB(8, 10, 14, 14),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          if (!widget.embedded)
                            IconButton(
                            tooltip: 'Back',
                            onPressed: () => Navigator.of(context).pop(),
                            icon: const Icon(Icons.arrow_back_ios_new_rounded,
                                color: AppColors.goldLight),
                          ),
                          if (widget.embedded) const SizedBox(width: 6),
                          const AppLogo(),
                          const SizedBox(width: 8),
                          const Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'ORIENTALISM QUEST',
                                  style: TextStyle(
                                    fontFamily: AppText.serif,
                                    color: AppColors.goldLight,
                                    fontWeight: FontWeight.w700,
                                    fontSize: 18,
                                  ),
                                ),
                                Text(
                                  'Orientalism Subject Education',
                                  style: TextStyle(color: AppColors.goldLight, fontSize: 12.5),
                                ),
                              ],
                            ),
                          ),
                          OutlinedButton.icon(
                            onPressed: () => _showGuide(context),
                            icon: const Icon(Icons.description_outlined, size: 18),
                            label: const Text('GUIDE'),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: AppColors.goldLight,
                              side: BorderSide(color: AppColors.goldLight.withValues(alpha: 0.6)),
                              shape: const StadiumBorder(),
                              padding: const EdgeInsets.symmetric(horizontal: 12),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Padding(
                        padding: const EdgeInsets.only(left: 8),
                        child: Row(
                          children: [
                            Expanded(
                              child: GoldProgressBar(
                                value: s.courseProgress,
                                height: 22,
                                label: '$pct% Completed',
                              ),
                            ),
                            const SizedBox(width: 8),
                            const Icon(Icons.star_rounded, color: Color(0xFFF2C75C), size: 26),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              Expanded(
                child: SingleChildScrollView(
                  controller: _scroll,
                  padding: const EdgeInsets.fromLTRB(10, 16, 10, 16),
                  child: _PathMap(
                    selected: _selected,
                    pulse: _pulse,
                    onTap: (u) => setState(() => _selected = u),
                  ),
                ),
              ),
              Padding(
                // As a tab, SafeArea already leaves room for the bottom bar.
                padding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
                child: GlassPanel(
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 250),
                    child: Column(
                      key: ValueKey(_selected),
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Level $_selected: ${topicById(_selected).short}',
                          style: const TextStyle(
                            color: AppColors.goldLight,
                            fontSize: 19,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          unlocked
                              ? topicById(_selected).blurb
                              : 'Locked: complete Level ${_selected - 1} first to unlock this level.',
                          style: TextStyle(
                            color: AppColors.goldLight.withValues(alpha: 0.9),
                            fontSize: 14.5,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Row(
                          children: [
                            Icon(Icons.quiz_outlined, size: 17,
                                color: AppColors.goldLight.withValues(alpha: 0.8)),
                            const SizedBox(width: 4),
                            Text(
                              '${topicById(_selected).unitLabel} · ${AppScope.contentOf(context).questionsForTopic(_selected).length} questions',
                              style: TextStyle(
                                color: AppColors.goldLight.withValues(alpha: 0.8),
                                fontSize: 13,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        TactileButton(
                          key: const ValueKey('enter-level'),
                          label: unlocked ? 'Enter' : 'Locked',
                          icon: unlocked ? Icons.play_arrow_rounded : Icons.lock_rounded,
                          onPressed: unlocked ? () => startTopicQuiz(context, _selected) : null,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showGuide(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.creamLight,
      showDragHandle: true,
      builder: (_) => const Padding(
        padding: EdgeInsets.fromLTRB(22, 0, 22, 28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('How to play', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
            SizedBox(height: 12),
            _GuideLine(Icons.route_rounded, 'Each level is one topic of the syllabus (9 in all). Finish a level with 60% or more to unlock the next.'),
            _GuideLine(Icons.favorite_rounded, 'You have 5 hearts. A wrong answer costs one; they refill over time or through a practice round.'),
            _GuideLine(Icons.timer_rounded, 'Pick Timed or Untimed before each level. In Timed mode, longer questions get more time, and running out of time counts as a wrong answer. Untimed mode lets you take as long as you need.'),
            _GuideLine(Icons.style_rounded, 'Kad Kuasa (Power Cards), one per question: 50:50 removes two wrong options, Second Chance lets you try again after a wrong pick without losing a heart, and Skip swaps in a fresh question.'),
            _GuideLine(Icons.star_rounded, 'Stars: 1 for passing, 2 for 80%+, 3 for a perfect score. Earn XP for every correct answer.'),
          ],
        ),
      ),
    );
  }
}

class _GuideLine extends StatelessWidget {
  const _GuideLine(this.icon, this.text);
  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, color: AppColors.goldDeep),
        const SizedBox(width: 10),
        Expanded(child: Text(text, style: const TextStyle(fontSize: 15, height: 1.35))),
      ],
    ),
  );
}

/// Lays out the level nodes on a winding path.
class _PathMap extends StatelessWidget {
  const _PathMap({
    required this.selected,
    required this.pulse,
    required this.onTap,
  });

  final int selected;
  final Animation<double> pulse;
  final ValueChanged<int> onTap;

  static const rowHeight = 104.0;
  static const top = 52.0;

  static double offsetFor(int unit) => top + (unit - 1) * rowHeight - 140;

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final current = s.currentTopic;
    return LayoutBuilder(
      builder: (context, c) {
        final w = c.maxWidth;
        final positions = [
          for (var i = 0; i < topicCount; i++)
            Offset(w / 2 + math.sin(i * 0.85) * w * 0.26, top + i * rowHeight),
        ];
        final height = top + (topicCount - 1) * rowHeight + 70;
        final cp = positions[current - 1];
        final mascotLeft = cp.dx < w / 2;
        return SizedBox(
          height: height,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Positioned.fill(
                child: CustomPaint(
                  painter: _PathPainter(
                    positions: positions,
                    doneUpTo: s.completedTopics,
                  ),
                ),
              ),
              // Mascot on the open side of the current level.
              Positioned(
                left: mascotLeft ? cp.dx + 50 : null,
                right: mascotLeft ? null : w - cp.dx + 50,
                top: cp.dy - 62,
                child: IgnorePointer(
                  child: Column(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(14),
                          boxShadow: const [BoxShadow(color: Color(0x22000000), blurRadius: 6)],
                        ),
                        child: const Text(
                          'Keep exploring! ✨',
                          style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                        ),
                      ),
                      const SizedBox(height: 2),
                      Image.asset('assets/images/mascot_wave.png', height: 84),
                    ],
                  ),
                ),
              ),
              for (var i = 0; i < topicCount; i++)
                Positioned(
                  left: positions[i].dx - 38,
                  top: positions[i].dy - 38,
                  child: _LevelNode(
                    unit: i + 1,
                    stars: s.progressOf(i + 1).stars,
                    unlocked: s.isUnlocked(i + 1),
                    isCurrent: i + 1 == current && !s.progressOf(i + 1).completed,
                    isSelected: i + 1 == selected,
                    pulse: pulse,
                    onTap: () => onTap(i + 1),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}

class _PathPainter extends CustomPainter {
  _PathPainter({required this.positions, required this.doneUpTo});
  final List<Offset> positions;
  final int doneUpTo;

  @override
  void paint(Canvas canvas, Size size) {
    for (var i = 0; i < positions.length - 1; i++) {
      final a = positions[i], b = positions[i + 1];
      final paint = Paint()
        ..color = i < doneUpTo ? const Color(0xFFA0683A) : const Color(0xFFD8C2A2)
        ..strokeWidth = 12
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round;
      final midY = (a.dy + b.dy) / 2;
      final path = Path()
        ..moveTo(a.dx, a.dy)
        ..cubicTo(a.dx, midY, b.dx, midY, b.dx, b.dy);
      canvas.drawPath(path, paint);
    }
  }

  @override
  bool shouldRepaint(_PathPainter old) =>
      old.doneUpTo != doneUpTo || old.positions != positions;
}

class _LevelNode extends StatelessWidget {
  const _LevelNode({
    required this.unit,
    required this.stars,
    required this.unlocked,
    required this.isCurrent,
    required this.isSelected,
    required this.pulse,
    required this.onTap,
  });

  final int unit;
  final int stars;
  final bool unlocked;
  final bool isCurrent;
  final bool isSelected;
  final Animation<double> pulse;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final done = stars > 0;
    final node = Container(
      width: 76,
      height: 76,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: unlocked
            ? const RadialGradient(
                colors: [Color(0xFF8B5A2E), Color(0xFF5A3417)],
                center: Alignment(-0.3, -0.4),
              )
            : const RadialGradient(colors: [Color(0xFFF3E6D0), Color(0xFFE6D3B5)]),
        border: Border.all(
          color: unlocked ? const Color(0xFFE2B865) : const Color(0xFFD2BB98),
          width: 5,
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.cocoa.withValues(alpha: 0.25),
            blurRadius: 8,
            offset: const Offset(0, 4),
          ),
          if (isSelected)
            const BoxShadow(color: Color(0xAAF2C75C), blurRadius: 16, spreadRadius: 3),
        ],
      ),
      alignment: Alignment.center,
      child: Text(
        '$unit',
        style: TextStyle(
          color: unlocked ? AppColors.goldLight : AppColors.inkSoft,
          fontSize: 28,
          fontWeight: FontWeight.w800,
        ),
      ),
    );

    return Semantics(
      button: true,
      label: 'Level $unit${unlocked ? '' : ', locked'}${done ? ', $stars stars' : ''}',
      child: Bouncy(
        onTap: onTap,
        child: SizedBox(
          width: 76,
          height: 76,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              if (isCurrent)
                AnimatedBuilder(
                  animation: pulse,
                  builder: (_, _) => Positioned(
                    left: -10,
                    top: -10,
                    child: Container(
                      width: 96,
                      height: 96,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: const Color(0xFFF7D27A).withValues(
                              alpha: 0.35 + 0.4 * pulse.value,
                            ),
                            blurRadius: 18 + 12 * pulse.value,
                            spreadRadius: 2 + 4 * pulse.value,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              node,
              if (done)
                Positioned(
                  top: -22,
                  left: 0,
                  right: 0,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      for (var i = 0; i < 3; i++)
                        Transform.translate(
                          offset: Offset(0, i == 1 ? -4 : 0),
                          child: Transform.rotate(
                            angle: (i - 1) * math.pi / 14,
                            child: Icon(
                              Icons.star_rounded,
                              size: 22,
                              color: i < stars ? const Color(0xFFF2B93B) : const Color(0xFFDCCBB0),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              if (done || !unlocked)
                Positioned(
                  right: -4,
                  bottom: -4,
                  child: Container(
                    width: 28,
                    height: 28,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: done ? const Color(0xFFE2B865) : const Color(0xFFCDB592),
                      border: Border.all(color: Colors.white, width: 2),
                    ),
                    child: Icon(
                      done ? Icons.check_rounded : Icons.lock_rounded,
                      size: 16,
                      color: done ? AppColors.ink : Colors.white,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
