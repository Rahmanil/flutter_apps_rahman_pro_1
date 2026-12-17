import 'package:material_ui/material_ui.dart';

import 'app_state.dart';

enum MissionPeriod { daily, weekly }

class Mission {
  const Mission({
    required this.id,
    required this.title,
    required this.period,
    required this.target,
    required this.xp,
    required this.icon,
    required this.progress,
    this.card,
  });

  final String id;
  final String title;
  final MissionPeriod period;
  final int target;
  final int xp;
  final PowerCard? card;
  final IconData icon;
  final int Function(AppState s) progress;

  /// Claim key: one claim per mission per day/week.
  String keyFor(AppState s) =>
      '$id@${period == MissionPeriod.daily ? s.todayKey : s.thisWeekKey}';

  int current(AppState s) => progress(s).clamp(0, target);
  bool done(AppState s) => progress(s) >= target;
}

final missions = <Mission>[
  Mission(
    id: 'quiz1',
    title: 'Complete 1 Quiz Today',
    period: MissionPeriod.daily,
    target: 1,
    xp: 20,
    card: PowerCard.skip,
    icon: Icons.sports_esports_rounded,
    progress: (s) => s.counter(s.today, 'quizzes'),
  ),
  Mission(
    id: 'notes2',
    title: 'Read 2 Study Notes',
    period: MissionPeriod.daily,
    target: 2,
    xp: 15,
    icon: Icons.menu_book_rounded,
    progress: (s) => s.notesReadToday,
  ),
  Mission(
    id: 'correct15',
    title: 'Answer 15 Questions Correctly',
    period: MissionPeriod.daily,
    target: 15,
    xp: 25,
    card: PowerCard.fiftyFifty,
    icon: Icons.check_circle_rounded,
    progress: (s) => s.counter(s.today, 'correct'),
  ),
  Mission(
    id: 'score80',
    title: 'Score 80%+ on Any Topic',
    period: MissionPeriod.daily,
    target: 1,
    xp: 30,
    card: PowerCard.secondChance,
    icon: Icons.emoji_events_rounded,
    progress: (s) => s.counter(s.today, 'high80'),
  ),
  Mission(
    id: 'listen1',
    title: 'Listen to a Voice Note',
    period: MissionPeriod.daily,
    target: 1,
    xp: 10,
    icon: Icons.headphones_rounded,
    progress: (s) => s.counter(s.today, 'listened'),
  ),
  Mission(
    id: 'streak3',
    title: 'Maintain a 3-Day Streak',
    period: MissionPeriod.weekly,
    target: 3,
    xp: 50,
    card: PowerCard.skip,
    icon: Icons.local_fire_department_rounded,
    progress: (s) => s.streak,
  ),
  Mission(
    id: 'topic1score80',
    title: 'Score 80%+ on Topic 1',
    period: MissionPeriod.weekly,
    target: 1,
    xp: 40,
    card: PowerCard.fiftyFifty,
    icon: Icons.star_rounded,
    progress: (s) => s.counter(s.thisWeek, 'topic1High'),
  ),
  Mission(
    id: 'topics2',
    title: 'Complete 2 New Topics',
    period: MissionPeriod.weekly,
    target: 2,
    xp: 80,
    card: PowerCard.secondChance,
    icon: Icons.flag_rounded,
    progress: (s) => s.counter(s.thisWeek, 'topicsCompleted'),
  ),
  Mission(
    id: 'notes5',
    title: 'Read Notes from 5 Topics',
    period: MissionPeriod.weekly,
    target: 5,
    xp: 40,
    icon: Icons.auto_stories_rounded,
    progress: (s) => s.notesReadThisWeek,
  ),
  Mission(
    id: 'post1',
    title: 'Share a Post in the Sharing Corner',
    period: MissionPeriod.weekly,
    target: 1,
    xp: 30,
    icon: Icons.forum_rounded,
    progress: (s) => s.counter(s.thisWeek, 'posts'),
  ),
  Mission(
    id: 'xp300',
    title: 'Earn 300 XP This Week',
    period: MissionPeriod.weekly,
    target: 300,
    xp: 60,
    card: PowerCard.skip,
    icon: Icons.bolt_rounded,
    progress: (s) => s.counter(s.thisWeek, 'xp'),
  ),
];

/// Number of finished-but-unclaimed missions (shown as a nav badge).
int claimableMissions(AppState s) =>
    missions.where((m) => m.done(s) && !s.isClaimed(m.keyFor(s))).length;
