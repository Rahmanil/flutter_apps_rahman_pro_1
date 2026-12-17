import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'data/content_repository.dart';
import 'screens/auth/login_screen.dart';
import 'screens/character/character_select_screen.dart';
import 'screens/shell/main_shell.dart';
import 'services/narrator.dart';
import 'state/app_scope.dart';
import 'state/app_state.dart';
import 'theme/app_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final prefs = await SharedPreferences.getInstance();
  final content = await ContentRepository.load();
  final state = AppState(prefs);
  // Saves are debounced; write them out before the app is backgrounded or
  // closed so the last few seconds of progress are not lost.
  AppLifecycleListener(
    onStateChange: (lifecycle) {
      if (lifecycle != AppLifecycleState.resumed) state.flush();
    },
  );
  runApp(
    OrienQuestApp(
      state: state,
      content: content,
      narrator: Narrator(),
    ),
  );
}

class OrienQuestApp extends StatelessWidget {
  const OrienQuestApp({
    super.key,
    required this.state,
    required this.content,
    required this.narrator,
  });

  final AppState state;
  final ContentRepository content;
  final Narrator narrator;

  @override
  Widget build(BuildContext context) {
    return AppScope(
      state: state,
      content: content,
      narrator: narrator,
      child: MaterialApp(
        title: 'OrienQuest',
        debugShowCheckedModeBanner: false,
        theme: buildAppTheme(),
        builder: (context, child) => _PhoneFrame(child: child!),
        home: const RootGate(),
      ),
    );
  }
}

/// Picks the first screen: log in, then choose a character, then the app.
class RootGate extends StatelessWidget {
  const RootGate({super.key});

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final Widget page;
    if (!s.loggedIn) {
      page = const LoginScreen(key: ValueKey('login'));
    } else if (s.character == null) {
      page = const CharacterSelectScreen(key: ValueKey('character'));
    } else {
      page = const MainShell(key: ValueKey('shell'));
    }
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 450),
      switchInCurve: Curves.easeOutCubic,
      child: page,
    );
  }
}

/// On wide screens (web / desktop), keeps the app at phone proportions on a
/// cocoa backdrop, like the design boards.
class _PhoneFrame extends StatelessWidget {
  const _PhoneFrame({required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    if (size.width <= 600) return child;
    final frameHeight = (size.height - 24).clamp(0.0, 900.0);
    return ColoredBox(
      color: AppColors.cocoa,
      child: Center(
        child: Container(
          width: 430,
          height: frameHeight,
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(36),
            border: Border.all(color: const Color(0x66E9C987), width: 2),
            boxShadow: const [
              BoxShadow(color: Color(0x66000000), blurRadius: 40),
            ],
          ),
          child: MediaQuery(
            data: MediaQuery.of(context).copyWith(
              size: Size(430, frameHeight),
            ),
            child: child,
          ),
        ),
      ),
    );
  }
}
