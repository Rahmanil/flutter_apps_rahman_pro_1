// Builds assets/data/questions.json and assets/data/notes.json from text
// extracted out of the course PDFs.
//
// Usage (from the project root, with poppler's pdftotext on PATH):
//   pdftotext -enc UTF-8 "<pdf>" "<flow dir>/<name>.txt"          (per PDF)
//   pdftotext -enc UTF-8 -layout "<pdf>" "<layout dir>/<name>.txt" (questions)
//   dart run tool/build_content.dart <notesFlowDir> <questionsFlowDir> <questionsLayoutDir>
//
// The generated JSON is committed under assets/data, so the app itself never
// needs the PDFs or this script.
import 'dart:convert';
import 'dart:io';

void main(List<String> args) {
  if (args.length != 3) {
    stderr.writeln(
      'usage: dart run tool/build_content.dart <notesDir> <qFlowDir> <qLayoutDir>',
    );
    exit(64);
  }
  final notesDir = args[0], qFlowDir = args[1], qLayoutDir = args[2];
  Directory('assets/data').createSync(recursive: true);

  final questions = <Map<String, Object?>>[];
  for (final entry in _questionFiles.entries) {
    final flow = File('$qFlowDir/${entry.key}.txt').readAsStringSync();
    final layout = File('$qLayoutDir/${entry.key}.txt').readAsStringSync();
    final parsed = _parseQuestionFile(entry.key, flow, layout, entry.value);
    stdout.writeln('${entry.key}: ${parsed.length} questions');
    questions.addAll(parsed);
  }
  File('assets/data/questions.json').writeAsStringSync(
    const JsonEncoder.withIndent(' ').convert(questions),
  );

  final notes = <Map<String, Object?>>[];
  for (var unit = 1; unit <= 15; unit++) {
    final text = File('$notesDir/UNIT $unit.txt').readAsStringSync();
    final parsed = _parseNotes(unit, text);
    stdout.writeln(
      'UNIT $unit: ${(parsed['sections'] as List).length} sections',
    );
    notes.add(parsed);
  }
  File('assets/data/notes.json').writeAsStringSync(
    const JsonEncoder.withIndent(' ').convert(notes),
  );
}

/// Question file -> the units it covers.
const _questionFiles = {
  'QUESTION TOPIC 1': [1],
  'QUESTION TOPIC 2': [2],
  'QUESTION TOPIC 3-5': [3, 4, 5],
  'QUESTION TOPIC 6-8': [6, 7, 8],
  'QUESTION TOPIC 9-10': [9, 10],
  'QUESTION TOPIC 11': [11],
  'QUESTION TOPIC 12': [12],
  'QUESTION TOPIC 13': [13],
  'QUESTION TOPIC 14-15': [14, 15],
};

final _sectionLine = RegExp(
  r'^(?:(?:Part|Section) [A-I]:\s*)?'
  r'(Direct Questions?.*|Fill in the Blank.*|Years.*|Name.*|Question Choices.*|'
  r'Yes or No.*|True or Wrong.*|KBAT.*|Picture Questions?.*)$',
);

String _typeOf(String header) {
  final h = header.toLowerCase();
  if (h.startsWith('direct')) return 'Direct Question';
  if (h.startsWith('fill')) return 'Fill in the Blank';
  if (h.startsWith('years')) return 'Years';
  if (h.startsWith('name')) return 'Name';
  if (h.startsWith('question choices')) return 'Question Choices';
  if (h.startsWith('yes')) return 'Yes or No';
  if (h.startsWith('true')) return 'True or Wrong';
  if (h.startsWith('kbat')) return 'KBAT';
  if (h.startsWith('picture')) return 'Picture';
  return 'Direct Question';
}

String _clean(String s) => s
    .replaceAll('*', '')
    .replaceAll('­', '')
    .replaceAll(RegExp(r'\s+'), ' ')
    .trim();

