import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../data/poster.dart';
import '../../state/app_scope.dart';
import '../../theme/app_theme.dart';
import '../../widgets/app_logo.dart';
import '../../widgets/common.dart';

/// Desktop systems can't share image files, so the poster is saved to the
/// Downloads folder there instead.
bool get _savesToFile =>
    !kIsWeb &&
    switch (defaultTargetPlatform) {
      TargetPlatform.windows || TargetPlatform.linux || TargetPlatform.macOS => true,
      _ => false,
    };

/// A one-page visual summary of a unit's notes that can be shared or saved
/// as an image.
class NotesPosterScreen extends StatefulWidget {
  const NotesPosterScreen({super.key, required this.unit});
  final int unit;

  @override
  State<NotesPosterScreen> createState() => _NotesPosterScreenState();
}

class _NotesPosterScreenState extends State<NotesPosterScreen> {
  final _poster = GlobalKey();
  final _button = GlobalKey();
  bool _busy = false;

  String get _fileName => 'OrienQuest-Unit-${widget.unit}-Poster.png';

  /// Renders the poster at 3x its on-screen size, whatever the screen width.
  Future<Uint8List> _capture() async {
    final boundary = _poster.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    final image = await boundary.toImage(pixelRatio: 3);
    try {
      final data = await image.toByteData(format: ui.ImageByteFormat.png);
      return data!.buffer.asUint8List();
    } finally {
      image.dispose();
    }
  }

  Future<void> _export(UnitPoster p) async {
    setState(() => _busy = true);
    final messenger = ScaffoldMessenger.of(context);
    try {
      final bytes = await _capture();
      if (_savesToFile) {
        final dir = await getDownloadsDirectory() ?? await getApplicationDocumentsDirectory();
        final file = File('${dir.path}${Platform.pathSeparator}$_fileName');
        await file.writeAsBytes(bytes);
        messenger.showSnackBar(SnackBar(content: Text('Poster saved to ${file.path}')));
      } else {
        final box = _button.currentContext?.findRenderObject() as RenderBox?;
        await SharePlus.instance.share(
          ShareParams(
            files: [XFile.fromData(bytes, mimeType: 'image/png', name: _fileName)],
            fileNameOverrides: [_fileName],
            text: 'My OrienQuest summary of Unit ${p.unit}: ${p.topic}',
            // Needed on iPad, where the share sheet is a popover.
            sharePositionOrigin: box == null ? null : box.localToGlobal(Offset.zero) & box.size,
          ),
        );
      }
    } catch (e) {
      messenger.showSnackBar(SnackBar(content: Text('Couldn’t export the poster ($e).')));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = buildUnitPoster(AppScope.contentOf(context), widget.unit);
    return Scaffold(
      appBar: AppBar(
        backgroundColor: AppColors.cream,
        surfaceTintColor: Colors.transparent,
        title: Text('Unit ${widget.unit} Poster', style: const TextStyle(fontWeight: FontWeight.w800)),
      ),
      body: PatternBackground(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(14, 12, 14, 24),
          child: Center(
            // Fixed design width, scaled down on narrow screens, so the
            // exported image looks the same on every device.
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: RepaintBoundary(
                key: _poster,
                child: PosterView(poster: p),
              ),
            ),
          ),
        ),
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
          child: TactileButton(
            key: _button,
            label: _busy
                ? 'Preparing…'
                : (_savesToFile ? 'Save Poster' : 'Share or Save Poster'),
            icon: _savesToFile ? Icons.download_rounded : Icons.ios_share_rounded,
            onPressed: _busy ? null : () => _export(p),
          ),
        ),
      ),
    );
  }
}

/// The poster itself, drawn at a fixed 380-point width.
class PosterView extends StatelessWidget {
  const PosterView({super.key, required this.poster});
  final UnitPoster poster;

  static const width = 380.0;

  @override
  Widget build(BuildContext context) {
    final p = poster;
    // Self-contained text styling, so the exported image never depends on
    // what the poster happens to be placed inside.
    return Material(
      type: MaterialType.transparency,
      textStyle: const TextStyle(color: AppColors.ink, fontSize: 13, decoration: TextDecoration.none),
      child: _body(p),
    );
  }

