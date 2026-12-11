import 'dart:math';

import 'package:flutter_apps_rahman_pro_1/data/content_repository.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late ContentRepository content;

  setUpAll(() async {
    content = await ContentRepository.load();
  });

  test('question bank has every question from the nine papers', () {
    // 40 + 40 + 60 + 60 + 50 + 40 + 40 + 40 + 50
    expect(content.questions, hasLength(420));
    expect(content.questions.map((q) => q.id).toSet(), hasLength(420));
  });

  test('every question is a well-formed four-option item', () {
    for (final q in content.questions) {
      expect(q.options, hasLength(4), reason: q.id);
      expect(q.answer, inInclusiveRange(0, 3), reason: q.id);
      expect(q.text.trim(), isNotEmpty, reason: q.id);
      expect(q.options.every((o) => o.trim().isNotEmpty), isTrue, reason: q.id);
      expect(q.text, isNot(contains('Answer:')), reason: q.id);
    }
  });

  test('every unit has enough questions for a full level', () {
    for (var u = 1; u <= 15; u++) {
      expect(
        content.questionsForUnit(u).length,
        greaterThanOrEqualTo(10),
        reason: 'Unit $u',
      );
    }
  });

  test('question files map to their units', () {
    final byId = {for (final q in content.questions) q.id: q};
    expect(byId['t1-q1']!.unit, 1);
    expect(byId['t2-q1']!.unit, 2);
    expect([3, 4, 5], contains(byId['t3-5-q1']!.unit));
    expect([14, 15], contains(byId['t14-15-q1']!.unit));
    // Spot check against the paper: Topic 1, Q7 answer is C (Columbia).
    expect(byId['t1-q7']!.correctText, 'Columbia');
  });

  test('notes exist for all fifteen units', () {
    expect(content.notes, hasLength(15));
    for (final n in content.notes) {
      expect(n.sections, isNotEmpty, reason: 'Unit ${n.unit}');
      expect(n.paragraphs, isNotEmpty, reason: 'Unit ${n.unit}');
    }
  });

  test('sessions shuffle options but keep the right answer', () {
    final pool = content.questionsForUnit(1);
    final session = ContentRepository.buildSession(pool, 10, Random(1));
    expect(session, hasLength(10));
    for (final q in session) {
      final original = pool.firstWhere((p) => p.id == q.id);
      expect(q.correctText, original.correctText);
      expect(q.options.toSet(), original.options.toSet());
    }
  });

  test('search finds note passages', () {
    final hits = content.search('Edward Said');
    expect(hits, isNotEmpty);
    expect(hits.first.unit, 1);
  });

  test('supporting sentence comes from the right unit notes', () {
    final q = content.questions.firstWhere((q) => q.id == 't1-q12');
    final s = content.supportingSentence(q);
    expect(s, isNotNull);
    expect(s, contains('1769'));
  });
}