List<Map<String, Object?>> _parseQuestionFile(
  String file,
  String flow,
  String layout,
  List<int> units,
) {
  // ---- answer key (separate-table files) -------------------------------
  final keyed = <int, String>{};
  final keyStart = layout.indexOf(RegExp(r'^\f?Answer Key', multiLine: true));
  if (keyStart >= 0) {
    final row = RegExp(r'^\s*Q?(\d{1,2})\s+((?:Direct|Fill|Years|Name|Choices|Question|Yes|True|KBAT|Picture)\D*?)\s+([A-D])(?:[\s;,.]|$)');
    for (final line in layout.substring(keyStart).split('\n')) {
      final m = row.firstMatch(line);
      if (m != null) keyed.putIfAbsent(int.parse(m[1]!), () => m[3]!);
    }
  }

  // ---- linearise the question body with section / caption markers -------
  var body = flow;
  final ak = body.indexOf(RegExp(r'^\f?Answer Key', multiLine: true));
  if (ak >= 0) body = body.substring(0, ak);
  final buf = StringBuffer();
  var section = 'Direct Question';
  var seenFirst = false;
  for (final raw in body.split(RegExp(r'[\n\f]'))) {
    final line = raw
        .replaceAll('*', '')
        .replaceAll(RegExp(r'Page \d+ of \d+'), '')
        .trim();
    if (line.isEmpty) continue;
    if (line.startsWith('QNR 2043')) continue;
    final sec = _sectionLine.firstMatch(line);
    if (sec != null && line.length < 90) {
      section = _typeOf(sec[1]!);
      buf.write(' ⟦SEC:$section⟧ ');
      continue;
    }
    final startsQuestion = RegExp(r'^Q?\d+\.\s').hasMatch(line);
    if (!seenFirst && !startsQuestion) continue; // title block
    seenFirst = true;
    // A picture caption is a short standalone line with no end punctuation.
    if (section == 'Picture' &&
        !startsQuestion &&
        !RegExp(r'^[A-D]\.\s').hasMatch(line) &&
        !line.contains(' A. ') &&
        line.length < 70 &&
        !RegExp(r'[?.:;,]$').hasMatch(line)) {
      buf.write(' ⟦CAP:$line⟧ ');
      continue;
    }
    buf.write(' $line ');
  }
  final text = buf.toString();

  // ---- split into numbered questions, in order ---------------------------
  final starts = <int>[];
  var from = 0;
  for (var n = 1;; n++) {
    final m = RegExp('(?:^|\\s)Q?$n\\.\\s').allMatches(text, from).firstOrNull;
    if (m == null) break;
    starts.add(m.start);
    from = m.end;
  }

  final out = <Map<String, Object?>>[];
  var currentType = 'Direct Question';
  // Markers in the preamble (before Q1) set the first section.
  for (final m in RegExp(r'⟦SEC:([^⟧]+)⟧')
      .allMatches(text.substring(0, starts.isEmpty ? 0 : starts.first))) {
    currentType = m[1]!;
  }
  String? pendingCaption;

  for (var i = 0; i < starts.length; i++) {
    final number = i + 1;
    var block = text.substring(
      starts[i],
      i + 1 < starts.length ? starts[i + 1] : text.length,
    );
    final type = currentType;
    var caption = pendingCaption;
    pendingCaption = null;
    // A section marker, or a caption with no options after it, sits at the
    // end of this block and belongs to the next question.
    for (final m in RegExp(r'⟦(SEC|CAP):([^⟧]+)⟧').allMatches(block)) {
      if (m[1] == 'SEC') currentType = m[2]!;
      if (m[1] == 'CAP') {
        final rest = block.substring(m.end);
        if (RegExp(r'(?:^|\s)A\.\s').hasMatch(rest)) {
          caption = _clean(m[2]!);
        } else {
          pendingCaption = _clean(m[2]!);
        }
      }
    }
    block = block.replaceAll(RegExp(r'⟦[^⟧]*⟧'), ' ');
    block = block.replaceFirst(RegExp('^\\s*Q?$number\\.\\s'), '');

    String? answer;
    String? inlineNote;
    final inline = RegExp(r'Answer:\s*([A-D])\b\s*(?:\((.*)\))?').firstMatch(block);
    if (inline != null) {
      answer = inline[1];
      inlineNote = inline[2] == null ? null : _clean(inline[2]!);
      block = block.substring(0, inline.start);
    }
    answer ??= keyed[number];

    // Options: last " D. ", then the last " C. " before it, and so on.
    final idx = <int>[];
    var end = block.length;
    for (final letter in ['D', 'C', 'B', 'A']) {
      final re = RegExp('(?:^|\\s)$letter\\.\\s');
      final ms = re.allMatches(block.substring(0, end)).toList();
      if (ms.isEmpty) break;
      idx.insert(0, ms.last.start);
      end = ms.last.start;
    }
    if (idx.length != 4 || answer == null) {
      stderr.writeln('!! $file Q$number unparsed (answer=$answer): $block');
      continue;
    }
    final stem = _formatStem(_clean(block.substring(0, idx[0])));
    final options = <String>[];
    for (var k = 0; k < 4; k++) {
      final seg = block.substring(idx[k], k < 3 ? idx[k + 1] : block.length);
      options.add(_clean(seg.replaceFirst(RegExp(r'^\s*[A-D]\.\s'), '')));
    }
    out.add({
      'id': '${file.replaceAll('QUESTION TOPIC ', 't')}-q$number',
      'source': file,
      'number': number,
      'units': units,
      'type': type,
      'question': stem,
      'picture': ?caption,
      'options': options,
      'answer': 'ABCD'.indexOf(answer),
      'note': ?inlineNote,
    });
  }
  _assignUnits(out, units);
  return out;
}

