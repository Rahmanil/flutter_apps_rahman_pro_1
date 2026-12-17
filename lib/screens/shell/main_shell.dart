import 'package:material_ui/material_ui.dart';

import '../../state/app_scope.dart';
import '../../state/missions.dart';
import '../../theme/app_theme.dart';
import '../community/sharing_corner_screen.dart';
import '../missions/missions_screen.dart';
import '../notes/notes_screen.dart';
import '../play/game_map_screen.dart';
import '../play/play_home_screen.dart';
import '../profile/profile_screen.dart';

enum AppTab {
  home('Home', Icons.home_rounded),
  notes('Notes', Icons.grid_view_rounded),
  game('Game', Icons.sports_esports_rounded),
  sharing('Sharing', Icons.forum_rounded),
  profile('Profile', Icons.person_rounded);

  const AppTab(this.label, this.icon);
  final String label;
  final IconData icon;
}

/// The five-tab home of the app, with the Mission box floating above the
/// bottom bar.
class MainShell extends StatefulWidget {
  const MainShell({super.key});

  /// Switches tab from anywhere below the shell.
  static void goTo(BuildContext context, AppTab tab) =>
      context.findAncestorStateOfType<_MainShellState>()?._select(tab);

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  AppTab _tab = AppTab.home;

  void _select(AppTab t) {
    if (t == _tab) return;
    setState(() => _tab = t);
  }

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final claimable = claimableMissions(s);
    return Scaffold(
      extendBody: true,
      body: Stack(
        children: [
          IndexedStack(
            index: _tab.index,
            children: [
              const PlayHomeScreen(),
              const NotesScreen(),
              // The map animates; pause it while another tab is showing.
              TickerMode(
                enabled: _tab == AppTab.game,
                child: const GameMapScreen(embedded: true),
              ),
              const SharingCornerScreen(),
              const ProfileScreen(),
            ],
          ),
          // The Game tab's level card fills the bottom, so the box steps
          // aside there.
          if (_tab != AppTab.game)
            Positioned(
              right: 14,
              bottom: 92 + MediaQuery.paddingOf(context).bottom,
              child: MissionBox(claimable: claimable),
            ),
        ],
      ),
      bottomNavigationBar: _BottomBar(
        current: _tab,
        onSelect: _select,
        badges: const {},
      ),
    );
  }
}

/// A small floating "Mission" box. Tapping it opens the daily and weekly
/// missions in a pop-up card just above it.
class MissionBox extends StatelessWidget {
  const MissionBox({super.key, required this.claimable});
  final int claimable;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: 'Missions${claimable > 0 ? ', $claimable reward${claimable == 1 ? '' : 's'} to claim' : ''}',
      child: GestureDetector(
        key: const ValueKey('mission-box'),
        onTap: () => showMissionsPopup(context),
        child: Badge(
          isLabelVisible: claimable > 0,
          label: Text('$claimable'),
          backgroundColor: AppColors.heart,
          child: Container(
            width: 58,
            height: 58,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xFF8A6A4E), Color(0xFF5A3A22)],
              ),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: AppColors.gold, width: 1.5),
              boxShadow: [
                BoxShadow(
                  color: (claimable > 0 ? AppColors.gold : Colors.black).withValues(alpha: 0.35),
                  blurRadius: claimable > 0 ? 16 : 10,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: const Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.flag_rounded, color: AppColors.goldLight, size: 24),
                Text(
                  'Mission',
                  style: TextStyle(color: AppColors.goldLight, fontSize: 10.5, fontWeight: FontWeight.w800),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _BottomBar extends StatelessWidget {
  const _BottomBar({
    required this.current,
    required this.onSelect,
    required this.badges,
  });

  final AppTab current;
  final ValueChanged<AppTab> onSelect;
  final Map<AppTab, int> badges;

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.paddingOf(context).bottom;
    return Container(
      padding: EdgeInsets.fromLTRB(6, 8, 6, 8 + bottom),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            const Color(0xFF8A6A4E).withValues(alpha: 0.97),
            const Color(0xFF6E4F36).withValues(alpha: 0.98),
          ],
        ),
        borderRadius: const BorderRadius.vertical(top: Radius.circular(26)),
        border: Border(top: BorderSide(color: Colors.white.withValues(alpha: 0.35))),
        boxShadow: const [BoxShadow(color: Color(0x33000000), blurRadius: 16)],
      ),
      child: Row(
        children: [
          for (final t in AppTab.values)
            Expanded(
              child: _NavItem(
                tab: t,
                active: t == current,
                badge: badges[t] ?? 0,
                onTap: () => onSelect(t),
              ),
            ),
        ],
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  const _NavItem({
    required this.tab,
    required this.active,
    required this.badge,
    required this.onTap,
  });

  final AppTab tab;
  final bool active;
  final int badge;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = active ? Colors.white : const Color(0xFFD9C2A8);
    return Semantics(
      selected: active,
      button: true,
      label: tab.label,
      child: InkResponse(
        onTap: onTap,
        radius: 36,
        child: SizedBox(
          height: 58,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Badge(
                isLabelVisible: badge > 0,
                label: Text('$badge'),
                backgroundColor: AppColors.heart,
                child: AnimatedScale(
                  scale: active ? 1.18 : 1,
                  duration: const Duration(milliseconds: 200),
                  curve: Curves.easeOutBack,
                  child: Icon(
                    tab.icon,
                    color: color,
                    size: 27,
                    shadows: active
                        ? const [Shadow(color: Color(0xAAFFE8B0), blurRadius: 14)]
                        : null,
                  ),
                ),
              ),
              const SizedBox(height: 4),
              Text(
                tab.label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: color,
                  fontSize: 12,
                  fontWeight: active ? FontWeight.w800 : FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
