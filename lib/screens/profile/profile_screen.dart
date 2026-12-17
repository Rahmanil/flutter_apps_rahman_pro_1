import 'package:material_ui/material_ui.dart';

import '../../models/content.dart';
import '../../state/app_scope.dart';
import '../../state/app_state.dart';
import '../../theme/app_theme.dart';
import '../../widgets/common.dart';
import '../character/character_select_screen.dart';
import '../notes/topic_notes_screen.dart';

/// "Profile" tab (PROFILE PAGE): avatar, stats, streak, badges, settings.
class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  static const _months = [
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
  ];

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final ch = s.character!;
    final accuracy = s.totalAnswered == 0 ? 0 : (s.totalCorrect * 100 / s.totalAnswered).round();
    final cards = s.powerCards.values.fold<int>(0, (a, b) => a + b);

    return PatternBackground(
      child: SafeArea(
        bottom: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 110),
          children: [
            Row(
              children: [
                const SizedBox(width: 48),
                const Expanded(
                  child: Text(
                    'My Profile',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 28, fontWeight: FontWeight.w800),
                  ),
                ),
                IconButton(
                  tooltip: 'Settings',
                  icon: const Icon(Icons.settings_rounded, color: AppColors.ink, size: 28),
                  onPressed: () => _settings(context),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Center(
              child: Semantics(
                button: true,
                label: 'Change character',
                child: Bouncy(
                  onTap: () => _changeCharacter(context),
                  child: Stack(
                    children: [
                      CharacterAvatar(asset: ch.avatar, size: 128, ring: s.rankProgress),
                      Positioned(
                        right: 8,
                        bottom: 8,
                        child: Container(
                          padding: const EdgeInsets.all(6),
                          decoration: BoxDecoration(
                            color: AppColors.cocoaLight,
                            shape: BoxShape.circle,
                            border: Border.all(color: Colors.white, width: 2),
                          ),
                          child: const Icon(Icons.swap_horiz_rounded, color: AppColors.goldLight, size: 18),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 10),
            Text(
              s.name,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 30, fontWeight: FontWeight.w800),
            ),
            Text(
              'Orientalism ${s.rank} · playing as ${ch.name}',
              textAlign: TextAlign.center,
              style: const TextStyle(color: AppColors.inkSoft, fontSize: 15.5),
            ),
            const SizedBox(height: 16),
            CreamCard(
              padding: const EdgeInsets.symmetric(vertical: 14),
              child: IntrinsicHeight(
                child: Row(
                  children: [
                    _Stat('Joined', '${_months[s.joinedAt.month - 1]} ${s.joinedAt.year}'),
                    const VerticalDivider(color: AppColors.line, width: 1),
                    _Stat('Progress', '${(s.courseProgress * 100).round()}%'),
                    const VerticalDivider(color: AppColors.line, width: 1),
                    _Stat('Rank', s.rank),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            CreamCard(
              glow: s.streak > 0,
              padding: const EdgeInsets.all(14),
              child: Row(
                children: [
                  Image.asset('assets/images/streak_fire.png', height: 78),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          s.streak == 0 ? 'Start a streak today!' : '${s.streak} Day Streak!',
                          style: const TextStyle(fontSize: 23, fontWeight: FontWeight.w800),
                        ),
                        const SizedBox(height: 8),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            for (var i = 0; i < 7; i++)
                              _DayDot(
                                letter: 'MTWTFSS'[i],
                                active: s.weekActivity[i],
                                today: i == s.now.weekday - 1,
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                _Tile(Icons.bolt_rounded, '${s.xp}', 'Total XP', AppColors.goldDeep),
                const SizedBox(width: 8),
                _Tile(Icons.flag_rounded, '${s.completedTopics}/$topicCount', 'Topics', AppColors.correct),
                const SizedBox(width: 8),
                _Tile(Icons.track_changes_rounded, '$accuracy%', 'Accuracy', const Color(0xFF3B78B5)),
                const SizedBox(width: 8),
                _Tile(Icons.style_rounded, '$cards', 'Cards', const Color(0xFF8A5CC9)),
              ],
            ),
            const SizedBox(height: 18),
            Row(
              children: [
                const Text('Badges', style: TextStyle(fontSize: 21, fontWeight: FontWeight.w800)),
                const Spacer(),
                Text(
                  '${s.badges.length}/${AppState.badgeInfo.length} unlocked',
                  style: const TextStyle(color: AppColors.inkSoft),
                ),
              ],
            ),
            const SizedBox(height: 10),
            GridView.count(
              crossAxisCount: 5,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              mainAxisSpacing: 8,
              crossAxisSpacing: 8,
              childAspectRatio: 0.72,
              children: [
                for (final e in AppState.badgeInfo.entries)
                  _Badge(
                    id: e.key,
                    name: e.value.$1,
                    description: e.value.$2,
                    earned: s.badges.contains(e.key),
                  ),
              ],
            ),
            const SizedBox(height: 18),
            _MenuTile(Icons.badge_outlined, 'Personal Info', () => _personalInfo(context)),
            _MenuTile(Icons.sports_esports_outlined, 'Game Progress', () => _gameProgress(context)),
            _MenuTile(Icons.menu_book_outlined, 'Saved Notes', () => _savedNotes(context)),
            _MenuTile(Icons.face_retouching_natural_rounded, 'Change Character', () => _changeCharacter(context)),
            _MenuTile(Icons.settings_outlined, 'Settings', () => _settings(context)),
            _MenuTile(Icons.logout_rounded, 'Logout', () => _logout(context)),
          ],
        ),
      ),
    );
  }

  void _changeCharacter(BuildContext context) => Navigator.of(context).push(
    MaterialPageRoute(builder: (_) => const CharacterSelectScreen(changing: true)),
  );

  Future<void> _personalInfo(BuildContext context) async {
    final s = AppScope.read(context);
    final name = await showDialog<String>(
      context: context,
      builder: (_) => _PersonalInfoDialog(name: s.name, email: s.email),
    );
    if (name != null && name.trim().isNotEmpty) s.rename(name);
  }

  void _gameProgress(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.creamLight,
      showDragHandle: true,
      builder: (_) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.75,
        builder: (context, scroll) {
          final s = AppScope.of(context);
          return ListView(
            controller: scroll,
            padding: const EdgeInsets.fromLTRB(18, 0, 18, 24),
            children: [
              const Text('Game Progress', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
              const SizedBox(height: 10),
              for (var u = 1; u <= topicCount; u++)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: CircleAvatar(
                    backgroundColor: s.isUnlocked(u) ? AppColors.cocoaLight : AppColors.line,
                    child: s.isUnlocked(u)
                        ? Text('$u', style: const TextStyle(color: AppColors.goldLight, fontWeight: FontWeight.w800))
                        : const Icon(Icons.lock_rounded, color: AppColors.inkSoft, size: 18),
                  ),
                  title: Text(topicById(u).short, style: const TextStyle(fontWeight: FontWeight.w700)),
                  subtitle: Text(
                    s.progressOf(u).attempts == 0
                        ? 'Not played yet'
                        : 'Best ${(s.progressOf(u).bestAccuracy * 100).round()}% · ${s.progressOf(u).attempts} attempt${s.progressOf(u).attempts == 1 ? '' : 's'}',
                  ),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      for (var i = 0; i < 3; i++)
                        Icon(
                          Icons.star_rounded,
                          size: 20,
                          color: i < s.progressOf(u).stars ? const Color(0xFFF2B93B) : AppColors.line,
                        ),
                    ],
                  ),
                ),
            ],
          );
        },
      ),
    );
  }

  void _savedNotes(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.creamLight,
      showDragHandle: true,
      builder: (sheet) {
        final s = AppScope.of(sheet);
        final saved = s.bookmarks.toList()..sort();
        return Padding(
          padding: const EdgeInsets.fromLTRB(18, 0, 18, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Saved Notes', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
              const SizedBox(height: 8),
              if (saved.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 20),
                  child: Text(
                    'Bookmark a topic in the Notes tab to find it here.',
                    style: TextStyle(color: AppColors.inkSoft),
                  ),
                ),
              for (final u in saved)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.bookmark_rounded, color: AppColors.goldDeep),
                  title: Text('Topic $u: ${topicById(u).short}'),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () {
                    Navigator.of(sheet).pop();
                    Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => TopicNotesScreen(topic: u)),
                    );
                  },
                ),
            ],
          ),
        );
      },
    );
  }

  void _settings(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.creamLight,
      showDragHandle: true,
      builder: (sheet) {
        final s = AppScope.of(sheet);
        return Padding(
          padding: const EdgeInsets.fromLTRB(18, 0, 18, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Settings', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                value: s.soundOn,
                onChanged: s.setSound,
                activeThumbColor: AppColors.cocoaLight,
                title: const Text('Sound effects'),
                subtitle: const Text('Click sounds when answering'),
              ),
              const Text('Narration speed', style: TextStyle(fontWeight: FontWeight.w700)),
              Slider(
                value: s.narrationRate,
                min: 0.3,
                max: 0.7,
                divisions: 4,
                label: '${(s.narrationRate / 0.5).toStringAsFixed(2)}×',
                activeColor: AppColors.cocoaLight,
                onChanged: (v) {
                  s.setNarrationRate(v);
                  AppScope.narratorOf(sheet).setRate(v);
                },
              ),
              const SizedBox(height: 8),
              TactileButton(
                label: 'Reset Progress',
                icon: Icons.restart_alt_rounded,
                style: TactileStyle.red,
                onPressed: () async {
                  final ok = await showDialog<bool>(
                    context: sheet,
                    builder: (d) => AlertDialog(
                      backgroundColor: AppColors.creamLight,
                      title: const Text('Reset all progress?'),
                      content: const Text(
                        'This clears your XP, streak, topic stars, missions, badges and bookmarks. Your account, character and posts are kept. This can’t be undone.',
                      ),
                      actions: [
                        TextButton(onPressed: () => Navigator.of(d).pop(false), child: const Text('Cancel')),
                        TextButton(
                          onPressed: () => Navigator.of(d).pop(true),
                          child: const Text('Reset', style: TextStyle(color: AppColors.wrong)),
                        ),
                      ],
                    ),
                  );
                  if (ok == true) {
                    s.resetProgress();
                    if (sheet.mounted) Navigator.of(sheet).pop();
                  }
                },
              ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _logout(BuildContext context) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (d) => AlertDialog(
        backgroundColor: AppColors.creamLight,
        title: const Text('Log out?'),
        content: const Text('Your progress stays saved on this device for next time.'),
        actions: [
          TextButton(onPressed: () => Navigator.of(d).pop(false), child: const Text('Cancel')),
          TextButton(onPressed: () => Navigator.of(d).pop(true), child: const Text('Log out')),
        ],
      ),
    );
    if (ok == true && context.mounted) AppScope.read(context).signOut();
  }
}

class _Stat extends StatelessWidget {
  const _Stat(this.label, this.value);
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Expanded(
    child: Column(
      children: [
        Text(label, style: const TextStyle(color: AppColors.inkSoft, fontSize: 14)),
        const SizedBox(height: 2),
        FittedBox(
          child: Text(value, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
        ),
      ],
    ),
  );
}

class _DayDot extends StatelessWidget {
  const _DayDot({required this.letter, required this.active, required this.today});
  final String letter;
  final bool active;
  final bool today;

  @override
  Widget build(BuildContext context) => Container(
    width: 30,
    height: 30,
    alignment: Alignment.center,
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      gradient: active
          ? const RadialGradient(colors: [Color(0xFFF7DE9C), Color(0xFFDDAE55)])
          : null,
      color: active ? null : AppColors.creamLight,
      border: Border.all(
        color: today ? AppColors.flame : (active ? AppColors.goldDeep : AppColors.line),
        width: today ? 2 : 1.2,
      ),
    ),
    child: active
        ? const Icon(Icons.check_rounded, size: 17, color: AppColors.ink)
        : Text(letter, style: const TextStyle(color: AppColors.inkSoft, fontWeight: FontWeight.w700)),
  );
}

class _Tile extends StatelessWidget {
  const _Tile(this.icon, this.value, this.label, this.color);
  final IconData icon;
  final String value;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) => Expanded(
    child: CreamCard(
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 4),
      child: Column(
        children: [
          Icon(icon, color: color),
          FittedBox(
            child: Text(value, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
          ),
          Text(label, style: const TextStyle(color: AppColors.inkSoft, fontSize: 12)),
        ],
      ),
    ),
  );
}