/// Put "i. … ii. …" statement lists on their own lines.
String _formatStem(String s) => s
    .replaceAll(' • ', ' ')
    .replaceAll('• ', '')
    .replaceAllMapped(
      RegExp(r'\s(i{1,3}|iv|v)\.\s'),
      (m) => '\n${m[1]}. ',
    );

/// For files that span several units, give each question one unit. A
/// question that names "Unit N" goes there; the rest are dealt round-robin
/// in order so every unit gets a mix of question types.
void _assignUnits(List<Map<String, Object?>> qs, List<int> units) {
  if (units.length == 1) {
    for (final q in qs) {
      q['unit'] = units.first;
    }
    return;
  }
  var rr = 0;
  for (final q in qs) {
    final m = RegExp(r'\bUnits? (\d{1,2})\b').firstMatch(q['question'] as String);
    final named = m == null ? null : int.parse(m[1]!);
    if (named != null && units.contains(named)) {
      q['unit'] = named;
    } else {
      q['unit'] = units[rr % units.length];
      rr++;
    }
  }
}

// ---------------------------------------------------------------- notes ---

final _bullet = RegExp(r'^[^\sA-Za-z0-9]{0,2}•\s*');
final _bidiControls = RegExp(
  '[${String.fromCharCode(0x200E)}${String.fromCharCode(0x200F)}'
  '${String.fromCharCode(0x202A)}-${String.fromCharCode(0x202E)}'
  '${String.fromCharCode(0x2066)}-${String.fromCharCode(0x2069)}]',
);
final _arabicChar = RegExp('[${String.fromCharCode(0x0600)}-${String.fromCharCode(0x06FF)}'
    '${String.fromCharCode(0xFB50)}-${String.fromCharCode(0xFDFF)}'
    '${String.fromCharCode(0xFE70)}-${String.fromCharCode(0xFEFF)}]');

