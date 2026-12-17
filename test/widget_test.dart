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

  testWidgets('log in, choose a character and reach the Play Game home', (tester) async {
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
    // The learning path now lives on the Quest Map, not the home page.
    expect(find.text('Learning Path'), findsNothing);
    await tester.tap(find.text('Continue: Unit 1'));
    await tester.pump(); // The map pulses forever, so it never settles.
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('LEARNING PATH'), findsOneWidget);
    expect(find.text('Level 1: ${unitTopics[1]}'), findsOneWidget);
    await tester.tap(find.byTooltip('Back'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    for (final tab in ['Play Game', 'Note', 'Mission', 'Sharing', 'Profile']) {
      expect(find.text(tab), findsWidgets);
    }

    await tester.tap(find.text('Note').last);
    await tester.pumpAndSettle();
    expect(find.text('Study Notes'), findsOneWidget);

    await tester.tap(find.text('Mission').last);
    await tester.pumpAndSettle();
    expect(find.text('Complete 1 Quiz Today'), findsOneWidget);

    await tester.tap(find.text('Profile').last);
    await tester.pumpAndSettle();
    expect(find.text('My Profile'), findsOneWidget);

    // Let the debounced save run.
    await tester.pump(const Duration(seconds: 1));
    expect(s.loggedIn, isTrue);
    expect(s.character, Character.tariq);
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
          home: QuizScreen(title: 'Unit 1', subtitle: 'Test', unit: 1, questions: [q]),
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
              unit: 1,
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