class _Badge extends StatelessWidget {
  const _Badge({
    required this.id,
    required this.name,
    required this.description,
    required this.earned,
  });

  final String id;
  final String name;
  final String description;
  final bool earned;

  static const _icons = <String, IconData>{
    'first_steps': Icons.directions_walk_rounded,
    'perfect': Icons.diamond_rounded,
    'streak3': Icons.local_fire_department_rounded,
    'streak7': Icons.whatshot_rounded,
    'bookworm': Icons.auto_stories_rounded,
    'listener': Icons.headphones_rounded,
    'halfway': Icons.flag_circle_rounded,
    'grand': Icons.workspace_premium_rounded,
    'voice': Icons.campaign_rounded,
    'xp1000': Icons.bolt_rounded,
  };

  @override
  Widget build(BuildContext context) => Tooltip(
    message: '$name: $description${earned ? ' ✓' : ''}',
    triggerMode: TooltipTriggerMode.tap,
    child: Column(
      children: [
        Container(
          width: 54,
          height: 54,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: earned
                ? const LinearGradient(
                    colors: [Color(0xFFF7DE9C), Color(0xFFC99A45)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  )
                : null,
            color: earned ? null : AppColors.parchment,
            border: Border.all(color: earned ? AppColors.goldDeep : AppColors.line, width: 2),
            boxShadow: earned
                ? [BoxShadow(color: AppColors.gold.withValues(alpha: 0.45), blurRadius: 10)]
                : null,
          ),
          child: Icon(
            earned ? _icons[id] : Icons.lock_rounded,
            color: earned ? AppColors.ink : AppColors.line,
            size: 26,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          name,
          maxLines: 2,
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 10.5,
            height: 1.1,
            fontWeight: FontWeight.w700,
            color: earned ? AppColors.ink : AppColors.inkSoft,
          ),
        ),
      ],
    ),
  );
}

