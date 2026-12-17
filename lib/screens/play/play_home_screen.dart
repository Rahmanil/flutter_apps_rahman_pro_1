import 'package:material_ui/material_ui.dart';

import '../../models/content.dart';
import '../../state/app_scope.dart';
import '../../state/app_state.dart';
import '../../theme/app_theme.dart';
import '../../widgets/app_logo.dart';
import '../../widgets/common.dart';
import '../audio/audio_screen.dart';
import 'game_map_screen.dart';
import 'game_modes.dart';

/// "Play Game" tab: the home page (HOME PAGE). The unit-by-unit learning path
/// lives in [GameMapScreen], reached through the quest banner.
class PlayHomeScreen extends StatelessWidget {
  const PlayHomeScreen({super.key});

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
              const AppLogo(),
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
                ? 'Open Learning Path'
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
