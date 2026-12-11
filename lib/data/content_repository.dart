import 'dart:convert';
import 'dart:math';

import 'package:flutter/services.dart';

import '../models/content.dart';

/// Loads the bundled notes and question bank and answers lookups on them.
class ContentRepository {
  ContentRepository._(this.questions, this.notes);

  static Future<ContentRepository> load([AssetBundle? bundle]) async {
    final b = bundle ?? rootBundle;
    final q = jsonDecode(await b.loadString('assets/data/questions.json'));
    final n = jsonDecode(await b.loadString('assets/data/notes.json'));
    return ContentRepository._(
      [for (final j in q as List) Question.fromJson(j as Map<String, dynamic>)],
      [for (final j in n as List) UnitNotes.fromJson(j as Map<String, dynamic>)],
    );
  }

  final List<Question> questions;
  final List<UnitNotes> notes;

  static const unitCount = 15;

  List<Question> questionsForUnit(int unit) =>
      questions.where((q) => q.unit == unit).toList();

  UnitNotes notesFor(int unit) => notes.firstWhere((n) => n.unit == unit);

  /// A quiz session of up to [count] questions from [pool], with each
  /// question's options shuffled so the answer letter can't be guessed.
  static List<Question> buildSession(
    List<Question> pool,
    int count, [
    Random? random,
  ]) {
    final rnd = random ?? Random();
    final picked = [...pool]..shuffle(rnd);
    return [
      for (final q in picked.take(count)) _shuffleOptions(q, rnd),
    ];
  }

  static Question _shuffleOptions(Question q, Random rnd) {
    final order = List.generate(q.options.length, (i) => i)..shuffle(rnd);
    return Question(
      id: q.id,
      unit: q.unit,
      type: q.type,
      text: q.text,
      options: [for (final i in order) q.options[i]],
      answer: order.indexOf(q.answer),
      picture: q.picture,
      note: q.note,
    );
  }

  /// The sentence in the unit's notes that best supports [q]'s answer, used
  /// for the "From the notes" explanation and the Hint power card.
  String? supportingSentence(Question q) {
    final words = _keywords('${q.text} ${q.correctText}');
    final answerWords = _keywords(q.correctText);
    if (words.isEmpty) return null;
    String? best;
    var bestScore = 0.0;
    for (final p in notesFor(q.unit).paragraphs) {
      for (final s in p.split(RegExp(r'(?<=[.!?])\s+(?=[A-Z“"‘])'))) {
        if (s.length < 25) continue;
        final sw = _keywords(s);
        var score = 0.0;
        for (final w in sw) {
          if (answerWords.contains(w)) {
            score += 2;
          } else if (words.contains(w)) {
            score += 1;
          }
        }
        score /= sqrt(sw.length + 4);
        if (score > bestScore) {
          bestScore = score;
          best = s;
        }
      }
    }
    if (best == null || bestScore < 1.2) return null;
    return best.length > 420 ? '${best.substring(0, 417)}…' : best;
  }

  /// Full-text search over the notes: (unit, section heading, excerpt).
  List<({int unit, String heading, String excerpt})> search(String query) {
    final q = query.trim().toLowerCase();
    if (q.length < 2) return const [];
    final out = <({int unit, String heading, String excerpt})>[];
    for (final n in notes) {
      for (final s in n.sections) {
        for (final i in s.items) {
          final t = i.text;
          final at = t.toLowerCase().indexOf(q);
          if (at < 0) continue;
          final start = max(0, at - 60);
          final end = min(t.length, at + q.length + 80);
          out.add((
            unit: n.unit,
            heading: s.heading,
            excerpt:
                '${start > 0 ? '…' : ''}${t.substring(start, end)}${end < t.length ? '…' : ''}',
          ));
          break;
        }
      }
    }
    return out;
  }

  static final _stop = {
    'the', 'and', 'that', 'this', 'with', 'from', 'which', 'what', 'were',
    'was', 'for', 'his', 'her', 'their', 'they', 'are', 'not', 'but', 'has',
    'have', 'had', 'been', 'into', 'its', 'who', 'whom', 'how', 'why', 'when',
    'according', 'notes', 'unit', 'based', 'did', 'does', 'also', 'than',
    'only', 'such', 'about', 'these', 'those', 'there', 'other', 'some',
    'would', 'could', 'should', 'being', 'between', 'during', 'after',
    'before', 'over', 'most', 'more', 'many', 'any', 'all', 'one', 'two',
    'following', 'statement', 'true', 'wrong', 'yes', 'section',
  };

  static Set<String> _keywords(String s) => {
    for (final m in RegExp(r"[\p{L}\p{N}ʾʿ'’-]+", unicode: true).allMatches(
      s.toLowerCase(),
    ))
      if (m[0]!.length > 2 && !_stop.contains(m[0])) m[0]!,
  };
}
