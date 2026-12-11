import 'package:material_ui/material_ui.dart';

import '../data/content_repository.dart';
import '../services/narrator.dart';
import 'app_state.dart';

/// Gives screens access to the learner state, course content and narrator.
/// Widgets that call [AppScope.of] rebuild when the state changes.
class AppScope extends InheritedNotifier<AppState> {
  const AppScope({
    super.key,
    required AppState state,
    required this.content,
    required this.narrator,
    required super.child,
  }) : super(notifier: state);

  final ContentRepository content;
  final Narrator narrator;

  static AppScope _scope(BuildContext context, {bool listen = true}) {
    final s = listen
        ? context.dependOnInheritedWidgetOfExactType<AppScope>()
        : context.getInheritedWidgetOfExactType<AppScope>();
    assert(s != null, 'No AppScope above this widget');
    return s!;
  }

  static AppState of(BuildContext context) => _scope(context).notifier!;

  static AppState read(BuildContext context) =>
      _scope(context, listen: false).notifier!;

  static ContentRepository contentOf(BuildContext context) =>
      _scope(context, listen: false).content;

  static Narrator narratorOf(BuildContext context) =>
      _scope(context, listen: false).narrator;
}
