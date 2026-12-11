import 'package:material_ui/material_ui.dart';

import '../../models/content.dart';
import '../../state/app_scope.dart';
import '../../state/app_state.dart';
import '../../theme/app_theme.dart';
import '../../widgets/common.dart';
import '../audio/audio_screen.dart';
import 'game_map_screen.dart';
import 'game_modes.dart';
import 'quiz_launcher.dart';

/// "Play Game" tab: the slideable home page (HOME PAGE + learning path).
class PlayHomeScreen extends StatefulWidget {
  const PlayHomeScreen({super.key});

  @override
  State<PlayHomeScreen> createState() => _PlayHomeScreenState();
}

class _PlayHomeScreenState extends State<PlayHomeScreen> {
  late final PageController _pages = PageController(
    viewportFraction: 0.84,
    initialPage: AppScope.read(context).currentUnit - 1,
  );
  late int _page = AppScope.read(context).currentUnit - 1;

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    return PatternBackground(
      child: SafeArea(
        bottom: false,
        child: ListView(
          padding: const EdgeInsets.only(bottom: 110),
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 14, 18, 0),
              child: _Header(state: s),
            ),
            const SizedBox(height: 18),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 18),
              child: _QuestBanner(state: s),
            ),
            const SizedBox(height: 18),
            _sectionTitle('Learning Path', 'Swipe through Units 1–15'),
            SizedBox(
              height: 262,
              child: PageView.builder(
                controller: _pages,
                itemCount: 15,
                onPageChanged: (i) => setState(() => _page = i),
                itemBuilder: (context, i) => AnimatedBuilder(
                  animation: _pages,
                  builder: (context, child) {
                    var delta = 0.0;
                    if (_pages.position.haveDimensions) {
                      delta = (_pages.page! - i).abs().clamp(0.0, 1.0);
                    } else {
                      delta = i == _page ? 0 : 1;
                    }
                    return Transform.scale(scale: 1 - delta * 0.07, child: child);
                  },
                  child: _UnitCard(unit: i + 1),
                ),
              ),
            ),
            const SizedBox(height: 8),
            _Dots(count: 15, index: _page),
            const SizedBox(height: 18),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 18),
              child: _DailyVoiceCard(state: s),
            ),
            const SizedBox(height: 18),
            _sectionTitle('Practice Games', 'Earn Power Cards (Kad Kuasa)'),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 18),
              child: GridView.count(
                crossAxisCount: 2,
                mainAxisSpacing: 12,
                crossAxisSpacing: 12,
                childAspectRatio: 1.12,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                children: [
                  for (final m in GameMode.values) _ModeCard(mode: m),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _sectionTitle(String title, String sub) => Padding(
    padding: const EdgeInsets.fromLTRB(22, 0, 22, 10),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Text(
          title,
          style: const TextStyle(fontSize: 21, fontWeight: FontWeight.w800),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            sub,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(color: AppColors.inkSoft, fontSize: 13.5),
          ),
        ),
      ],
    ),
  );
}

class _Header extends StatelessWidget {
  const _Header({required this.state});
  final AppState state;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        CharacterAvatar(
          asset: state.character!.avatar,
          size: 62,
          ring: state.rankProgress,
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Welcome, ${state.name}!',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800),
              ),
              Text(
                'Orientalism ${state.rank}',
                style: const TextStyle(color: AppColors.inkSoft, fontSize: 15),
              ),
              const SizedBox(height: 6),
              const TopStatsBar(),
            ],
          ),
        ),
      ],
    );
  }
}

/// "ORIENTALISM QUEST" banner with overall progress and Continue button.
class _QuestBanner extends StatelessWidget {
  const _QuestBanner({required this.state});
  final AppState state;