class _MenuTile extends StatelessWidget {
  const _MenuTile(this.icon, this.title, this.onTap);
  final IconData icon;
  final String title;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: CreamCard(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      onTap: onTap,
      child: Row(
        children: [
          Icon(icon, color: AppColors.cocoaLight, size: 28),
          const SizedBox(width: 14),
          Expanded(
            child: Text(title, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
          ),
          const Icon(Icons.chevron_right_rounded, color: AppColors.inkSoft),
        ],
      ),
    ),
  );
}

/// Edits the display name. Owns its text controllers so they live exactly
/// as long as the dialog, including its closing animation.
class _PersonalInfoDialog extends StatefulWidget {
  const _PersonalInfoDialog({required this.name, required this.email});
  final String name;
  final String email;

  @override
  State<_PersonalInfoDialog> createState() => _PersonalInfoDialogState();
}

class _PersonalInfoDialogState extends State<_PersonalInfoDialog> {
  late final _name = TextEditingController(text: widget.name);
  late final _email = TextEditingController(text: widget.email);

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    backgroundColor: AppColors.creamLight,
    title: const Text('Personal Info'),
    content: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        TextField(
          controller: _name,
          textCapitalization: TextCapitalization.words,
          decoration: const InputDecoration(labelText: 'Display name'),
        ),
        const SizedBox(height: 12),
        TextField(
          enabled: false,
          controller: _email,
          decoration: const InputDecoration(labelText: 'Email'),
        ),
      ],
    ),
    actions: [
      TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text('Cancel')),
      TextButton(onPressed: () => Navigator.of(context).pop(_name.text), child: const Text('Save')),
    ],
  );
}
