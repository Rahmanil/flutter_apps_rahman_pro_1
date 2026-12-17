import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter_apps_rahman_pro_1/data/content_repository.dart';
import 'package:flutter_apps_rahman_pro_1/data/poster.dart';
import 'package:flutter_apps_rahman_pro_1/screens/notes/note_reader_screen.dart';
import 'package:flutter_apps_rahman_pro_1/screens/notes/notes_poster_screen.dart';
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

  group('poster content', () {
    test('every unit gets a poster built from its notes', () {
      for (var u = 1; u <= 15; u++) {
        final p = buildUnitPoster(content, u);
        expect(p.ideas.length, greaterThanOrEqualTo(2), reason: 'unit $u');
        expect(p.ideas.length, content.notesFor(u).sections.length, reason: 'unit $u');
        expect(p.timeline.length, lessThanOrEqualTo(posterMaxTimeline));
        expect(p.figures.length, lessThanOrEqualTo(posterMaxFigures));
        for (final i in p.ideas) {
          expect(i.point.length, lessThanOrEqualTo(posterPointLength), reason: 'unit $u');
          expect(i.heading, isNot(matches(RegExp(r'^\d'))), reason: 'unit $u');
        }
        // A timeline sentence must mention its own date.
        for (final t in p.timeline) {
          final key = RegExp(r'\d+').firstMatch(t.when)?.group(0) ?? t.when.toLowerCase();
          expect(t.what.toLowerCase(), contains(key), reason: 'unit $u ${t.when}');
        }
      }
    });

    test('helpers tidy headings and shorten text cleanly', () {
      expect(tidyHeading('1.2 THE FACTORS'), 'The Factors');
      expect(tidyHeading('CRITICISM ON THE QURʾĀN: A HISTORICAL OVERVIEW'),
          'Criticism on the Qurʾān: a Historical Overview');
      expect(tidyHeading('(i) Hapax Legomenon of al-Kawthar'), 'Hapax Legomenon of al-Kawthar');
      expect(firstSentence('One idea. Two ideas.'), 'One idea.');
      final s = shorten('word ' * 50, 40);
      expect(s.length, lessThanOrEqualTo(40));
      expect(s, endsWith('…'));
      final around = shortenAround('${'word ' * 40}published in 1769 by Holdworth.', '1769', 60);
      expect(around, contains('1769'));
      expect(around, startsWith('…'));
      expect(around.length, lessThanOrEqualTo(60));
    });
  });

  group('poster screen', () {
    Future<void> pump(WidgetTester tester, Widget home) async {
      tester.view.physicalSize = const Size(1080, 2340);
      tester.view.devicePixelRatio = 2.75;
      addTearDown(tester.view.reset);
      SharedPreferences.setMockInitialValues({});
      final s = AppState(await SharedPreferences.getInstance());
      await tester.pumpWidget(
        AppScope(
          state: s,
          content: content,
          narrator: Narrator(),
          child: MaterialApp(theme: buildAppTheme(), home: home),
        ),
      );
      await tester.pumpAndSettle();
    }

    testWidgets('every unit’s poster lays out without errors', (tester) async {
      for (var u = 1; u <= 15; u++) {
        await pump(tester, NotesPosterScreen(unit: u));
        expect(find.text('Unit $u Poster'), findsOneWidget);
        expect(find.text('KEY IDEAS'), findsOneWidget);
        expect(tester.takeException(), isNull, reason: 'unit $u');
      }
    });

    testWidgets('the notes reader opens the poster', (tester) async {
      await pump(tester, const NoteReaderScreen(unit: 1));
      await tester.tap(find.byKey(const ValueKey('open-poster')));
      await tester.pumpAndSettle();
      expect(find.byType(NotesPosterScreen), findsOneWidget);
      expect(find.textContaining('Overview', findRichText: true), findsOneWidget);
    });

    testWidgets('the poster renders to a PNG image', (tester) async {
      await pump(tester, const NotesPosterScreen(unit: 1));
      final boundary = tester.renderObject<RenderRepaintBoundary>(
        find.ancestor(of: find.byType(PosterView), matching: find.byType(RepaintBoundary)).first,
      );
      final bytes = await tester.runAsync(() async {
        final image = await boundary.toImage(pixelRatio: 2);
        final data = await image.toByteData(format: ui.ImageByteFormat.png);
        expect(image.width, PosterView.width * 2);
        image.dispose();
        return data!.buffer.asUint8List();
      });
      // PNG signature.
      expect(bytes!.sublist(0, 4), [0x89, 0x50, 0x4E, 0x47]);
    });
  });
}
