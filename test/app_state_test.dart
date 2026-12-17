import 'package:flutter_apps_rahman_pro_1/services/prayer_times.dart';
import 'package:flutter_apps_rahman_pro_1/state/app_state.dart';
import 'package:flutter_apps_rahman_pro_1/state/missions.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  late DateTime now;
  late SharedPreferences prefs;

  Future<AppState> fresh() async {
    SharedPreferences.setMockInitialValues({});
    prefs = await SharedPreferences.getInstance();
    return AppState(prefs, clock: () => now);
  }

  setUp(() => now = DateTime(2026, 12, 9, 10)); // a Wednesday

  test('only topic 1 is unlocked at the start', () async {
    final s = await fresh();
    expect(s.isUnlocked(1), isTrue);
    expect(s.isUnlocked(2), isFalse);
    expect(s.currentTopic, 1);
  });

  test('passing a topic unlocks the next and awards stars and XP', () async {
    final s = await fresh();
    final r = s.finishSession(topic: 1, correct: 8, total: 10, outOfHearts: false);
    expect(r.passed, isTrue);
    expect(r.stars, 2);
    expect(r.unlockedTopic, 2);
    expect(r.xpEarned, 8 * 10 + 20);
    expect(s.isUnlocked(2), isTrue);
    expect(s.badges, contains('first_steps'));
  });

  test('failing or running out of hearts does not unlock', () async {
    final s = await fresh();
    expect(s.finishSession(topic: 1, correct: 5, total: 10, outOfHearts: false).passed, isFalse);
    expect(s.finishSession(topic: 1, correct: 3, total: 3, outOfHearts: true).passed, isFalse);
    expect(s.isUnlocked(2), isFalse);
  });

  test('hearts are lost and regenerate over time', () async {
    final s = await fresh();
    s.loseHeart();
    s.loseHeart();
    expect(s.hearts, AppState.maxHearts - 2);
    now = now.add(AppState.heartRegen);
    expect(s.hearts, AppState.maxHearts - 1);
    now = now.add(AppState.heartRegen * 5);
    expect(s.hearts, AppState.maxHearts);
  });

  test('practice restores a heart', () async {
    final s = await fresh();
    for (var i = 0; i < 5; i++) {
      s.loseHeart();
    }
    expect(s.hearts, 0);
    s.finishSession(topic: null, correct: 4, total: 6, outOfHearts: false, practice: true);
    expect(s.hearts, 1);
  });

  test('streak counts consecutive active days', () async {
    final s = await fresh();
    s.finishSession(topic: 1, correct: 1, total: 10, outOfHearts: false);
    now = now.add(const Duration(days: 1));
    s.finishSession(topic: 1, correct: 1, total: 10, outOfHearts: false);
    now = now.add(const Duration(days: 1));
    s.finishSession(topic: 1, correct: 1, total: 10, outOfHearts: false);
    expect(s.streak, 3);
    // Still alive the next day before playing; broken after a missed day.
    now = now.add(const Duration(days: 1));
    expect(s.streak, 3);
    now = now.add(const Duration(days: 1));
    expect(s.streak, 0);
  });

  test('missions track progress and can be claimed once', () async {
    final s = await fresh();
    final quiz = missions.firstWhere((m) => m.id == 'quiz1');
    expect(quiz.done(s), isFalse);
    s.finishSession(topic: 1, correct: 9, total: 10, outOfHearts: false);
    expect(quiz.done(s), isTrue);
    final xp = s.xp;
    s.claim(quiz.keyFor(s), xpReward: quiz.xp, card: quiz.card);
    s.claim(quiz.keyFor(s), xpReward: quiz.xp, card: quiz.card);
    expect(s.xp, xp + quiz.xp);
    // A new day resets daily missions.
    now = now.add(const Duration(days: 1));
    expect(quiz.done(s), isFalse);
    expect(s.isClaimed(quiz.keyFor(s)), isFalse);
  });

  test('progress survives a restart', () async {
    final s = await fresh();
    s.signIn(name: 'Aisyah', email: 'aisyah@example.com');
    s.chooseCharacter(Character.layla);
    s.finishSession(topic: 1, correct: 10, total: 10, outOfHearts: false);
    s.toggleBookmark(3);
    s.addPost(topic: 2, kind: PostKind.tip, text: 'Read the Umayyad section twice.');
    await s.flush();

    final again = AppState(prefs, clock: () => now);
    expect(again.loggedIn, isTrue);
    expect(again.name, 'Aisyah');
    expect(again.character, Character.layla);
    expect(again.progressOf(1).stars, 3);
    expect(again.bookmarks, contains(3));
    expect(again.posts.where((p) => p.mine), hasLength(1));
    expect(again.xp, s.xp);
  });

  test('the Timed/Untimed choice survives a restart', () async {
    final s = await fresh();
    expect(s.timedMode, isTrue);
    s.setTimedMode(false);
    await s.flush();
    expect(AppState(prefs, clock: () => now).timedMode, isFalse);
  });

  test('retired +10s and Hint cards carry over as Second Chance and Skip', () async {
    SharedPreferences.setMockInitialValues({
      'orienquest_state_v1':
          '{"loggedIn":true,"powerCards":{"fiftyFifty":2,"extraTime":3,"hint":4}}',
    });
    prefs = await SharedPreferences.getInstance();
    final s = AppState(prefs, clock: () => now);
    expect(s.powerCards, {
      PowerCard.fiftyFifty: 2,
      PowerCard.secondChance: 3,
      PowerCard.skip: 4,
    });
  });

  test('reset clears learning progress but keeps the account', () async {
    final s = await fresh();
    s.signIn(name: 'Tariq', email: 't@example.com');
    s.finishSession(topic: 1, correct: 10, total: 10, outOfHearts: false);
    s.resetProgress();
    expect(s.xp, 0);
    expect(s.completedTopics, 0);
    expect(s.loggedIn, isTrue);
    expect(s.name, 'Tariq');
  });

  test('a 15-unit save carries over to topics', () async {
    // Units 1, 2 and 3–5 complete; unit 6 only (Topic 4 needs 6–8).
    SharedPreferences.setMockInitialValues({
      'orienquest_state_v1': '{"loggedIn":true,"units":{'
          '"1":{"stars":3,"best":1.0,"attempts":1},'
          '"2":{"stars":2,"best":0.8,"attempts":2},'
          '"3":{"stars":3,"best":1.0,"attempts":1},'
          '"4":{"stars":1,"best":0.6,"attempts":3},'
          '"5":{"stars":2,"best":0.9,"attempts":1},'
          '"6":{"stars":3,"best":1.0,"attempts":1}},'
          '"bookmarks":[11,14],"notesEverRead":[3,4],'
          '"posts":[{"id":"p","author":"A","avatar":"x","unit":12,"kind":"tip","text":"t","at":"2026-12-01T10:00:00.000"}]}',
    });
    prefs = await SharedPreferences.getInstance();
    final s = AppState(prefs, clock: () => now);
    expect(s.completedTopics, 3);
    expect(s.progressOf(3).stars, 1); // the weakest of units 3–5
    expect(s.isUnlocked(4), isTrue);
    expect(s.progressOf(4).completed, isFalse);
    expect(s.bookmarks, {6, 9});
    expect(s.notesEverRead, {3});
    expect(s.posts.single.topic, 7);

    // Saved again, it loads as topics without being converted twice.
    await s.flush();
    final again = AppState(prefs, clock: () => now);
    expect(again.completedTopics, 3);
    expect(again.bookmarks, {6, 9});
  });

  test('finishing the last topic unlocks nothing further', () async {
    final s = await fresh();
    final r = s.finishSession(topic: 9, correct: 10, total: 10, outOfHearts: false);
    expect(r.unlockedTopic, isNull);
  });

  test('prayer times for Kuala Lumpur are in the right order and range', () {
    final t = prayerTimesFor(prayerCityNamed('Kuala Lumpur'), DateTime(2026, 12, 17));
    final order = [for (final p in Prayer.values) t[p]!];
    for (var i = 1; i < order.length; i++) {
      expect(order[i].isAfter(order[i - 1]), isTrue);
    }
    expect(t[Prayer.subuh]!.hour, 5);
    expect(t[Prayer.zohor]!.hour, 13);
    expect(t[Prayer.maghrib]!.hour, 19);
    expect(qiblaBearing(prayerCityNamed('Kuala Lumpur')).round(), inInclusiveRange(292, 293));
    final (next, _) = nextPrayer(prayerCityNamed('Kuala Lumpur'), DateTime(2026, 12, 17, 23));
    expect(next, Prayer.subuh);
  });
}
