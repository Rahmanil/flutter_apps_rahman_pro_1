import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/content.dart';

/// Explorer characters from the character page.
enum Character {
  tariq(
    name: 'Tariq',
    title: 'Scholar-Explorer',
    tags: ['History', 'Navigation', 'Lore'],
    portrait: 'assets/images/char_tariq.png',
    avatar: 'assets/images/avatar_tariq_chibi.png',
  ),
  layla(
    name: 'Layla',
    title: 'Scholar-Explorer',
    tags: ['Artifacts', 'Languages', 'Lore'],
    portrait: 'assets/images/char_layla.png',
    avatar: 'assets/images/avatar_layla.png',
  );

  const Character({
    required this.name,
    required this.title,
    required this.tags,
    required this.portrait,
    required this.avatar,
  });

  final String name;
  final String title;
  final List<String> tags;
  final String portrait;
  final String avatar;
}

/// Kad Kuasa. Each one works on every question type, in Timed and Untimed
/// mode alike; a learner may play one card per question.
enum PowerCard {
  /// Removes two wrong options.
  fiftyFifty('50:50', '50:50'),

  /// A wrong first pick is crossed out instead of costing a heart, and the
  /// learner picks again.
  secondChance('2nd Try', 'Second Chance'),

  /// Swaps the question for a fresh one (or drops it from the score).
  skip('Skip', 'Skip');

  const PowerCard(this.short, this.label);

  /// Fits on the in-quiz card button.
  final String short;
  final String label;

  /// Reads a saved card name, mapping the retired cards (+10s, Hint) onto
  /// their replacements so saved counts carry over.
  static PowerCard? fromSaved(String name) => switch (name) {
    'extraTime' => secondChance,
    'hint' => skip,
    _ => values.where((c) => c.name == name).firstOrNull,
  };
}

class UnitProgress {
  UnitProgress({this.stars = 0, this.bestAccuracy = 0, this.attempts = 0});

  factory UnitProgress.fromJson(Map<String, dynamic> j) => UnitProgress(
    stars: j['stars'] as int? ?? 0,
    bestAccuracy: (j['best'] as num?)?.toDouble() ?? 0,
    attempts: j['attempts'] as int? ?? 0,
  );

  int stars;
  double bestAccuracy;
  int attempts;

  bool get completed => stars > 0;

  Map<String, dynamic> toJson() => {
    'stars': stars,
    'best': bestAccuracy,
    'attempts': attempts,
  };
}

class Comment {
  Comment({required this.author, required this.text, required this.at});

  factory Comment.fromJson(Map<String, dynamic> j) => Comment(
    author: j['author'] as String,
    text: j['text'] as String,
    at: DateTime.parse(j['at'] as String),
  );

  final String author;
  final String text;
  final DateTime at;

  Map<String, dynamic> toJson() => {
    'author': author,
    'text': text,
    'at': at.toIso8601String(),
  };
}

enum PostKind {
  tip('Study Tip'),
  summary('Summary'),
  reflection('Reflection'),
  question('Question');

  const PostKind(this.label);
  final String label;
}

class Post {
  Post({
    required this.id,
    required this.author,
    required this.avatar,
    required this.topic,
    required this.kind,
    required this.text,
    required this.at,
    this.likes = 0,
    this.likedByMe = false,
    List<Comment>? comments,
    this.mine = false,
  }) : comments = comments ?? [];

  factory Post.fromJson(Map<String, dynamic> j) => Post(
    id: j['id'] as String,
    author: j['author'] as String,
    avatar: j['avatar'] as String,
    topic: j['topic'] as int? ?? topicOfUnit(j['unit'] as int),
    kind: PostKind.values.byName(j['kind'] as String),
    text: j['text'] as String,
    at: DateTime.parse(j['at'] as String),
    likes: j['likes'] as int? ?? 0,
    likedByMe: j['liked'] as bool? ?? false,
    comments: [
      for (final c in (j['comments'] as List? ?? []))
        Comment.fromJson(c as Map<String, dynamic>),
    ],
    mine: j['mine'] as bool? ?? false,
  );

  final String id;
  final String author;
  final String avatar;
  final int topic;
  final PostKind kind;
  final String text;
  final DateTime at;
  int likes;
  bool likedByMe;
  final List<Comment> comments;
  final bool mine;

