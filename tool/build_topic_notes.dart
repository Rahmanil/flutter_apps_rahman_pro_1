// Converts the slide-poster notes (NOTES SLIDE POSTER/notes_data.js, the
// single hand-checked source for the 9 topic decks) into
// assets/data/topic_notes.json for the app.
//
//   dart run tool/build_topic_notes.dart "<path to notes_data.js>"
//
// notes_data.js is a JavaScript object literal (unquoted keys, comments,
// trailing commas), so it is rewritten into strict JSON first.
import 'dart:convert';
import 'dart:io';

void main(List<String> args) {
  if (args.length != 1) {
    stderr.writeln('usage: dart run tool/build_topic_notes.dart <notes_data.js>');
    exit(64);
  }
  final src = File(args.single).readAsStringSync();
  final start = src.indexOf('{');
  final end = src.lastIndexOf('}');
  final json = jsToJson(src.substring(start, end + 1));
  final data = jsonDecode(json) as Map<String, dynamic>;
  final topics = data['topics'] as List;
  if (topics.length != 9) throw StateError('expected 9 topics, got ${topics.length}');
  final out = File('assets/data/topic_notes.json');
  out.writeAsStringSync(const JsonEncoder.withIndent(' ').convert(data));
  final slides = topics.fold<int>(0, (n, t) => n + (t['slides'] as List).length);
  stdout.writeln('wrote ${out.path}: ${topics.length} topics, $slides slides');
}

/// Quotes bare keys, drops comments and trailing commas.
String jsToJson(String js) {
  final b = StringBuffer();
  var i = 0;
  final ident = RegExp(r'[A-Za-z_$][A-Za-z0-9_$]*');
  while (i < js.length) {
    final c = js[i];
    if (c == '"') {
      final j = _endOfString(js, i);
      b.write(js.substring(i, j));
      i = j;
    } else if (js.startsWith('//', i)) {
      i = js.indexOf('\n', i);
      if (i < 0) break;
    } else if (js.startsWith('/*', i)) {
      i = js.indexOf('*/', i) + 2;
    } else if (c == ',') {
      var k = i + 1;
      while (k < js.length && (js[k].trim().isEmpty || js.startsWith('//', k))) {
        if (js.startsWith('//', k)) {
          k = js.indexOf('\n', k);
        } else {
          k++;
        }
      }
      if (k < js.length && (js[k] == ']' || js[k] == '}')) {
        i++;
      } else {
        b.write(c);
        i++;
      }
    } else {
      final m = ident.matchAsPrefix(js, i);
      if (m != null) {
        var k = m.end;
        while (k < js.length && js[k].trim().isEmpty) {
          k++;
        }
        final word = m[0]!;
        if (k < js.length && js[k] == ':') {
          b.write('"$word"');
        } else {
          b.write(word);
        }
        i = m.end;
      } else {
        b.write(c);
        i++;
      }
    }
  }
  return b.toString();
}

int _endOfString(String s, int open) {
  var i = open + 1;
  while (i < s.length) {
    if (s[i] == r'\') {
      i += 2;
    } else if (s[i] == '"') {
      return i + 1;
    } else {
      i++;
    }
  }
  throw const FormatException('unterminated string');
}
