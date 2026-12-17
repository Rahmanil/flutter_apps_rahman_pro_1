import '../models/content.dart';
import 'content_repository.dart';

/// What a unit's summary poster shows. Everything comes from the course
/// notes and question bank, never written by hand, so the poster cannot
/// drift from the material it summarises.
class UnitPoster {
  const UnitPoster({
    required this.unit,
    required this.topic,
    required this.title,
    required this.blurb,
    required this.ideas,
    required this.timeline,
    required this.figures,
    required this.questionCount,
    required this.readMinutes,
  });

  final int unit;
  final String topic;
  final String title;
  final String blurb;

  /// One per note section: its heading and opening sentence.
  final List<({String heading, String point})> ideas;

  /// Dates from the unit's Years questions, each with the notes sentence
  /// that explains it.
  final List<({String when, String what})> timeline;

  /// People named in the unit's Name questions.
  final List<String> figures;

  final int questionCount;
  final int readMinutes;
}

/// Most entries a poster panel shows, so every poster fits one tall image.
const posterMaxTimeline = 4;
const posterMaxFigures = 6;
const posterPointLength = 170;

UnitPoster buildUnitPoster(ContentRepository content, int unit) {
  final notes = content.notesFor(unit);
  final questions = content.questionsForUnit(unit);
  final words = notes.paragraphs.fold<int>(0, (n, p) => n + p.split(' ').length);

  final ideas = <({String heading, String point})>[];
  for (final s in notes.sections) {
    final first = s.items
        .where((i) => i.kind == NoteItemKind.text && i.text.trim().length > 20)
        .firstOrNull;
    if (first == null) continue;
    final heading = tidyHeading(s.heading);
    ideas.add((
      // The first section usually repeats the unit title.
      heading: heading.toLowerCase() == tidyHeading(notes.title).toLowerCase() ? 'Overview' : heading,
      point: shorten(firstSentence(first.text), posterPointLength),
    ));
  }

  final timeline = <({String when, String what})>[];
  final seenWhen = <String>{};
  for (final q in questions.where((q) => q.type == 'Years')) {
    if (timeline.length == posterMaxTimeline) break;
    final when = q.correctText.trim();
    // Only real dates: answers like "Caliph Abū Bakr al-Ṣiddīq" are skipped.
    if (when.length > 28 || !seenWhen.add(when)) continue;
    final what = content.supportingSentence(q);
    // Keep the pair only if the sentence really is about this date.
    final key = RegExp(r'\d+').firstMatch(when)?.group(0) ?? when.toLowerCase();
    if (what == null || !what.toLowerCase().contains(key)) continue;
    timeline.add((when: when, what: shortenAround(what, key, 140)));
  }

  final figures = <String>[];
  for (final q in questions.where((q) => q.type == 'Name')) {
    final name = q.correctText.trim();
    if (name.length <= 40 && !figures.contains(name)) figures.add(name);
    if (figures.length == posterMaxFigures) break;
  }

  return UnitPoster(
    unit: unit,
    topic: unitTopics[unit] ?? notes.title,
    title: tidyHeading(notes.title),
    blurb: unitBlurbs[unit] ?? '',
    ideas: ideas,
    timeline: timeline,
    figures: figures,
    questionCount: questions.length,
    readMinutes: (words / 200).ceil(),
  );
}

/// "1.2 THE FACTORS" -> "The Factors"; mixed-case headings are kept, minus
/// any leading section number or "(i)" marker.
String tidyHeading(String h) {
  final text = h
      .replaceFirst(RegExp(r'^\s*\d+(\.\d+)*\.?\s+'), '')
      .replaceFirst(RegExp(r'^\s*\([ivx]+\)\s*', caseSensitive: false), '')
      .trim();
  if (text != text.toUpperCase()) return text;
  const small = {'a', 'an', 'and', 'as', 'at', 'by', 'for', 'in', 'of', 'on', 'or', 'the', 'to'};
  final words = text.toLowerCase().split(RegExp(r'\s+'));
  return [
    for (var i = 0; i < words.length; i++)
      if (i > 0 && small.contains(words[i]))
        words[i]
      else if (words[i].isEmpty)
        words[i]
      else
        words[i][0].toUpperCase() + words[i].substring(1),
  ].join(' ');
}

/// The first sentence of [text], or all of it if it has only one.
String firstSentence(String text) {
  final m = RegExp(r'^(.+?[.!?])(?=\s+[A-Z“"‘(])').firstMatch(text.trim());
  return (m?.group(1) ?? text).trim();
}

/// Like [shorten], but if [key] would be cut off, the excerpt starts a
/// little before it instead, so the part that matters stays in view.
String shortenAround(String text, String key, int max) {
  final t = text.trim();
  final short = shorten(t, max);
  final at = t.toLowerCase().indexOf(key.toLowerCase());
  if (at < 0 || short.toLowerCase().contains(key.toLowerCase())) return short;
  var start = (at - 50).clamp(0, t.length);
  final space = t.indexOf(' ', start);
  if (space >= 0 && space < at) start = space + 1;
  return '…${shorten(t.substring(start), max - 1)}';
}

/// Cuts [text] at a word boundary so it fits in [max] characters.
String shorten(String text, int max) {
  final t = text.trim();
  if (t.length <= max) return t;
  final cut = t.substring(0, max - 1);
  final space = cut.lastIndexOf(' ');
  return '${(space > max * 0.6 ? cut.substring(0, space) : cut).replaceFirst(RegExp(r'[\s,;:–-]+$'), '')}…';
}