  Map<String, dynamic> toJson() => {
    'id': id,
    'author': author,
    'avatar': avatar,
    'topic': topic,
    'kind': kind.name,
    'text': text,
    'at': at.toIso8601String(),
    'likes': likes,
    'liked': likedByMe,
    'comments': [for (final c in comments) c.toJson()],
    'mine': mine,
  };
}

/// Result of finishing a quiz session, shown on the level-complete screen.
class SessionResult {
  const SessionResult({
    required this.topic,
    required this.correct,
    required this.total,
    required this.xpEarned,
    required this.stars,
    required this.passed,
    required this.unlockedTopic,
    required this.newBadges,
  });

  final int? topic;
  final int correct;
  final int total;
  final int xpEarned;
  final int stars;
  final bool passed;
  final int? unlockedTopic;
  final List<String> newBadges;

  double get accuracy => total == 0 ? 0 : correct / total;
}

/// All learner progress, persisted as one JSON document in local storage.
class AppState extends ChangeNotifier {
  AppState(this._prefs, {DateTime Function()? clock})
    : _clock = clock ?? DateTime.now {
    _load();
  }

  static const _key = 'orienquest_state_v1';
  static const maxHearts = 5;
  static const heartRegen = Duration(minutes: 30);
  static const passMark = 0.6;

  final SharedPreferences _prefs;
  final DateTime Function() _clock;

  // ---- profile ----
  bool loggedIn = false;
  String name = '';
  String email = '';
  DateTime joinedAt = DateTime.now();
  Character? character;

  // ---- progress ----
  int xp = 0;
  int totalCorrect = 0;
  int totalAnswered = 0;
  int _hearts = maxHearts;
  DateTime _heartsAt = DateTime.now();
  final Map<PowerCard, int> powerCards = {
    PowerCard.fiftyFifty: 1,
    PowerCard.secondChance: 1,
    PowerCard.skip: 1,
  };
  final Map<int, UnitProgress> topicProgress = {};
  final Set<String> activeDays = {};
  final Set<int> bookmarks = {};
  final Set<int> notesEverRead = {};
  final Set<String> listenedUnits = {};

  /// Per-day counters (key yyyy-mm-dd) and per-week counters (key = Monday).
  final Map<String, Map<String, dynamic>> _daily = {};
  final Map<String, Map<String, dynamic>> _weekly = {};
  final Set<String> claimed = {};
  final Set<String> badges = {};

  // ---- community ----
  final List<Post> posts = [];

  // ---- settings ----
  bool soundOn = true;
  double narrationRate = 0.5;

  /// Last challenge mode picked: true for Timed (countdown per question),
  /// false for Untimed (self-paced).
  bool timedMode = true;

  /// City used for the prayer times and qibla on the Home page.
  String prayerCity = 'Kuala Lumpur';

  // ------------------------------------------------------------ helpers ---
  DateTime get now => _clock();