  @override
  Widget build(BuildContext context) {
    final pct = (state.courseProgress * 100).round();
    return GlassPanel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Image.asset('assets/images/logo.png', height: 64),
              const SizedBox(width: 12),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'ORIENTALISM\nQUEST',
                      style: TextStyle(
                        fontFamily: AppText.serif,
                        color: AppColors.goldLight,
                        fontWeight: FontWeight.w700,
                        fontSize: 23,
                        height: 1.05,
                      ),
                    ),
                    SizedBox(height: 4),
                    Text(
                      'Orientalism Subject Education',
                      style: TextStyle(color: AppColors.goldLight, fontSize: 13.5),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: GoldProgressBar(
                  value: state.courseProgress,
                  height: 24,
                  label: '$pct% Completed',
                ),
              ),
              const SizedBox(width: 8),
              const Icon(Icons.star_rounded, color: Color(0xFFF2C75C), size: 28),
            ],
          ),
          const SizedBox(height: 14),
          TactileButton(
            label: state.completedUnits == 15
                ? 'Open Quest Map'
                : 'Continue: Unit ${state.currentUnit}',
            icon: Icons.play_arrow_rounded,
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => GameMapScreen(initialUnit: state.currentUnit),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _UnitCard extends StatelessWidget {
  const _UnitCard({required this.unit});
  final int unit;

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final p = s.progressOf(unit);
    final unlocked = s.isUnlocked(unit);
    final count = AppScope.contentOf(context).questionsForUnit(unit).length;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
      child: CreamCard(
        glow: unlocked && !p.completed,
        padding: const EdgeInsets.fromLTRB(18, 16, 18, 14),
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => GameMapScreen(initialUnit: unit)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                  decoration: BoxDecoration(
                    color: unlocked ? AppColors.cocoaLight : AppColors.line,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    'UNIT $unit',
                    style: TextStyle(
                      color: unlocked ? AppColors.goldLight : AppColors.inkSoft,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.8,
                    ),
                  ),
                ),
                const Spacer(),
                if (!unlocked)
                  const Icon(Icons.lock_rounded, color: AppColors.inkSoft)
                else
                  _Stars(stars: p.stars),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              unitTopics[unit]!,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 19,
                fontWeight: FontWeight.w800,
                height: 1.2,
              ),
            ),
            const SizedBox(height: 6),
            Expanded(
              child: Text(
                unitBlurbs[unit]!,
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(color: AppColors.inkSoft, fontSize: 14, height: 1.3),
              ),
            ),
            Row(
              children: [
                Icon(Icons.quiz_outlined, size: 17, color: AppColors.inkSoft.withValues(alpha: 0.9)),
                const SizedBox(width: 4),
                Expanded(
                  child: Text(
                    '$count questions',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: AppColors.inkSoft, fontSize: 13),
                  ),
                ),
                const SizedBox(width: 6),
                SizedBox(
                  width: 120,
                  child: TactileButton(
                    label: !unlocked ? 'Locked' : (p.completed ? 'Replay' : 'Start'),
                    icon: !unlocked
                        ? Icons.lock_outline_rounded
                        : Icons.play_arrow_rounded,
                    style: unlocked ? TactileStyle.gold : TactileStyle.cream,
                    height: 42,
                    fontSize: 15.5,
                    onPressed: unlocked
                        ? () => startUnitQuiz(context, unit)
                        : () => ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text('Complete Unit ${unit - 1} to unlock Unit $unit.')),
                          ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _Stars extends StatelessWidget {
  const _Stars({required this.stars});
  final int stars;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      for (var i = 0; i < 3; i++)
        Icon(
          Icons.star_rounded,
          size: 24,
          color: i < stars ? const Color(0xFFF2B93B) : AppColors.line,
        ),
    ],
  );
}

class _Dots extends StatelessWidget {
  const _Dots({required this.count, required this.index});
  final int count;
  final int index;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisAlignment: MainAxisAlignment.center,
    children: [
      for (var i = 0; i < count; i++)
        AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          margin: const EdgeInsets.symmetric(horizontal: 2.5),
          width: i == index ? 18 : 6,
          height: 6,
          decoration: BoxDecoration(
            color: i == index ? AppColors.goldDeep : AppColors.line,
            borderRadius: BorderRadius.circular(3),
          ),
        ),
    ],
  );
}

/// "Daily Voice Mission": a random unit's voice note each day; listening to
/// the end earns a Power Card.
class _DailyVoiceCard extends StatelessWidget {
  const _DailyVoiceCard({required this.state});
  final AppState state;

  static int unitOfTheDay(AppState s) {
    final d = s.now;
    final seed = d.year * 400 + d.month * 31 + d.day;
    return seed % 15 + 1;
  }

  @override
  Widget build(BuildContext context) {
    final unit = unitOfTheDay(state);
    final key = 'dailyVoice@${state.todayKey}';
    final earned = state.isClaimed(key);
    return CreamCard(
      padding: const EdgeInsets.all(14),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(Icons.mic_rounded, color: AppColors.inkSoft, size: 30),
                    const SizedBox(width: 6),
                    const Flexible(
                      child: Text(
                        'Daily Voice Mission',
                        style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: AppColors.goldLight,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Text(
                        'Random Topic',
                        style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  'Topic: Unit $unit · ${unitTopics[unit]}',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 14, height: 1.25),
                ),
                Text(
                  earned
                      ? 'Power Card earned today ✓'
                      : 'Listen to the end to get a Power Card!',
                  style: const TextStyle(color: AppColors.inkSoft, fontSize: 13),
                ),
                const SizedBox(height: 10),
                SizedBox(
                  width: 120,
                  child: TactileButton(
                    label: 'Play',
                    icon: Icons.play_arrow_rounded,
                    height: 40,
                    fontSize: 15,
                    radius: 20,
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => AudioScreen(unit: unit, dailyMission: true),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Container(
            width: 92,
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: AppColors.parchment,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(
              children: [
                Image.asset('assets/images/power_card.png', height: 66),
                const SizedBox(height: 4),
                const Text(
                  'Dapat Kad Kuasa',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ModeCard extends StatelessWidget {
  const _ModeCard({required this.mode});
  final GameMode mode;

  @override
  Widget build(BuildContext context) {
    return CreamCard(
      padding: const EdgeInsets.all(12),
      onTap: () => startGameMode(context, mode),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Image.asset(mode.icon, height: 52),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  mode.title,
                  maxLines: 2,
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                    height: 1.1,
                  ),
                ),
              ),
            ],
          ),
          const Spacer(),
          Text(
            mode.subtitle,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(color: AppColors.inkSoft, fontSize: 12.5),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                decoration: BoxDecoration(
                  color: AppColors.parchment,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Image.asset('assets/images/power_card.png', height: 16),
                    const SizedBox(width: 3),
                    const Text('Power Card', style: TextStyle(fontSize: 11)),
                  ],
                ),
              ),
              const Spacer(),
              const Text(
                'Play',
                style: TextStyle(
                  fontWeight: FontWeight.w800,
                  color: AppColors.goldDeep,
                  fontSize: 16,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
