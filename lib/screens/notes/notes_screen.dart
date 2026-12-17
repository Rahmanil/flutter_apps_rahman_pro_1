import 'package:material_ui/material_ui.dart';

import '../../models/content.dart';
import '../../state/app_scope.dart';
import '../../theme/app_theme.dart';
import '../../widgets/common.dart';
import '../audio/audio_screen.dart';
import 'topic_notes_screen.dart';

/// "Notes" tab (NOTES PAGE): slide-poster study notes for the 9 topics.
class NotesScreen extends StatefulWidget {
  const NotesScreen({super.key});

  @override
  State<NotesScreen> createState() => _NotesScreenState();
}

enum _Filter { all, saved, unread }

class _NotesScreenState extends State<NotesScreen> {
  final _search = TextEditingController();
  String _query = '';
  _Filter _filter = _Filter.all;
  int? _expanded;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final content = AppScope.contentOf(context);
    final list = [
      for (final t in topics)
        if (switch (_filter) {
              _Filter.all => true,
              _Filter.saved => s.bookmarks.contains(t.id),
              _Filter.unread => !s.notesEverRead.contains(t.id),
        })
          t,
    ];
    final results = _query.length >= 2 ? content.search(_query) : null;

    return PatternBackground(
      child: SafeArea(
        bottom: false,
        child: CustomScrollView(
          slivers: [
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
                child: CreamCard(
                  color: const Color(0xFFF1E4CD),
                  padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
                  child: Row(
                    children: [
                      CharacterAvatar(asset: s.character!.avatar, size: 60),
                      const SizedBox(width: 14),
                      const Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'OrienQuest',
                              style: TextStyle(
                                color: AppColors.goldDeep,
                                fontWeight: FontWeight.w700,
                                fontSize: 16,
                              ),
                            ),
                            Text(
                              'Study Notes',
                              style: TextStyle(
                                fontFamily: AppText.serif,
                                fontSize: 32,
                                fontWeight: FontWeight.w700,
                                height: 1.1,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Column(
                        children: [
                          Text(
                            '${s.notesEverRead.length}/$topicCount',
                            style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 18),
                          ),
                          const Text('read', style: TextStyle(color: AppColors.inkSoft, fontSize: 12)),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
                child: TextField(
                  controller: _search,
                  onChanged: (v) => setState(() => _query = v.trim()),
                  textInputAction: TextInputAction.search,
                  decoration: InputDecoration(
                    hintText: 'Search topics or keywords…',
                    prefixIcon: const Icon(Icons.search_rounded, color: AppColors.inkSoft),
                    suffixIcon: _query.isEmpty
                        ? null
                        : IconButton(
                            tooltip: 'Clear search',
                            icon: const Icon(Icons.close_rounded),
                            onPressed: () => setState(() {
                              _search.clear();
                              _query = '';
                            }),
                          ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(28),
                      borderSide: const BorderSide(color: AppColors.line),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(28),
                      borderSide: const BorderSide(color: AppColors.line),
                    ),
                  ),
                ),
              ),
            ),
            if (results == null) ...[
              SliverToBoxAdapter(child: _filters()),
              if (list.isEmpty)
                const SliverToBoxAdapter(
                  child: Padding(
                    padding: EdgeInsets.all(32),
                    child: Text(
                      'No notes here yet. Tap the bookmark on a topic to save it.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: AppColors.inkSoft, fontSize: 15),
                    ),
                  ),
                ),
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 110),
                sliver: SliverList.builder(
                  itemCount: list.length,
                  itemBuilder: (context, i) {
                    final t = list[i];
                    return _TopicTile(
                      topic: t.id,
                      title: t.title,
                      expanded: _expanded == t.id,
                      onToggle: () => setState(
                        () => _expanded = _expanded == t.id ? null : t.id,
                      ),
                    );
                  },
                ),
              ),
            ] else
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 110),
                sliver: results.isEmpty
                    ? const SliverToBoxAdapter(
                        child: Padding(
                          padding: EdgeInsets.all(28),
                          child: Text(
                            'No matches in the notes.',
                            textAlign: TextAlign.center,
                            style: TextStyle(color: AppColors.inkSoft, fontSize: 15),
                          ),
                        ),
                      )
                    : SliverList.builder(
                        itemCount: results.length,
                        itemBuilder: (context, i) {
                          final r = results[i];
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 10),
                            child: CreamCard(
                              padding: const EdgeInsets.all(14),
                              onTap: () => Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder: (_) => TopicNotesScreen(
                                    topic: r.topic,
                                    initialSlide: r.slide,
                                  ),
                                ),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'TOPIC ${r.topic} · ${r.heading}',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w800,
                                      fontSize: 13,
                                      color: AppColors.goldDeep,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  HighlightText(text: r.excerpt, query: _query),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _filters() {
    Widget chip(String label, bool selected, VoidCallback onTap) => Padding(
      padding: const EdgeInsets.only(right: 8),
      child: ChoiceChip(
        label: Text(label),
        selected: selected,
        onSelected: (_) => onTap(),
        showCheckmark: false,
        selectedColor: AppColors.cocoaLight,
        backgroundColor: AppColors.creamLight,
        side: const BorderSide(color: AppColors.line),
        labelStyle: TextStyle(
          color: selected ? AppColors.goldLight : AppColors.ink,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
    return SizedBox(
      height: 48,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        children: [
          chip('All', _filter == _Filter.all, () => setState(() {
            _filter = _Filter.all;
          })),
          chip('★ Saved', _filter == _Filter.saved, () => setState(() => _filter = _Filter.saved)),
          chip('Unread', _filter == _Filter.unread, () => setState(() => _filter = _Filter.unread)),
        ],
      ),
    );
  }
}

class _TopicTile extends StatelessWidget {
  const _TopicTile({
    required this.topic,
    required this.title,
    required this.expanded,
    required this.onToggle,
  });

  final int topic;
  final String title;
  final bool expanded;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final saved = s.bookmarks.contains(topic);
    final read = s.notesEverRead.contains(topic);
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 250),
        decoration: BoxDecoration(
          gradient: expanded
              ? const LinearGradient(colors: [Color(0xFFFBF0D8), Color(0xFFF3DFB6)])
              : null,
          color: expanded ? null : AppColors.creamLight,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: expanded ? AppColors.gold : AppColors.line, width: expanded ? 1.5 : 1),
          boxShadow: [
            BoxShadow(
              color: (expanded ? AppColors.gold : AppColors.cocoa).withValues(alpha: expanded ? 0.3 : 0.07),
              blurRadius: expanded ? 14 : 8,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Column(
          children: [
            InkWell(
              borderRadius: BorderRadius.circular(18),
              onTap: onToggle,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 14, 8, 14),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        'TOPIC $topic: ${title.toUpperCase()}',
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 15,
                          height: 1.3,
                          letterSpacing: 0.2,
                        ),
                      ),
                    ),
                    if (read)
                      const Padding(
                        padding: EdgeInsets.only(left: 4),
                        child: Icon(Icons.check_circle_rounded, color: AppColors.correct, size: 20),
                      ),
                    IconButton(
                      tooltip: saved ? 'Remove bookmark' : 'Bookmark',
                      onPressed: () => s.toggleBookmark(topic),
                      icon: Icon(
                        saved ? Icons.bookmark_rounded : Icons.bookmark_border_rounded,
                        color: AppColors.goldDeep,
                      ),
                    ),
                    AnimatedRotation(
                      turns: expanded ? 0.25 : 0,
                      duration: const Duration(milliseconds: 200),
                      child: const Icon(Icons.chevron_right_rounded, color: AppColors.inkSoft),
                    ),
                  ],
                ),
              ),
            ),
            AnimatedCrossFade(
              duration: const Duration(milliseconds: 220),
              crossFadeState: expanded ? CrossFadeState.showSecond : CrossFadeState.showFirst,
              firstChild: const SizedBox(width: double.infinity),
              secondChild: Padding(
                padding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
                child: Row(
                  children: [
                    Expanded(
                      child: TactileButton(
                        label: 'Book',
                        icon: Icons.menu_book_outlined,
                        style: TactileStyle.cream,
                        height: 46,
                        fontSize: 17,
                        radius: 24,
                        onPressed: () => Navigator.of(context).push(
                          MaterialPageRoute(builder: (_) => TopicNotesScreen(topic: topic)),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TactileButton(
                        label: 'Voice',
                        icon: Icons.mic_none_rounded,
                        style: TactileStyle.cream,
                        height: 46,
                        fontSize: 17,
                        radius: 24,
                        onPressed: () => Navigator.of(context).push(
                          MaterialPageRoute(builder: (_) => AudioScreen(topic: topic)),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Text with case-insensitive matches of [query] highlighted.
class HighlightText extends StatelessWidget {
  const HighlightText({
    super.key,
    required this.text,
    required this.query,
    this.style = const TextStyle(fontSize: 14.5, height: 1.4, color: AppColors.ink),
  });

  final String text;
  final String query;
  final TextStyle style;

  @override
  Widget build(BuildContext context) {
    if (query.isEmpty) return Text(text, style: style);
    final lower = text.toLowerCase();
    final q = query.toLowerCase();
    final spans = <TextSpan>[];
    var at = 0;
    while (true) {
      final i = lower.indexOf(q, at);
      if (i < 0) {
        spans.add(TextSpan(text: text.substring(at)));
        break;
      }
      spans.add(TextSpan(text: text.substring(at, i)));
      spans.add(
        TextSpan(
          text: text.substring(i, i + q.length),
          style: const TextStyle(backgroundColor: Color(0xFFF7DE9C), fontWeight: FontWeight.w800),
        ),
      );
      at = i + q.length;
    }
    return Text.rich(TextSpan(children: spans), style: style);
  }
}
