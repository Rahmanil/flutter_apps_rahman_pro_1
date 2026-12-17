import 'package:flutter_apps_rahman_pro_1/data/content_repository.dart';
import 'package:flutter_apps_rahman_pro_1/main.dart';
import 'package:flutter_apps_rahman_pro_1/models/content.dart';
import 'package:flutter_apps_rahman_pro_1/screens/play/quiz_screen.dart';
import 'package:flutter_apps_rahman_pro_1/services/narrator.dart';
import 'package:flutter_apps_rahman_pro_1/state/app_scope.dart';
import 'package:flutter_apps_rahman_pro_1/state/app_state.dart';
import 'package:flutter_apps_rahman_pro_1/theme/app_theme.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  late ContentRepository content;

  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    content = await ContentRepository.load();
  });

  Future<AppState> state([Map<String, Object> initial = const {}]) async {
    SharedPreferences.setMockInitialValues(initial);
    return AppState(await SharedPreferences.getInstance());
  }

  void phone(WidgetTester tester) {
    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 2.75;
    addTearDown(tester.view.reset);
  }

  testWidgets('log in, choose a character and reach the home tabs', (tester) async {
    phone(tester);
    final s = await state();
    await tester.pumpWidget(OrienQuestApp(state: s, content: content, narrator: Narrator()));
    await tester.pumpAndSettle();

    expect(find.text('Welcome to OrienQuest'), findsOneWidget);
    await tester.enterText(find.byKey(const ValueKey('email')), 'scholar@orienquest.com');
    await tester.enterText(find.byKey(const ValueKey('password')), 'secret123');
    await tester.tap(find.byKey(const ValueKey('submit')));
    await tester.pumpAndSettle();

    expect(find.text('Choose Your Character'), findsOneWidget);
    await tester.tap(find.text('Select').first);
    await tester.pumpAndSettle();

    expect(find.text('Welcome, scholar!'), findsOneWidget);
    expect(find.text('Waktu Solat & Arah Qiblat'), findsOneWidget);
    for (final p in ['Subuh', 'Zohor', 'Asar', 'Maghrib', 'Isyak']) {
      expect(find.text(p), findsOneWidget);
    }
    for (final tab in ['Home', 'Notes', 'Game', 'Sharing', 'Profile']) {
      expect(find.text(tab), findsWidgets);
    }

    // Mission is a small box above the bottom bar that opens a pop-up.
    await tester.tap(find.byKey(const ValueKey('mission-box')));
    await tester.pumpAndSettle();
    expect(find.text('Complete 1 Quiz Today'), findsOneWidget);
    await tester.tap(find.byTooltip('Close'));
    await tester.pumpAndSettle();
    expect(find.text('Complete 1 Quiz Today'), findsNothing);

    await tester.tap(find.text('Game').last);
    await tester.pump(); // The map pulses forever, so it never settles.
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('ORIENTALISM QUEST'), findsOneWidget);
    expect(find.text('Level 1: ${topics.first.short}'), findsOneWidget);
    expect(find.bySemanticsLabel(RegExp(r'^Level 9')), findsOneWidget);
    expect(find.bySemanticsLabel(RegExp(r'^Level 10')), findsNothing);

    await tester.tap(find.text('Notes').last);
    await tester.pumpAndSettle();
    expect(find.text('Study Notes'), findsOneWidget);
    expect(find.textContaining('TOPIC 2:'), findsOneWidget);

    // Book opens the topic's slide posters.
    await tester.tap(find.textContaining('TOPIC 1:'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Book').first);
    await tester.pumpAndSettle();
    expect(find.text('Topic 1 · Unit 1'), findsOneWidget);
    expect(find.text('1 / ${content.notesForTopic(1).slides.length}'), findsOneWidget);
    await tester.tap(find.byTooltip('Next slide'));
    await tester.pumpAndSettle();
    expect(find.text('What is an Orientalist?'), findsOneWidget);
    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Profile').last);
    await tester.pumpAndSettle();
    expect(find.text('My Profile'), findsOneWidget);

    // Let the debounced save run.
    await tester.pump(const Duration(seconds: 1));
    expect(s.loggedIn, isTrue);
    expect(s.character, Character.tariq);
  });

  testWidgets('Personal Info renames the learner and closes cleanly', (tester) async {
    phone(tester);
    final s = await state();
    s.signIn(name: 'Tariq', email: 't@example.com');
    s.chooseCharacter(Character.tariq);
    await tester.pumpWidget(OrienQuestApp(state: s, content: content, narrator: Narrator()));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Profile').last);
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(
      find.text('Personal Info'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text('Personal Info'));
    await tester.pumpAndSettle();
    await tester.enterText(find.widgetWithText(TextField, 'Tariq'), 'Layla Scholar');
    await tester.tap(find.text('Save'));
    // The closing animation must not touch a disposed text controller.
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.text('Personal Info'), findsOneWidget); // back on the menu
    expect(s.name, 'Layla Scholar');
    await tester.pump(const Duration(seconds: 1));
  });

  testWidgets('answering a question shows instant feedback', (tester) async {
    phone(tester);
    final s = await state();
    s.signIn(name: 'Tariq', email: 't@example.com');
    s.chooseCharacter(Character.tariq);
    final q = content.questions.firstWhere((q) => q.id == 't1-q7');

    await tester.pumpWidget(
      AppScope(
        state: s,
        content: content,
        narrator: Narrator(),
        child: MaterialApp(
          theme: buildAppTheme(),
          home: QuizScreen(title: 'Topic 1', subtitle: 'Test', topic: 1, questions: [q]),
        ),
      ),
    );
    await tester.pump();
    expect(find.text('Question 1/1'), findsOneWidget);

    await tester.tap(find.text('Oxford')); // wrong: the answer is Columbia
    // Let the feedback panel finish sliding in.
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
    expect(find.text('Not quite'), findsOneWidget);
    expect(find.textContaining('Columbia'), findsWidgets);
    expect(s.hearts, AppState.maxHearts - 1);

    await tester.tap(find.byKey(const ValueKey('continue')));
    await tester.pumpAndSettle();
    expect(find.text('Almost There!'), findsOneWidget);

    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 1));
  });

  group('Timed and Untimed modes', () {
    Future<AppState> quiz(
      WidgetTester tester,
      List<String> ids, {
      bool timed = true,
      List<String> reserve = const [],
    }) async {
      phone(tester);
      final s = await state();
      s.signIn(name: 'Tariq', email: 't@example.com');
      s.chooseCharacter(Character.tariq);
      Question byId(String id) => content.questions.firstWhere((q) => q.id == id);
      await tester.pumpWidget(
        AppScope(
          state: s,
          content: content,
          narrator: Narrator(),
          child: MaterialApp(
            theme: buildAppTheme(),
            home: QuizScreen(
              title: 'Unit 1',
              subtitle: 'Test',
              topic: 1,
              timed: timed,
              questions: [for (final id in ids) byId(id)],
              reserve: [for (final id in reserve) byId(id)],
            ),
          ),
        ),
      );
      await tester.pump();
      return s;
    }

    Future<void> settle(WidgetTester tester) async {
      for (var i = 0; i < 10; i++) {
        await tester.pump(const Duration(milliseconds: 50));
      }
    }

    Future<void> tearDownQuiz(WidgetTester tester) async {
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 1));
    }

    test('every question gets 20–60 s in Timed mode', () {
      for (final q in content.questions) {
        final secs = questionTimeLimit(q).inSeconds;
        expect(secs, inInclusiveRange(20, 60), reason: q.id);
        expect(secs % 5, 0, reason: q.id);
      }
    });

    testWidgets('Timed mode: running out of time counts as wrong', (tester) async {
      final s = await quiz(tester, ['t1-q7']);
      final limit = questionTimeLimit(content.questions.firstWhere((q) => q.id == 't1-q7'));
      await tester.pump(limit + const Duration(milliseconds: 200));
      await settle(tester);
      expect(find.text('Time’s up!'), findsOneWidget);
      expect(s.hearts, AppState.maxHearts - 1);
      await tearDownQuiz(tester);
    });

    testWidgets('Untimed mode shows no countdown and never times out', (tester) async {
      final s = await quiz(tester, ['t1-q7'], timed: false);
      expect(find.text('Untimed'), findsOneWidget);
      await tester.pump(const Duration(minutes: 5));
      expect(find.text('Time’s up!'), findsNothing);
      expect(s.hearts, AppState.maxHearts);
      await tearDownQuiz(tester);
    });

    testWidgets('Second Chance forgives one wrong pick', (tester) async {
      final s = await quiz(tester, ['t1-q7'], timed: false);
      await tester.tap(find.byKey(const ValueKey('card-secondChance')));
      await tester.pump();
      expect(s.powerCards[PowerCard.secondChance], 0);

      await tester.tap(find.text('Oxford')); // wrong
      await settle(tester);
      expect(find.text('Not quite'), findsNothing);
      expect(s.hearts, AppState.maxHearts);

      await tester.ensureVisible(find.text('Columbia'));
      await tester.tap(find.text('Columbia')); // right
      await settle(tester);
      expect(find.text('+10 XP'), findsOneWidget);
      // Only one card per question.
      expect(s.powerCards[PowerCard.fiftyFifty], 1);
      await tearDownQuiz(tester);
    });

    testWidgets('Skip swaps in a spare question', (tester) async {
      final s = await quiz(tester, ['t1-q7'], reserve: ['t1-q1']);
      final spare = content.questions.firstWhere((q) => q.id == 't1-q1');
      await tester.tap(find.byKey(const ValueKey('card-skip')));
      await settle(tester);
      expect(s.powerCards[PowerCard.skip], 0);
      expect(find.text('Oxford'), findsNothing);
      expect(find.text(spare.correctText), findsOneWidget);
      expect(find.text('Question 1/1'), findsOneWidget);
      await tearDownQuiz(tester);
    });

    testWidgets('Skip is unavailable when it would leave nothing to score', (tester) async {
      final s = await quiz(tester, ['t1-q7']);
      await tester.tap(find.byKey(const ValueKey('card-skip')));
      await tester.pump();
      expect(s.powerCards[PowerCard.skip], 1);
      await tearDownQuiz(tester);
    });
  });
}