  static String dayKey(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  static String weekKey(DateTime d) {
    final monday = DateTime(d.year, d.month, d.day).subtract(
      Duration(days: d.weekday - 1),
    );
    return dayKey(monday);
  }

  String get todayKey => dayKey(now);
  String get thisWeekKey => weekKey(now);

  Map<String, dynamic> get today => _daily.putIfAbsent(todayKey, () => {});
  Map<String, dynamic> get thisWeek => _weekly.putIfAbsent(thisWeekKey, () => {});

  int counter(Map<String, dynamic> bucket, String k) => bucket[k] as int? ?? 0;

  void _bump(String k, [int by = 1]) {
    today[k] = counter(today, k) + by;
    thisWeek[k] = counter(thisWeek, k) + by;
  }

  // ------------------------------------------------------------- hearts ---
  int get hearts {
    _regenHearts();
    return _hearts;
  }

  /// Time until the next heart is restored, or null when full.
  Duration? get nextHeartIn {
    _regenHearts();
    if (_hearts >= maxHearts) return null;
    return heartRegen - now.difference(_heartsAt);
  }

  void _regenHearts() {
    if (_hearts >= maxHearts) {
      _heartsAt = now;
      return;
    }
    final gained = now.difference(_heartsAt).inMinutes ~/ heartRegen.inMinutes;
    if (gained > 0) {
      _hearts = min(maxHearts, _hearts + gained);
      _heartsAt = _heartsAt.add(heartRegen * gained);
    }
  }

  void loseHeart() {
    _regenHearts();
    if (_hearts == maxHearts) _heartsAt = now;
    _hearts = max(0, _hearts - 1);
    _save();
  }

  void restoreHeart([int n = 1]) {
    _regenHearts();
    _hearts = min(maxHearts, _hearts + n);
    _save();
  }

  // ------------------------------------------------------------- streak ---
  int get streak {
    var d = DateTime(now.year, now.month, now.day);
    if (!activeDays.contains(dayKey(d))) {
      d = d.subtract(const Duration(days: 1));
    }
    var n = 0;
    while (activeDays.contains(dayKey(d))) {
      n++;
      d = d.subtract(const Duration(days: 1));
    }
    return n;
  }

  bool get activeToday => activeDays.contains(todayKey);

  /// Monday-to-Sunday flags for the current week.
  List<bool> get weekActivity {
    final monday = DateTime(now.year, now.month, now.day).subtract(
      Duration(days: now.weekday - 1),
    );
    return [
      for (var i = 0; i < 7; i++)
        activeDays.contains(dayKey(monday.add(Duration(days: i)))),
    ];
  }

  void _markActive() => activeDays.add(todayKey);

  // ------------------------------------------------------------ progress ---
  UnitProgress progressOf(int topic) => topicProgress[topic] ?? UnitProgress();

  bool isUnlocked(int topic) => topic == 1 || progressOf(topic - 1).completed;

  int get completedTopics =>
      topicProgress.values.where((u) => u.completed).length;

  /// The first unit not yet completed (the learner's current level).
  int get currentTopic {
    for (var u = 1; u <= topicCount; u++) {
      if (!progressOf(u).completed) return u;
    }
    return topicCount;
  }

  double get courseProgress => completedTopics / topicCount;

  String get rank {
    if (xp >= 3000) return 'Orientalist Sage';
    if (xp >= 1500) return 'Master Scholar';
    if (xp >= 600) return 'Scholar';
    if (xp >= 200) return 'Explorer';
    return 'Novice';
  }

  /// Progress to the next rank, 0..1 (used for the avatar ring).
  double get rankProgress {
    const steps = [0, 200, 600, 1500, 3000];
    for (var i = 1; i < steps.length; i++) {
      if (xp < steps[i]) {
        return (xp - steps[i - 1]) / (steps[i] - steps[i - 1]);
      }
    }
    return 1;
  }

  /// Records one answered question during a session.
  void recordAnswer({required bool correct}) {
    totalAnswered++;
    if (correct) {
      totalCorrect++;
      _bump('correct');
    }
    _save();
  }

  /// Records a finished quiz session and returns the summary to show.
  SessionResult finishSession({
    required int? topic,
    required int correct,
    required int total,
    required bool outOfHearts,
    bool practice = false,
  }) {
    final accuracy = total == 0 ? 0.0 : correct / total;
    final passed = !outOfHearts && accuracy >= passMark;
    var earned = correct * 10;
    if (passed) earned += 20;
    if (passed && correct == total) earned += 15;
    if (practice) earned = (earned / 2).round();
    xp += earned;
    _bump('xp', earned);
    _bump('quizzes');
    if (accuracy >= 0.8 && !outOfHearts) _bump('high80');
    _markActive();

    int? unlocked;
    var stars = 0;
    if (topic != null && !practice) {
      final p = topicProgress.putIfAbsent(topic, UnitProgress.new);
      final wasCompleted = p.completed;
      p.attempts++;
      if (passed) {
        stars = accuracy >= 1 ? 3 : (accuracy >= 0.8 ? 2 : 1);
        p.stars = max(p.stars, stars);
        p.bestAccuracy = max(p.bestAccuracy, accuracy);
        if (!wasCompleted) {
          _bump('topicsCompleted');
          if (topic < topicCount) unlocked = topic + 1;
        }
      }
      if (topic == 1 && accuracy >= 0.8 && !outOfHearts) _bump('topic1High');
    }
    if (practice) restoreHeart();
    final newBadges = _checkBadges();
    _save();
    return SessionResult(
      topic: topic,
      correct: correct,
      total: total,
      xpEarned: earned,
      stars: stars,
      passed: passed,
      unlockedTopic: unlocked,
      newBadges: newBadges,
    );
  }

  bool useCard(PowerCard c) {
    if ((powerCards[c] ?? 0) <= 0) return false;
    powerCards[c] = powerCards[c]! - 1;
    _save();
    return true;
  }

  void addCard(PowerCard c, [int n = 1]) {
    powerCards[c] = (powerCards[c] ?? 0) + n;
    _save();
  }

  // --------------------------------------------------------------- notes ---
  void toggleBookmark(int topic) {
    bookmarks.contains(topic) ? bookmarks.remove(topic) : bookmarks.add(topic);
    _save();
  }

  void markNoteRead(int topic) {
    final list = (today['notesRead'] as List?)?.cast<int>() ?? <int>[];
    if (!list.contains(topic)) {
      today['notesRead'] = [...list, topic];
      final wk = (thisWeek['notesRead'] as List?)?.cast<int>() ?? <int>[];
      if (!wk.contains(topic)) thisWeek['notesRead'] = [...wk, topic];
    }
    notesEverRead.add(topic);
    _markActive();
    _checkBadges();
    _save();
  }

  int get notesReadToday => (today['notesRead'] as List?)?.length ?? 0;
  int get notesReadThisWeek => (thisWeek['notesRead'] as List?)?.length ?? 0;

  void markListened(int topic) {
    listenedUnits.add('$topic');
    _bump('listened');
    _markActive();
    _checkBadges();
    _save();
  }

  // ------------------------------------------------------------ missions ---
  bool isClaimed(String missionKey) => claimed.contains(missionKey);

  void claim(String missionKey, {required int xpReward, PowerCard? card}) {
    if (claimed.contains(missionKey)) return;
    claimed.add(missionKey);
    xp += xpReward;
    _bump('xp', xpReward);
    if (card != null) powerCards[card] = (powerCards[card] ?? 0) + 1;
    _checkBadges();
    _save();
  }

  // ----------------------------------------------------------- community ---
  void addPost({required int topic, required PostKind kind, required String text}) {
    posts.insert(
      0,
      Post(
        id: '${now.microsecondsSinceEpoch}',
        author: name,
        avatar: character?.avatar ?? Character.tariq.avatar,
        topic: topic,
        kind: kind,
        text: text,
        at: now,
        mine: true,
      ),
    );
    _bump('posts');
    _markActive();
    _checkBadges();
    _save();
  }

  void deletePost(Post p) {
    posts.remove(p);
    _save();
  }

  void toggleLike(Post p) {
    p.likedByMe = !p.likedByMe;
    p.likes += p.likedByMe ? 1 : -1;
    _save();
  }

  void addComment(Post p, String text) {
    p.comments.add(Comment(author: name, text: text, at: now));
    _save();
  }

  // -------------------------------------------------------------- badges ---
  static const badgeInfo = <String, (String, String)>{
    'first_steps': ('First Steps', 'Complete your first topic'),
    'perfect': ('Flawless', 'Score 100% on a topic'),
    'streak3': ('On Fire', 'Reach a 3-day streak'),
    'streak7': ('Unstoppable', 'Reach a 7-day streak'),
    'bookworm': ('Bookworm', 'Read notes from 5 topics'),
    'listener': ('Good Listener', 'Listen to a voice note'),
    'halfway': ('Halfway There', 'Complete 5 topics'),
    'grand': ('Grand Scholar', 'Complete all 9 topics'),
    'voice': ('Community Voice', 'Share a post'),
    'xp1000': ('XP Hunter', 'Earn 1,000 XP'),
  };

  List<String> _checkBadges() {
    final earned = <String>[];
    void check(String id, bool cond) {
      if (cond && badges.add(id)) earned.add(id);
    }

    check('first_steps', completedTopics >= 1);
    check('perfect', topicProgress.values.any((u) => u.stars >= 3));
    check('streak3', streak >= 3);
    check('streak7', streak >= 7);
    check('bookworm', notesEverRead.length >= 5);
    check('listener', listenedUnits.isNotEmpty);
    check('halfway', completedTopics >= 5);
    check('grand', completedTopics >= topicCount);
    check('voice', posts.any((p) => p.mine));
    check('xp1000', xp >= 1000);
    return [for (final id in earned) badgeInfo[id]!.$1];
  }

  // ------------------------------------------------------------- account ---
  void signIn({required String name, required String email}) {
    final isNew = this.email != email || this.name.isEmpty;
    loggedIn = true;
    this.email = email;
    if (name.isNotEmpty) this.name = name;
    if (this.name.isEmpty) this.name = email.split('@').first;
    if (isNew && topicProgress.isEmpty && xp == 0) joinedAt = now;
    _seedPosts();
    _save();
  }

  void signOut() {
    loggedIn = false;
    _save();
  }

  void chooseCharacter(Character c) {
    character = c;
    _save();
  }

  void rename(String n) {
    name = n.trim();
    _save();
  }

  void setSound(bool on) {
    soundOn = on;
    _save();
  }

  void setPrayerCity(String city) {
    prayerCity = city;
    _save();
  }

  void setTimedMode(bool timed) {
    timedMode = timed;
    _save();
  }

  void setNarrationRate(double r) {
    narrationRate = r;
    _save();
  }

  /// Clears learning progress but keeps the account, character and posts.
  void resetProgress() {
    xp = 0;
    totalCorrect = 0;
    totalAnswered = 0;
    _hearts = maxHearts;
    _heartsAt = now;
    powerCards
      ..[PowerCard.fiftyFifty] = 1
      ..[PowerCard.secondChance] = 1
      ..[PowerCard.skip] = 1;
    topicProgress.clear();
    activeDays.clear();
    bookmarks.clear();
    notesEverRead.clear();
    listenedUnits.clear();
    _daily.clear();
    _weekly.clear();
    claimed.clear();
    badges.clear();
    _save();
  }

  /// Starter posts so the Sharing Corner isn't empty on first launch. They
  /// are authored by the app and say so.
  void _seedPosts() {
    if (posts.isNotEmpty) return;
    final t = now;
    posts.addAll([
      Post(
        id: 'seed-1',
        author: 'OrienQuest Team',
        avatar: 'assets/images/logo.png',
        topic: 1,
        kind: PostKind.tip,
        text:
            'Remember the three interdependent features in Edward Said’s definition of orientalism: an academic discipline, a style of thought based on the Orient/Occident distinction, and a Western style for dominating the Orient. Try writing each in your own words!',
        at: t.subtract(const Duration(hours: 5)),
        likes: 3,
      ),
      Post(
        id: 'seed-2',
        author: 'OrienQuest Team',
        avatar: 'assets/images/logo.png',
        topic: 4,
        kind: PostKind.question,
        text:
            'Discussion: why did the martyrdom of many Qurrāʾ at the Battle of Yamāmah push ʿUmar to urge Abū Bakr to compile the Qurʾān? Share your answer below.',
        at: t.subtract(const Duration(days: 1)),
        likes: 2,
      ),
    ]);
  }

  // --------------------------------------------------------- persistence ---
  Timer? _saveTimer;

  void _save() {
    notifyListeners();
    _saveTimer?.cancel();
    _saveTimer = Timer(const Duration(milliseconds: 250), flush);
  }

  /// Writes state now (also called by the debounced saver).
  Future<void> flush() async {
    _saveTimer?.cancel();
    // Keep only the last 21 days / 6 weeks of counters.
    final cutoff = dayKey(now.subtract(const Duration(days: 21)));
    _daily.removeWhere((k, _) => k.compareTo(cutoff) < 0);
    final wCutoff = weekKey(now.subtract(const Duration(days: 42)));
    _weekly.removeWhere((k, _) => k.compareTo(wCutoff) < 0);
    await _prefs.setString(_key, jsonEncode(_toJson()));
  }

  Map<String, dynamic> _toJson() => {
    'loggedIn': loggedIn,
    'name': name,
    'email': email,
    'joinedAt': joinedAt.toIso8601String(),
    'character': character?.name,
    'xp': xp,
    'totalCorrect': totalCorrect,
    'totalAnswered': totalAnswered,
    'hearts': _hearts,
    'heartsAt': _heartsAt.toIso8601String(),
    'powerCards': {for (final e in powerCards.entries) e.key.name: e.value},
    'schema': 2,
    'topics': {for (final e in topicProgress.entries) '${e.key}': e.value.toJson()},
    'activeDays': activeDays.toList(),
    'bookmarks': bookmarks.toList(),
    'notesEverRead': notesEverRead.toList(),
    'listened': listenedUnits.toList(),
    'daily': _daily,
    'weekly': _weekly,
    'claimed': claimed.toList(),
    'badges': badges.toList(),
    'posts': [for (final p in posts) p.toJson()],
    'soundOn': soundOn,
    'narrationRate': narrationRate,
    'timedMode': timedMode,
    'prayerCity': prayerCity,
  };

  void _load() {
    final raw = _prefs.getString(_key);
    if (raw == null) return;
    try {
      final j = jsonDecode(raw) as Map<String, dynamic>;
      loggedIn = j['loggedIn'] as bool? ?? false;
      name = j['name'] as String? ?? '';
      email = j['email'] as String? ?? '';
      joinedAt = DateTime.tryParse(j['joinedAt'] as String? ?? '') ?? now;
      final c = j['character'] as String?;
      // Character overrides `name` with its display name, so match on that.
      character = Character.values
          .where((v) => v.name.toLowerCase() == c?.toLowerCase())
          .firstOrNull;
      xp = j['xp'] as int? ?? 0;
      totalCorrect = j['totalCorrect'] as int? ?? 0;
      totalAnswered = j['totalAnswered'] as int? ?? 0;
      _hearts = j['hearts'] as int? ?? maxHearts;
      _heartsAt = DateTime.tryParse(j['heartsAt'] as String? ?? '') ?? now;
      final savedCards = j['powerCards'] as Map<String, dynamic>?;
      if (savedCards != null) {
        for (final c in PowerCard.values) {
          powerCards[c] = 0;
        }
        savedCards.forEach((k, v) {
          final card = PowerCard.fromSaved(k);
          if (card != null) powerCards[card] = powerCards[card]! + (v as int);
        });
      }
      // Schema 1 kept progress per syllabus unit (1–15); schema 2 keeps it
      // per topic (1–9), so older saves are carried over unit by unit.
      final fromUnits = (j['schema'] as int? ?? 1) < 2;
      if (fromUnits) {
        final old = <int, UnitProgress>{
          for (final e in (j['units'] as Map<String, dynamic>? ?? {}).entries)
            int.parse(e.key): UnitProgress.fromJson(e.value as Map<String, dynamic>),
        };
        for (final t in topics) {
          final parts = [for (final u in t.units) old[u] ?? UnitProgress()];
          if (parts.every((p) => p.completed)) {
            topicProgress[t.id] = UnitProgress(
              stars: parts.map((p) => p.stars).reduce(min),
              bestAccuracy: parts.map((p) => p.bestAccuracy).reduce(min),
              attempts: parts.map((p) => p.attempts).reduce(max),
            );
          }
        }
      } else {
        (j['topics'] as Map<String, dynamic>? ?? {}).forEach((k, v) {
          topicProgress[int.parse(k)] = UnitProgress.fromJson(v as Map<String, dynamic>);
        });
      }
      int topicOf(int n) => fromUnits ? topicOfUnit(n) : n;
      activeDays.addAll((j['activeDays'] as List? ?? []).cast<String>());
      bookmarks.addAll([for (final n in (j['bookmarks'] as List? ?? []).cast<int>()) topicOf(n)]);
      notesEverRead.addAll([for (final n in (j['notesEverRead'] as List? ?? []).cast<int>()) topicOf(n)]);
      listenedUnits.addAll([
        for (final n in (j['listened'] as List? ?? []).cast<String>()) '${topicOf(int.parse(n))}',
      ]);
      (j['daily'] as Map<String, dynamic>? ?? {}).forEach((k, v) {
        _daily[k] = Map<String, dynamic>.from(v as Map);
      });
      (j['weekly'] as Map<String, dynamic>? ?? {}).forEach((k, v) {
        _weekly[k] = Map<String, dynamic>.from(v as Map);
      });
      claimed.addAll((j['claimed'] as List? ?? []).cast<String>());
      badges.addAll((j['badges'] as List? ?? []).cast<String>());
      posts.addAll([
        for (final p in (j['posts'] as List? ?? []))
          Post.fromJson(p as Map<String, dynamic>),
      ]);
      soundOn = j['soundOn'] as bool? ?? true;
      narrationRate = (j['narrationRate'] as num?)?.toDouble() ?? 0.5;
      timedMode = j['timedMode'] as bool? ?? true;
      prayerCity = j['prayerCity'] as String? ?? prayerCity;
    } catch (e) {
      debugPrint('OrienQuest: could not read saved progress ($e)');
    }
  }

  @override
  void dispose() {
    _saveTimer?.cancel();
    super.dispose();
  }
}
