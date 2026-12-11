import 'package:material_ui/material_ui.dart';

import '../../models/content.dart';
import '../../state/app_scope.dart';
import '../../state/app_state.dart';
import '../../theme/app_theme.dart';
import '../../widgets/common.dart';
import '../../widgets/confetti.dart';
import 'quiz_launcher.dart';

/// Level completion summary: XP earned, accuracy, stars and next unlock.
class LevelCompleteScreen extends StatefulWidget {
  const LevelCompleteScreen({
    super.key,
    required this.result,
    required this.outOfHearts,
    required this.practice,
    required this.title,
    this.bonusCard,
  });

  final SessionResult result;
  final bool outOfHearts;
  final bool practice;
  final String title;
  final PowerCard? bonusCard;

  @override
  State<LevelCompleteScreen> createState() => _LevelCompleteScreenState();
}

class _LevelCompleteScreenState extends State<LevelCompleteScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _confetti = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2200),
  );

  @override
  void initState() {
    super.initState();
    if (widget.result.passed || (widget.practice && widget.result.accuracy >= 0.6)) {
      _confetti.forward();
    }
  }

  @override
  void dispose() {
    _confetti.dispose();
    super.dispose();
  }

  String get _headline {
    final r = widget.result;
    if (widget.outOfHearts) return 'Out of Hearts!';
    if (widget.practice) return r.accuracy >= 0.6 ? 'Practice Complete!' : 'Keep Practising!';
    if (!r.passed) return 'Almost There!';
    if (r.stars == 3) return 'Perfect Score!';
    return 'Level Complete!';
  }

  @override
  Widget build(BuildContext context) {
    final r = widget.result;
    final pct = (r.accuracy * 100).round();
    final s = AppScope.of(context);
    return Scaffold(
      body: PatternBackground(
        child: Stack(
          children: [
            SafeArea(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(22, 24, 22, 24),
                child: Column(
                  children: [
                    TweenAnimationBuilder<double>(
                      tween: Tween(begin: 0.4, end: 1),
                      duration: const Duration(milliseconds: 700),
                      curve: Curves.elasticOut,
                      builder: (_, v, child) => Transform.scale(scale: v, child: child),
                      child: Image.asset(
                        r.passed || widget.practice
                            ? 'assets/images/mascot_wave.png'
                            : 'assets/images/mascot_pencil.png',
                        height: 150,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      _headline,
                      textAlign: TextAlign.center,
                      style: const TextStyle(fontSize: 30, fontWeight: FontWeight.w800),
                    ),
                    Text(
                      r.unit == null ? widget.title : 'Unit ${r.unit}: ${unitTopics[r.unit]}',
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: AppColors.inkSoft, fontSize: 15.5),
                    ),
                    if (!widget.practice && r.unit != null) ...[
                      const SizedBox(height: 14),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          for (var i = 0; i < 3; i++)
                            TweenAnimationBuilder<double>(
                              tween: Tween(begin: 0, end: 1),
                              duration: Duration(milliseconds: 500 + i * 250),
                              curve: Curves.easeOutBack,
                              builder: (_, v, child) => Transform.scale(scale: v, child: child),
                              child: Icon(
                                Icons.star_rounded,
                                size: i == 1 ? 64 : 52,
                                color: i < r.stars ? const Color(0xFFF2B93B) : AppColors.line,
                              ),
                            ),
                        ],
                      ),
                    ],
                    const SizedBox(height: 18),
                    Row(
                      children: [
                        _StatBox(
                          label: 'XP Earned',
                          value: '+${r.xpEarned}',
                          icon: Icons.bolt_rounded,
                          color: AppColors.goldDeep,
                        ),
                        const SizedBox(width: 10),
                        _StatBox(
                          label: 'Accuracy',
                          value: '$pct%',
                          icon: Icons.track_changes_rounded,
                          color: pct >= 80 ? AppColors.correct : (pct >= 60 ? AppColors.goldDeep : AppColors.wrong),
                        ),
                        const SizedBox(width: 10),
                        _StatBox(
                          label: 'Correct',
                          value: '${r.correct}/${r.total}',
                          icon: Icons.check_circle_rounded,
                          color: AppColors.correct,
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    if (r.unlockedUnit != null)
                      _Banner(
                        icon: Icons.lock_open_rounded,
                        color: AppColors.correct,
                        text: 'Unit ${r.unlockedUnit} unlocked: ${unitTopics[r.unlockedUnit]}',
                      ),
                    if (!r.passed && !widget.practice && r.unit != null)
                      _Banner(
                        icon: Icons.info_outline_rounded,
                        color: AppColors.goldDeep,
                        text: widget.outOfHearts
                            ? 'You ran out of hearts. Practise to earn one back, or review the notes and try again.'
                            : 'Score 60% or more to complete this unit. Review the notes and try again!',
                      ),
                    if (widget.practice)
                      const _Banner(
                        icon: Icons.favorite_rounded,
                        color: AppColors.heart,
                        text: 'Practice complete: +1 heart restored.',
                      ),
                    if (widget.bonusCard != null)
                      _Banner(
                        icon: Icons.style_rounded,
                        color: AppColors.goldDeep,
                        text: 'Power Card earned: ${_cardName(widget.bonusCard!)}!',
                      ),
                    for (final b in r.newBadges)
                      _Banner(
                        icon: Icons.military_tech_rounded,
                        color: const Color(0xFF8A5CC9),
                        text: 'New badge: $b',
                      ),
                    const SizedBox(height: 10),
                    Wrap(
                      alignment: WrapAlignment.center,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      runSpacing: 4,
                      children: [
                        const Icon(Icons.local_fire_department_rounded, color: AppColors.flame),
                        Text(
                          ' ${s.streak}-day streak',
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                        const SizedBox(width: 16),
                        const Icon(Icons.favorite_rounded, color: AppColors.heart),
                        Text(' ${s.hearts} hearts', style: const TextStyle(fontWeight: FontWeight.w700)),
                      ],
                    ),
                    const SizedBox(height: 22),
                    if (r.unlockedUnit != null && s.hearts > 0) ...[
                      TactileButton(
                        label: 'Start Unit ${r.unlockedUnit}',
                        icon: Icons.play_arrow_rounded,
                        style: TactileStyle.green,
                        onPressed: () {
                          startUnitQuiz(context, r.unlockedUnit!, replace: true);
                        },
                      ),
                      const SizedBox(height: 10),
                    ] else if (r.unit != null && !r.passed && s.hearts > 0) ...[
                      TactileButton(
                        label: 'Try Again',
                        icon: Icons.replay_rounded,
                        onPressed: () {
                          startUnitQuiz(context, r.unit!, replace: true);
                        },
                      ),
                      const SizedBox(height: 10),
                    ] else if (s.hearts == 0) ...[
                      TactileButton(
                        label: 'Practice to Restore a Heart',
                        icon: Icons.fitness_center_rounded,
                        style: TactileStyle.green,
                        onPressed: () {
                          startPractice(context, replace: true);
                        },
                      ),
                      const SizedBox(height: 10),
                    ],
                    TactileButton(
                      key: const ValueKey('done'),
                      label: 'Continue',
                      style: TactileStyle.cream,
                      onPressed: () => Navigator.of(context).pop(),
                    ),
                  ],
                ),
              ),
            ),
            Positioned.fill(child: IgnorePointer(child: ConfettiOverlay(animation: _confetti, count: 110))),
          ],
        ),
      ),
    );
  }
}

String _cardName(PowerCard c) => switch (c) {
  PowerCard.fiftyFifty => '50:50',
  PowerCard.extraTime => '+10s Time',
  PowerCard.hint => 'Hint',
};

class _StatBox extends StatelessWidget {
  const _StatBox({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
  });

  final String label;
  final String value;
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) => Expanded(
    child: CreamCard(
      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 6),
      child: Column(
        children: [
          Icon(icon, color: color, size: 28),
          const SizedBox(height: 4),
          FittedBox(
            child: Text(
              value,
              style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800, color: color),
            ),
          ),
          Text(label, style: const TextStyle(color: AppColors.inkSoft, fontSize: 12.5)),
        ],
      ),
    ),
  );
}

class _Banner extends StatelessWidget {
  const _Banner({required this.icon, required this.color, required this.text});
  final IconData icon;
  final Color color;
  final String text;

  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.only(bottom: 10),
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      color: color.withValues(alpha: 0.1),
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: color.withValues(alpha: 0.4)),
    ),
    child: Row(
      children: [
        Icon(icon, color: color),
        const SizedBox(width: 10),
        Expanded(child: Text(text, style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w600))),
      ],
    ),
  );
}
