import 'package:material_ui/material_ui.dart';

import '../../models/content.dart';
import '../../state/app_scope.dart';
import '../../state/app_state.dart';
import '../../theme/app_theme.dart';
import '../../widgets/common.dart';

/// "Sharing Corner" tab: learners share tips, summaries, reflections and
/// questions tagged by topic. Posts are stored on this device.
class SharingCornerScreen extends StatefulWidget {
  const SharingCornerScreen({super.key});

  @override
  State<SharingCornerScreen> createState() => _SharingCornerScreenState();
}

class _SharingCornerScreenState extends State<SharingCornerScreen> {
  int? _topic;
  bool _mine = false;
  PostKind? _kind;

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final posts = s.posts
        .where((p) =>
            (_topic == null || p.topic == _topic) &&
            (!_mine || p.mine) &&
            (_kind == null || p.kind == _kind))
        .toList();

    return Scaffold(
      backgroundColor: Colors.transparent,
      floatingActionButtonLocation: FloatingActionButtonLocation.startFloat,
      floatingActionButton: Padding(
        padding: const EdgeInsets.only(bottom: 84),
        child: FloatingActionButton.extended(
          heroTag: 'new-post',
          backgroundColor: AppColors.cocoaLight,
          foregroundColor: AppColors.goldLight,
          onPressed: () => showNewPostSheet(context),
          icon: const Icon(Icons.edit_rounded),
          label: const Text('New Post', style: TextStyle(fontWeight: FontWeight.w800)),
        ),
      ),
      body: PatternBackground(
        child: SafeArea(
          bottom: false,
          child: CustomScrollView(
            slivers: [
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
                  child: GlassPanel(
                    child: Row(
                      children: [
                        const Icon(Icons.forum_rounded, color: AppColors.goldLight, size: 44),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Sharing Corner',
                                style: TextStyle(
                                  fontFamily: AppText.serif,
                                  color: AppColors.goldLight,
                                  fontSize: 28,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              Text(
                                'Share study tips, summaries and questions',
                                style: TextStyle(color: AppColors.goldLight.withValues(alpha: 0.9), fontSize: 14),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              SliverToBoxAdapter(
                child: SizedBox(
                  height: 48,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    children: [
                      _chip('All', _topic == null && !_mine && _kind == null, () => setState(() {
                        _topic = null;
                        _mine = false;
                        _kind = null;
                      })),
                      _chip('My Posts', _mine, () => setState(() => _mine = !_mine)),
                      for (final k in PostKind.values)
                        _chip(k.label, _kind == k, () => setState(() => _kind = _kind == k ? null : k)),
                      for (var u = 1; u <= topicCount; u++)
                        _chip('Topic $u', _topic == u, () => setState(() => _topic = _topic == u ? null : u)),
                    ],
                  ),
                ),
              ),
              if (posts.isEmpty)
                const SliverToBoxAdapter(
                  child: Padding(
                    padding: EdgeInsets.all(36),
                    child: Text(
                      'No posts here yet. Be the first to share something!',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: AppColors.inkSoft, fontSize: 15),
                    ),
                  ),
                ),
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 6, 16, 170),
                sliver: SliverList.builder(
                  itemCount: posts.length,
                  itemBuilder: (context, i) => Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: PostCard(post: posts[i]),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _chip(String label, bool selected, VoidCallback onTap) => Padding(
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
}

String timeAgo(DateTime t, DateTime now) {
  final d = now.difference(t);
  if (d.inMinutes < 1) return 'just now';
  if (d.inMinutes < 60) return '${d.inMinutes}m ago';
  if (d.inHours < 24) return '${d.inHours}h ago';
  if (d.inDays < 7) return '${d.inDays}d ago';
  return '${t.day}/${t.month}/${t.year}';
}

Color kindColor(PostKind k) => switch (k) {
  PostKind.tip => const Color(0xFF2F8A62),
  PostKind.summary => const Color(0xFF3B78B5),
  PostKind.reflection => const Color(0xFF8A5CC9),
  PostKind.question => const Color(0xFFC9782F),
};

class PostCard extends StatelessWidget {
  const PostCard({super.key, required this.post, this.inDetail = false});
  final Post post;
  final bool inDetail;

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final color = kindColor(post.kind);
    return CreamCard(
      padding: const EdgeInsets.fromLTRB(14, 12, 8, 6),
      onTap: inDetail
          ? null
          : () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => PostDetailScreen(post: post)),
            ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CharacterAvatar(asset: post.avatar, size: 40),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      post.mine ? '${post.author} (you)' : post.author,
                      style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
                    ),
                    Text(
                      timeAgo(post.at, s.now),
                      style: const TextStyle(color: AppColors.inkSoft, fontSize: 12.5),
                    ),
                  ],
                ),
              ),
              if (post.mine)
                PopupMenuButton<String>(
                  tooltip: 'Post options',
                  icon: const Icon(Icons.more_vert_rounded, color: AppColors.inkSoft),
                  onSelected: (_) async {
                    final ok = await showDialog<bool>(
                      context: context,
                      builder: (d) => AlertDialog(
                        backgroundColor: AppColors.creamLight,
                        title: const Text('Delete this post?'),
                        actions: [
                          TextButton(onPressed: () => Navigator.of(d).pop(false), child: const Text('Cancel')),
                          TextButton(
                            onPressed: () => Navigator.of(d).pop(true),
                            child: const Text('Delete', style: TextStyle(color: AppColors.wrong)),
                          ),
                        ],
                      ),
                    );
                    if (ok == true) {
                      s.deletePost(post);
                      if (inDetail && context.mounted) Navigator.of(context).pop();
                    }
                  },
                  itemBuilder: (_) => const [PopupMenuItem(value: 'delete', child: Text('Delete'))],
                ),
            ],
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 6,
            children: [
              _Tag(text: post.kind.label, color: color),
              _Tag(text: 'Topic ${post.topic}', color: AppColors.goldDeep),
            ],
          ),
          const SizedBox(height: 8),
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: Text(
              post.text,
              maxLines: inDetail ? null : 6,
              overflow: inDetail ? null : TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 15, height: 1.45),
            ),
          ),
          Row(
            children: [
              TextButton.icon(
                onPressed: () => s.toggleLike(post),
                icon: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 200),
                  transitionBuilder: (c, a) => ScaleTransition(scale: a, child: c),
                  child: Icon(
                    post.likedByMe ? Icons.thumb_up_alt_rounded : Icons.thumb_up_alt_outlined,
                    key: ValueKey(post.likedByMe),
                    color: post.likedByMe ? AppColors.goldDeep : AppColors.inkSoft,
                  ),
                ),
                label: Text(
                  '${post.likes}',
                  style: TextStyle(
                    color: post.likedByMe ? AppColors.goldDeep : AppColors.inkSoft,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              TextButton.icon(
                onPressed: inDetail
                    ? null
                    : () => Navigator.of(context).push(
                        MaterialPageRoute(builder: (_) => PostDetailScreen(post: post)),
                      ),
                icon: const Icon(Icons.mode_comment_outlined, color: AppColors.inkSoft),
                label: Text(
                  '${post.comments.length}',
                  style: const TextStyle(color: AppColors.inkSoft, fontWeight: FontWeight.w800),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Tag extends StatelessWidget {
  const _Tag({required this.text, required this.color});
  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
    decoration: BoxDecoration(
      color: color.withValues(alpha: 0.12),
      borderRadius: BorderRadius.circular(10),
      border: Border.all(color: color.withValues(alpha: 0.4)),
    ),
    child: Text(text, style: TextStyle(color: color, fontSize: 12, fontWeight: FontWeight.w800)),
  );
}

class PostDetailScreen extends StatefulWidget {
  const PostDetailScreen({super.key, required this.post});
  final Post post;

  @override
  State<PostDetailScreen> createState() => _PostDetailScreenState();
}

class _PostDetailScreenState extends State<PostDetailScreen> {
  final _comment = TextEditingController();

  @override
  void dispose() {
    _comment.dispose();
    super.dispose();
  }

  void _send() {
    final t = _comment.text.trim();
    if (t.isEmpty) return;
    AppScope.read(context).addComment(widget.post, t);
    _comment.clear();
    FocusScope.of(context).unfocus();
  }

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final post = widget.post;
    return Scaffold(
      appBar: AppBar(
        backgroundColor: AppColors.cream,
        title: const Text('Discussion', style: TextStyle(fontWeight: FontWeight.w800)),
      ),
      body: PatternBackground(
        child: Column(
          children: [
            Expanded(
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  PostCard(post: post, inDetail: true),
                  const SizedBox(height: 14),
                  Text(
                    post.comments.isEmpty ? 'No comments yet' : 'Comments (${post.comments.length})',
                    style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
                  ),
                  const SizedBox(height: 8),
                  for (final c in post.comments)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: CreamCard(
                        padding: const EdgeInsets.all(12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Text(c.author, style: const TextStyle(fontWeight: FontWeight.w800)),
                                const SizedBox(width: 8),
                                Text(
                                  timeAgo(c.at, s.now),
                                  style: const TextStyle(color: AppColors.inkSoft, fontSize: 12),
                                ),
                              ],
                            ),
                            const SizedBox(height: 4),
                            Text(c.text, style: const TextStyle(height: 1.4)),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ),
            SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 6, 12, 10),
                child: Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _comment,
                        minLines: 1,
                        maxLines: 4,
                        maxLength: 300,
                        textCapitalization: TextCapitalization.sentences,
                        decoration: const InputDecoration(
                          hintText: 'Write a comment…',
                          counterText: '',
                        ),
                        onSubmitted: (_) => _send(),
                      ),
                    ),
                    const SizedBox(width: 8),
                    IconButton.filled(
                      tooltip: 'Send comment',
                      style: IconButton.styleFrom(backgroundColor: AppColors.cocoaLight),
                      onPressed: _send,
                      icon: const Icon(Icons.send_rounded, color: AppColors.goldLight),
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

Future<void> showNewPostSheet(BuildContext context, {int? topic}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppColors.creamLight,
    showDragHandle: true,
    builder: (_) => _NewPostSheet(initialTopic: topic ?? AppScope.read(context).currentTopic),
  );
}

class _NewPostSheet extends StatefulWidget {
  const _NewPostSheet({required this.initialTopic});
  final int initialTopic;

  @override
  State<_NewPostSheet> createState() => _NewPostSheetState();
}

class _NewPostSheetState extends State<_NewPostSheet> {
  late int _topic = widget.initialTopic;
  PostKind _kind = PostKind.tip;
  final _text = TextEditingController();

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ready = _text.text.trim().length >= 10;
    return Padding(
      padding: EdgeInsets.fromLTRB(20, 0, 20, 20 + MediaQuery.viewInsetsOf(context).bottom),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Share with learners', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: [
                for (final k in PostKind.values)
                  ChoiceChip(
                    label: Text(k.label),
                    selected: _kind == k,
                    onSelected: (_) => setState(() => _kind = k),
                    showCheckmark: false,
                    selectedColor: kindColor(k),
                    labelStyle: TextStyle(
                      color: _kind == k ? Colors.white : AppColors.ink,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<int>(
              initialValue: _topic,
              decoration: const InputDecoration(labelText: 'Topic tag'),
              items: [
                for (var u = 1; u <= topicCount; u++)
                  DropdownMenuItem(
                    value: u,
                    child: Text('Topic $u · ${topicById(u).short}', overflow: TextOverflow.ellipsis),
                  ),
              ],
              isExpanded: true,
              onChanged: (v) => setState(() => _topic = v ?? _topic),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _text,
              minLines: 4,
              maxLines: 8,
              maxLength: 600,
              textCapitalization: TextCapitalization.sentences,
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(
                hintText: switch (_kind) {
                  PostKind.tip => 'A study tip that helped you…',
                  PostKind.summary => 'Summarise a key idea in your own words…',
                  PostKind.reflection => 'What did this topic make you think about?',
                  PostKind.question => 'Ask other learners a question…',
                },
              ),
            ),
            const SizedBox(height: 8),
            TactileButton(
              label: 'Share Post',
              icon: Icons.send_rounded,
              onPressed: ready
                  ? () {
                      AppScope.read(context).addPost(
                        topic: _topic,
                        kind: _kind,
                        text: _text.text.trim(),
                      );
                      Navigator.of(context).pop();
                    }
                  : null,
            ),
          ],
        ),
      ),
    );
  }
}