/// Notes are slide decks: each page repeats a running heading, then bullets.
/// Sections are cut at running-heading changes and at numbered subheadings
/// (e.g. "2.1.1. John of Damascus …").
Map<String, Object?> _parseNotes(int unit, String text) {
  final pages = text
      .replaceAll(_bidiControls, '')
      .replaceAll('\r', '')
      .replaceAll('\f', '\n')
      .split(RegExp(r'\n\s*PAGE\s*\n\s*\d+\s*\n'));
  final sections = <Map<String, Object?>>[];
  String? unitTitle;
  String? lastRunning;

  List<Map<String, String>> currentItems() =>
      sections.last['items'] as List<Map<String, String>>;

  // A line that opens two or more pages is a running heading, whatever its
  // case ("The Process of Collection & Codifications").
  final openers = <String, int>{};
  for (final page in pages) {
    final first = page
        .split('\n')
        .map((l) => l.trim())
        .where((l) => l.isNotEmpty && l != 'ORIENTALISM' && !l.startsWith('QNR 2043'))
        .firstOrNull;
    if (first != null && !_bullet.hasMatch(first)) {
      openers[first] = (openers[first] ?? 0) + 1;
    }
  }
  bool isRunning(String l) =>
      (openers[l] ?? 0) >= 2 || (l.length < 70 && l == l.toUpperCase());

  for (final page in pages) {
    final lines = page
        .split('\n')
        .map((l) => l.trim())
        .where((l) => l != 'ORIENTALISM' && !l.startsWith('QNR 2043'))
        .toList();
    var i = 0;
    while (i < lines.length && lines[i].isEmpty) {
      i++;
    }
    final headingLines = <String>[];
    while (i < lines.length &&
        lines[i].isNotEmpty &&
        !_bullet.hasMatch(lines[i]) &&
        headingLines.length < 3 &&
        isRunning(lines[i])) {
      headingLines.add(lines[i]);
      i++;
    }
    final running = headingLines.isEmpty ? lastRunning : _titleFix(headingLines.join(' '));

    final blocks = <String>[];
    final cur = StringBuffer();
    void flush() {
      final t = cur.toString().replaceAll(RegExp(r'\s+'), ' ').trim();
      if (t.isNotEmpty) blocks.add(t);
      cur.clear();
    }

    for (; i < lines.length; i++) {
      final l = lines[i];
      if (l.isEmpty) continue;
      if (_bullet.hasMatch(l)) {
        flush();
        cur.write(l.replaceFirst(_bullet, ''));
      } else {
        final s = cur.toString();
        cur.write(s.endsWith('-') && !s.endsWith(' -') ? l : ' $l');
      }
    }
    flush();
    if (blocks.isEmpty) continue;

    unitTitle ??= running;
    if (running != null && running != lastRunning) {
      sections.add({'heading': running, 'items': <Map<String, String>>[]});
    } else if (sections.isEmpty) {
      sections.add({'heading': 'Introduction', 'items': <Map<String, String>>[]});
    }
    lastRunning = running;

    var firstOnPage = true;
    for (final b in blocks) {
      final isArabic = _arabicChar.allMatches(b).length > b.length * 0.6;
      final isSub = !isArabic &&
          b.length < 120 &&
          RegExp(r'^(\d+(\.\s?\d+)*\.?|\([a-z]\)|[a-z]\))\s').hasMatch(b) &&
          !b.endsWith('.') &&
          !b.endsWith(':') &&
          !RegExp(r'^\d+\.\s').hasMatch(b); // "1. The Quraysh…" is a list item
      if (isSub) {
        // A subheading starts a new section unless the current one is empty.
        if (currentItems().isNotEmpty) {
          sections.add({'heading': b, 'items': <Map<String, String>>[]});
        } else {
          sections.last['heading'] = b;
        }
        firstOnPage = false;
        continue;
      }
      final items = currentItems();
      // A bullet cut mid-sentence by a page break continues on the next page,
      // and a stray bullet before a lowercase word ("• in 1769. …") continues
      // the previous text; list markers such as "ii." or "a)" do not.
      final continues = RegExp('^[a-z]').hasMatch(b) &&
          !RegExp(r'^([ivxl]+\.|[a-z][.)])\s').hasMatch(b);
      if (!isArabic &&
          items.isNotEmpty &&
          items.last['kind'] == 'text' &&
          (continues ||
              (firstOnPage &&
                  !RegExp('[.:;!?”")]\$').hasMatch(items.last['text']!)))) {
        items.last['text'] = '${items.last['text']} $b';
      } else {
        items.add({'kind': isArabic ? 'arabic' : 'text', 'text': b});
      }
      firstOnPage = false;
    }
  }
  sections.removeWhere((s) => (s['items'] as List).isEmpty);
  return {
    'unit': unit,
    'title': unitTitle ?? 'Unit $unit',
    'sections': sections,
  };
}

String _titleFix(String s) => s
    .replaceAll('QURĀN', 'QURʾĀN')
    .replaceAll(RegExp(r'\s+'), ' ')
    .replaceAll('PERSPECTIVEA', 'PERSPECTIVE') // stray footnote marker
    .trim();
