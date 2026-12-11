import 'package:flutter_apps_rahman_pro_1/data/content_repository.dart';
import 'package:flutter_apps_rahman_pro_1/main.dart';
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
    expect(find.text('Learning Path'), findsOneWidget);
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
}
