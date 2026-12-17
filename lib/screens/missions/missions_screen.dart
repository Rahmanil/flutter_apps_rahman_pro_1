import 'package:material_ui/material_ui.dart';

import '../../state/app_scope.dart';
import '../../state/missions.dart';
import '../../theme/app_theme.dart';
import '../../widgets/common.dart';

/// "Mission" tab: daily and weekly quests with rewards.
class MissionsScreen extends StatelessWidget {
  const MissionsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final daily = missions.where((m) => m.period == MissionPeriod.daily).toList();
    final weekly = missions.where((m) => m.period == MissionPeriod.weekly).toList();
    final now = s.now;
    final midnight = DateTime(now.year, now.month, now.day + 1);
    final left = midnight.difference(now);
    final daysToMonday = 8 - now.weekday;

    return PatternBackground(
      child: SafeArea(
        bottom: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 110),
          children: [
            GlassPanel(
              child: Row(
                children: [
                  Image.asset('assets/images/streak_fire.png', height: 74),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Missions',
                          style: TextStyle(
                            fontFamily: AppText.serif,
                            color: AppColors.goldLight,
                            fontSize: 30,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        Text(
                          'Complete quests to earn XP and Power Cards',
                          style: TextStyle(color: AppColors.goldLight.withValues(alpha: 0.9), fontSize: 14),
                        ),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 8,
                          runSpacing: 6,
                          children: [
                            _Chip(Icons.local_fire_department_rounded, '${s.streak}-day streak'),
                            _Chip(Icons.bolt_rounded, '${s.xp} XP'),
                            _Chip(
                              Icons.style_rounded,
                              '${s.powerCards.values.fold<int>(0, (a, b) => a + b)} cards',
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            _Header(
              title: 'Daily Quests',
              trailing: 'Resets in ${left.inHours}h ${left.inMinutes % 60}m',
            ),
            for (final m in daily) _MissionCard(mission: m),
            const SizedBox(height: 14),
            _Header(
              title: 'Weekly Quests',
              trailing: 'Resets in $daysToMonday day${daysToMonday == 1 ? '' : 's'}',
            ),
            for (final m in weekly) _MissionCard(mission: m),
          ],
        ),
      ),
    );
  }
}

/// Opens the missions as a small pop-up card in the bottom-right corner,
/// just above the Mission box and the bottom bar.
Future<void> showMissionsPopup(BuildContext context) {
  return showGeneralDialog<void>(
    context: context,
    barrierDismissible: true,
    barrierLabel: 'Close missions',
    barrierColor: Colors.black.withValues(alpha: 0.25),
    transitionDuration: const Duration(milliseconds: 260),
    pageBuilder: (dialog, _, _) => const _MissionsPopup(),
    transitionBuilder: (_, anim, _, child) {
      final curved = CurvedAnimation(parent: anim, curve: Curves.easeOutBack, reverseCurve: Curves.easeIn);
      return FadeTransition(
        opacity: anim,
        child: ScaleTransition(
          scale: Tween(begin: 0.6, end: 1.0).animate(curved),
          alignment: Alignment.bottomRight,
          child: child,
        ),
      );
    },
  );
}

class _MissionsPopup extends StatelessWidget {
  const _MissionsPopup();

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final size = MediaQuery.sizeOf(context);
    final bottom = MediaQuery.paddingOf(context).bottom;
    final now = s.now;
    final left = DateTime(now.year, now.month, now.day + 1).difference(now);
    final daysToMonday = 8 - now.weekday;
    return SafeArea(
      child: Align(
        alignment: Alignment.bottomRight,
        child: Padding(
          padding: EdgeInsets.fromLTRB(14, 14, 14, 160 + bottom),
          child: Material(
            color: AppColors.cream,
            elevation: 12,
            shadowColor: Colors.black54,
            borderRadius: BorderRadius.circular(24),
            clipBehavior: Clip.antiAlias,
            child: ConstrainedBox(
              constraints: BoxConstraints(
                maxWidth: 380,
                maxHeight: size.height * 0.62,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Container(
                    padding: const EdgeInsets.fromLTRB(14, 12, 6, 12),
                    color: AppColors.cocoaLight,
                    child: Row(
                      children: [
                        Image.asset('assets/images/streak_fire.png', height: 40),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Missions',
                                style: TextStyle(
                                  fontFamily: AppText.serif,
                                  color: AppColors.goldLight,
                                  fontSize: 22,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              Text(
                                '${s.streak}-day streak · ${s.xp} XP',
                                style: TextStyle(color: AppColors.goldLight.withValues(alpha: 0.85), fontSize: 12.5),
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          tooltip: 'Close',
                          onPressed: () => Navigator.of(context).pop(),
                          icon: const Icon(Icons.close_rounded, color: AppColors.goldLight),
                        ),
                      ],
                    ),
                  ),
                  Flexible(
                    child: ListView(
                      shrinkWrap: true,
                      padding: const EdgeInsets.fromLTRB(12, 12, 12, 4),
                      children: [
                        _Header(title: 'Daily', trailing: 'Resets in ${left.inHours}h ${left.inMinutes % 60}m'),
                        for (final m in missions.where((m) => m.period == MissionPeriod.daily))
                          _MissionCard(mission: m),
                        const SizedBox(height: 6),
                        _Header(
                          title: 'Weekly',
                          trailing: 'Resets in $daysToMonday day${daysToMonday == 1 ? '' : 's'}',
                        ),
                        for (final m in missions.where((m) => m.period == MissionPeriod.weekly))
                          _MissionCard(mission: m),
                      ],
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
}

class _Chip extends StatelessWidget {
  const _Chip(this.icon, this.text);
  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
    decoration: BoxDecoration(
      color: Colors.white.withValues(alpha: 0.18),
      borderRadius: BorderRadius.circular(14),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 16, color: AppColors.goldLight),
        const SizedBox(width: 4),
        Text(text, style: const TextStyle(color: AppColors.goldLight, fontWeight: FontWeight.w700, fontSize: 13)),
      ],
    ),
  );
}

class _Header extends StatelessWidget {
  const _Header({required this.title, required this.trailing});
  final String title;
  final String trailing;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(4, 0, 4, 10),
    child: Row(
      children: [
        Text(title, style: const TextStyle(fontSize: 21, fontWeight: FontWeight.w800)),
        const SizedBox(width: 10),
        Expanded(
          child: Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              const Icon(Icons.schedule_rounded, size: 16, color: AppColors.inkSoft),
              const SizedBox(width: 4),
              Flexible(
                child: Text(
                  trailing,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: AppColors.inkSoft, fontSize: 13),
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

class _MissionCard extends StatelessWidget {
  const _MissionCard({required this.mission});
  final Mission mission;

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final cur = mission.current(s);
    final done = mission.done(s);
    final key = mission.keyFor(s);
    final claimed = s.isClaimed(key);
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: CreamCard(
        glow: done && !claimed,
        padding: const EdgeInsets.all(14),
        child: Row(
          children: [
            Container(
              width: 52,
              height: 52,
              decoration: BoxDecoration(
                color: done ? AppColors.correctLight : AppColors.parchment,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Icon(
                claimed ? Icons.verified_rounded : mission.icon,
                color: done ? AppColors.correct : AppColors.goldDeep,
                size: 30,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    mission.title,
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      decoration: claimed ? TextDecoration.lineThrough : null,
                      decorationColor: AppColors.inkSoft,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      Expanded(
                        child: GoldProgressBar(
                          value: cur / mission.target,
                          height: 12,
                          track: AppColors.line,
                          color: done ? AppColors.correct : null,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        '$cur/${mission.target}',
                        style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Wrap(
                    crossAxisAlignment: WrapCrossAlignment.center,
                    runSpacing: 2,
                    children: [
                      const Icon(Icons.bolt_rounded, size: 16, color: AppColors.goldDeep),
                      Text(
                        '+${mission.xp} XP',
                        style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700),
                      ),
                      if (mission.card != null) ...[
                        const SizedBox(width: 10),
                        Image.asset('assets/images/power_card.png', height: 16),
                        const SizedBox(width: 3),
                        Text(
                          mission.card!.label,
                          style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700),
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(width: 10),
            SizedBox(
              width: 92,
              child: claimed
                  ? const Column(
                      children: [
                        Icon(Icons.check_circle_rounded, color: AppColors.correct, size: 30),
                        Text('Claimed', style: TextStyle(color: AppColors.correct, fontWeight: FontWeight.w800)),
                      ],
                    )
                  : TactileButton(
                      label: 'Claim',
                      height: 42,
                      fontSize: 15,
                      style: done ? TactileStyle.green : TactileStyle.cream,
                      onPressed: done
                          ? () {
                              s.claim(key, xpReward: mission.xp, card: mission.card);
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    'Reward claimed: +${mission.xp} XP${mission.card != null ? ' and a ${mission.card!.label} card' : ''}!',
                                  ),
                                ),
                              );
                            }
                          : null,
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