  Widget _body(UnitPoster p) {
    return Container(
      width: width,
      decoration: BoxDecoration(
        color: AppColors.creamLight,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppColors.gold, width: 2),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _Banner(poster: p),
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 16, 18, 4),
            child: Row(
              children: [
                _Stat(icon: Icons.segment_rounded, text: '${p.ideas.length} sections'),
                _Stat(icon: Icons.schedule_rounded, text: '~${p.readMinutes} min read'),
                _Stat(icon: Icons.quiz_outlined, text: '${p.questionCount} questions'),
              ],
            ),
          ),
          _Panel(
            icon: Icons.lightbulb_rounded,
            title: 'Key Ideas',
            child: Column(
              children: [
                for (var i = 0; i < p.ideas.length; i++)
                  _Idea(number: i + 1, heading: p.ideas[i].heading, point: p.ideas[i].point),
              ],
            ),
          ),
          if (p.timeline.isNotEmpty)
            _Panel(
              icon: Icons.history_edu_rounded,
              title: 'Timeline',
              child: Column(
                children: [
                  for (var i = 0; i < p.timeline.length; i++)
                    _TimelineEntry(
                      when: p.timeline[i].when,
                      what: p.timeline[i].what,
                      last: i == p.timeline.length - 1,
                    ),
                ],
              ),
            ),
          if (p.figures.isNotEmpty)
            _Panel(
              icon: Icons.groups_rounded,
              title: 'Key Figures',
              child: Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  for (final f in p.figures)
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                      decoration: BoxDecoration(
                        color: AppColors.parchment,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: AppColors.line),
                      ),
                      child: Text(f, style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700)),
                    ),
                ],
              ),
            ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 18),
            color: AppColors.parchment,
            child: const Text(
              'Summarised from the QNR 2043 Orientalism course notes · OrienQuest',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 11, color: AppColors.inkSoft, fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }
}

class _Banner extends StatelessWidget {
  const _Banner({required this.poster});
  final UnitPoster poster;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.fromLTRB(18, 16, 18, 18),
    decoration: const BoxDecoration(
      gradient: LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [AppColors.cocoaLight, AppColors.cocoa],
      ),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const AppLogo(),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                'ORIENQUEST · QNR 2043\nUNIT ${poster.unit} OF 15',
                style: TextStyle(
                  color: AppColors.goldLight.withValues(alpha: 0.85),
                  fontSize: 11.5,
                  letterSpacing: 1.2,
                  height: 1.4,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Text(
          poster.topic,
          style: const TextStyle(
            fontFamily: AppText.serif,
            color: AppColors.goldLight,
            fontSize: 25,
            height: 1.15,
            fontWeight: FontWeight.w700,
          ),
        ),
        if (poster.blurb.isNotEmpty) ...[
          const SizedBox(height: 8),
          Text(
            poster.blurb,
            style: TextStyle(color: AppColors.goldLight.withValues(alpha: 0.9), fontSize: 13.5, height: 1.35),
          ),
        ],
      ],
    ),
  );
}

class _Stat extends StatelessWidget {
  const _Stat({required this.icon, required this.text});
  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) => Expanded(
    child: Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(icon, size: 15, color: AppColors.goldDeep),
        const SizedBox(width: 3),
        Flexible(
          child: Text(
            text,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 12, color: AppColors.inkSoft, fontWeight: FontWeight.w700),
          ),
        ),
      ],
    ),
  );
}

class _Panel extends StatelessWidget {
  const _Panel({required this.icon, required this.title, required this.child});
  final IconData icon;
  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(14, 12, 14, 0),
    child: Container(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.55),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 20, color: AppColors.goldDeep),
              const SizedBox(width: 6),
              Text(
                title.toUpperCase(),
                style: const TextStyle(
                  fontSize: 13,
                  letterSpacing: 1.1,
                  fontWeight: FontWeight.w800,
                  color: AppColors.cocoaLight,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          child,
        ],
      ),
    ),
  );
}

class _Idea extends StatelessWidget {
  const _Idea({required this.number, required this.heading, required this.point});
  final int number;
  final String heading;
  final String point;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 22,
          height: 22,
          alignment: Alignment.center,
          margin: const EdgeInsets.only(right: 8, top: 1),
          decoration: const BoxDecoration(color: AppColors.cocoaLight, shape: BoxShape.circle),
          child: Text(
            '$number',
            style: const TextStyle(color: AppColors.goldLight, fontSize: 12, fontWeight: FontWeight.w800),
          ),
        ),
        Expanded(
          child: Text.rich(
            TextSpan(
              children: [
                TextSpan(
                  text: '$heading\n',
                  style: const TextStyle(fontWeight: FontWeight.w800, color: AppColors.cocoaLight, fontSize: 14),
                ),
                TextSpan(text: point),
              ],
            ),
            style: const TextStyle(fontSize: 13, height: 1.4, color: AppColors.ink),
          ),
        ),
      ],
    ),
  );
}

class _TimelineEntry extends StatelessWidget {
  const _TimelineEntry({required this.when, required this.what, required this.last});
  final String when;
  final String what;
  final bool last;

  @override
  Widget build(BuildContext context) => IntrinsicHeight(
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(
          width: 18,
          child: Column(
            children: [
              Container(
                width: 12,
                height: 12,
                margin: const EdgeInsets.only(top: 3),
                decoration: BoxDecoration(
                  color: AppColors.gold,
                  shape: BoxShape.circle,
                  border: Border.all(color: AppColors.goldDeep, width: 2),
                ),
              ),
              if (!last)
                Expanded(child: Container(width: 2, color: AppColors.line)),
            ],
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Padding(
            padding: EdgeInsets.only(bottom: last ? 0 : 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  when,
                  style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14, color: AppColors.goldDeep),
                ),
                const SizedBox(height: 2),
                Text(what, style: const TextStyle(fontSize: 12.5, height: 1.35, color: AppColors.ink)),
              ],
            ),
          ),
        ),
      ],
    ),
  );
}
