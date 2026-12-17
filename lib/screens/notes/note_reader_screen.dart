import 'package:material_ui/material_ui.dart';

import '../../data/content_repository.dart';
import '../../models/content.dart';
import '../../state/app_scope.dart';
import '../../theme/app_theme.dart';
import '../../widgets/common.dart';
import '../audio/audio_screen.dart';
import '../play/quiz_launcher.dart';
import '../play/quiz_screen.dart';
import 'notes_poster_screen.dart';
import 'notes_screen.dart';

/// Reads one unit's notes as scannable section cards.
class NoteReaderScreen extends StatefulWidget {
  const NoteReaderScreen({
    super.key,
    required this.unit,
    this.initialSection,
    this.highlight = '',
  });

  final int unit;
  final String? initialSection;
  final String highlight;

  @override
  State<NoteReaderScreen> createState() => _NoteReaderScreenState();
}

class _NoteReaderScreenState extends State<NoteReaderScreen> {
  final _scroll = ScrollController();
  final _keys = <int, GlobalKey>{};
  bool _marked = false;

  /// The topic (game level) this unit belongs to.
  int get _topic => topicOfUnit(widget.unit);

  @override
  void initState() {
    super.initState();
    _scroll.addListener(_checkRead);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final sections = AppScope.contentOf(context).notesFor(widget.unit).sections;
      final at = sections.indexWhere((sec) => sec.heading == widget.initialSection);
      final k = at < 0 ? null : _keys[at];
      if (k?.currentContext != null) {
        Scrollable.ensureVisible(
          k!.currentContext!,
          duration: const Duration(milliseconds: 400),
          alignment: 0.05,
        );
      }
      _checkRead();
    });
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  /// Counts the note as read once the learner is halfway through it.
  void _checkRead() {
    if (_marked || !_scroll.hasClients) return;
    final p = _scroll.position;
    if (p.maxScrollExtent <= 0 || p.pixels >= p.maxScrollExtent * 0.5) {
      _marked = true;
      AppScope.read(context).markNoteRead(_topic);
    }
  }

  void _openPoster() => Navigator.of(context).push(
    MaterialPageRoute(builder: (_) => NotesPosterScreen(unit: widget.unit)),
  );

  void _playQuiz() {
    final s = AppScope.read(context);
    if (s.isUnlocked(_topic)) {
      startTopicQuiz(context, _topic);
      return;
    }
    // Locked units: a heart-free practice round on this unit's questions.
    final pool = AppScope.contentOf(context).questionsForUnit(widget.unit);
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => QuizScreen(
          title: 'Unit ${widget.unit} Practice',
          subtitle: unitTopics[widget.unit]!,
          practice: true,
          questions: ContentRepository.buildSession(pool, practiceSessionLength),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final notes = AppScope.contentOf(context).notesFor(widget.unit);
    final saved = s.bookmarks.contains(_topic);
    final words = notes.sections.fold<int>(
      0,
      (n, sec) => n + sec.items.fold<int>(0, (m, i) => m + i.text.split(' ').length),
    );
    final minutes = (words / 200).ceil();
    final unlocked = s.isUnlocked(_topic);

    return Scaffold(
      body: PatternBackground(
        child: CustomScrollView(
          controller: _scroll,
          slivers: [
            SliverAppBar(
              pinned: true,
              backgroundColor: AppColors.cream.withValues(alpha: 0.96),
              surfaceTintColor: Colors.transparent,
              title: Text(
                'Unit ${widget.unit} Notes',
                style: const TextStyle(fontWeight: FontWeight.w800),
              ),
              actions: [
                IconButton(
                  tooltip: 'Unit poster',
                  icon: const Icon(Icons.image_rounded),
                  onPressed: _openPoster,
                ),
                IconButton(
                  tooltip: 'Listen',
                  icon: const Icon(Icons.headphones_rounded),
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => AudioScreen(topic: _topic)),
                  ),
                ),
                IconButton(
                  tooltip: saved ? 'Remove bookmark' : 'Bookmark',
                  icon: Icon(
                    saved ? Icons.bookmark_rounded : Icons.bookmark_border_rounded,
                    color: AppColors.goldDeep,
                  ),
                  onPressed: () => s.toggleBookmark(_topic),
                ),
              ],
            ),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 6, 16, 10),
                child: GlassPanel(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'UNIT ${widget.unit} · QNR 2043 ORIENTALISM',
                        style: TextStyle(
                          color: AppColors.goldLight.withValues(alpha: 0.85),
                          fontSize: 12,
                          letterSpacing: 1,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        notes.title,
                        style: const TextStyle(
                          fontFamily: AppText.serif,
                          color: AppColors.goldLight,
                          fontSize: 24,
                          fontWeight: FontWeight.w700,
                          height: 1.15,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 14,
                        children: [
                          _meta(Icons.segment_rounded, '${notes.sections.length} sections'),
                          _meta(Icons.schedule_rounded, '~$minutes min read'),
                          if (s.notesEverRead.contains(_topic))
                            _meta(Icons.check_circle_rounded, 'Read'),
                        ],
                      ),
                      const SizedBox(height: 12),
                      TactileButton(
                        key: const ValueKey('open-poster'),
                        label: 'Unit Poster',
                        icon: Icons.image_rounded,
                        style: TactileStyle.cream,
                        height: 42,
                        fontSize: 15.5,
                        onPressed: _openPoster,
                      ),
                    ],
                  ),
                ),
              ),
            ),
            // Built eagerly (not lazily) so search results can scroll to any
            // section.
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 0),
              sliver: SliverToBoxAdapter(
                child: Column(
                  children: [
                    for (var i = 0; i < notes.sections.length; i++)
                      Padding(
                        key: _keys.putIfAbsent(i, GlobalKey.new),
                        padding: const EdgeInsets.only(bottom: 12),
                        child: _SectionCard(
                          section: notes.sections[i],
                          index: i,
                          highlight: widget.highlight,
                        ),
                      ),
                  ],
                ),
              ),
            ),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 36),
                child: CreamCard(
                  child: Column(
                    children: [
                      Image.asset('assets/images/mascot_pencil.png', height: 80),
                      const SizedBox(height: 6),
                      const Text(
                        'Ready to test yourself?',
                        style: TextStyle(fontSize: 19, fontWeight: FontWeight.w800),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        unlocked
                            ? 'Play the Topic $_topic level to earn XP and stars.'
                            : 'This level is still locked, so you’ll play a practice round with Unit ${widget.unit}’s questions.',
                        textAlign: TextAlign.center,
                        style: const TextStyle(color: AppColors.inkSoft),
                      ),
                      const SizedBox(height: 14),
                      TactileButton(
                        key: const ValueKey('play-unit-quiz'),
                        label: 'Play Quiz for this Unit',
                        icon: Icons.sports_esports_rounded,
                        onPressed: _playQuiz,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _meta(IconData icon, String text) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Icon(icon, size: 16, color: AppColors.goldLight),
      const SizedBox(width: 4),
      Text(text, style: const TextStyle(color: AppColors.goldLight, fontSize: 13)),
    ],
  );
}

class _SectionCard extends StatelessWidget {
  const _SectionCard({
    required this.section,
    required this.index,
    required this.highlight,
  });

  final NoteSection section;
  final int index;
  final String highlight;

  @override
  Widget build(BuildContext context) {
    return CreamCard(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 28,
                height: 28,
                alignment: Alignment.center,
                margin: const EdgeInsets.only(right: 10, top: 1),
                decoration: const BoxDecoration(
                  color: AppColors.cocoaLight,
                  shape: BoxShape.circle,
                ),
                child: Text(
                  '${index + 1}',
                  style: const TextStyle(color: AppColors.goldLight, fontWeight: FontWeight.w800),
                ),
              ),
              Expanded(
                child: Text(
                  section.heading,
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                    height: 1.3,
                    color: AppColors.cocoaLight,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          for (final item in section.items)
            if (item.kind == NoteItemKind.arabic)
              Container(
                width: double.infinity,
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.parchment,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.line),
                ),
                child: Text(
                  item.text,
                  textDirection: TextDirection.rtl,
                  textAlign: TextAlign.right,
                  style: const TextStyle(fontSize: 18, height: 1.8),
                ),
              )
            else
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Padding(
                      padding: EdgeInsets.only(top: 8, right: 10),
                      child: Icon(Icons.circle, size: 7, color: AppColors.gold),
                    ),
                    Expanded(
                      child: HighlightText(
                        text: item.text,
                        query: highlight,
                        style: const TextStyle(fontSize: 15.5, height: 1.55, color: AppColors.ink),
                      ),
                    ),
                  ],
                ),
              ),
        ],
      ),
    );
  }
}
