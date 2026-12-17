import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../models/content.dart';
import '../../services/narrator.dart';
import '../../state/app_scope.dart';
import '../../state/app_state.dart';
import '../../theme/app_theme.dart';
import '../../widgets/common.dart';

/// Voice Audio player (AUDIO PAGE): narrates a topic's slide notes with
/// text-to-speech, with transcript and topic queue.
class AudioScreen extends StatefulWidget {
  const AudioScreen({super.key, required this.topic, this.dailyMission = false});

  final int topic;

  /// Opened from the Daily Voice Mission: finishing earns a Power Card.
  final bool dailyMission;

  @override
  State<AudioScreen> createState() => _AudioScreenState();
}

class _AudioScreenState extends State<AudioScreen>
    with SingleTickerProviderStateMixin {
  late int _topic = widget.topic;
  bool _showQueue = false;
  bool _shuffle = false;
  final Set<int> _credited = {};
  late final Narrator _narrator = AppScope.narratorOf(context);
  late final AnimationController _wave = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  );
  final _transcript = ScrollController();

  @override
  void initState() {
    super.initState();
    _narrator.rate = AppScope.read(context).narrationRate;
    _load(_topic);
    _narrator.addListener(_onNarrator);
  }

  @override
  void dispose() {
    _narrator.removeListener(_onNarrator);
    _narrator.stop();
    _wave.dispose();
    _transcript.dispose();
    super.dispose();
  }

  void _load(int topic) {
    final notes = AppScope.contentOf(context).notesForTopic(topic);
    _narrator.load(
      title: topicById(topic).title,
      topic: topic,
      chunks: Narrator.chunk(notes.paragraphs),
    );
  }

  void _onNarrator() {
    if (!mounted) return;
    if (_narrator.playing && !_wave.isAnimating) {
      _wave.repeat(reverse: true);
    } else if (!_narrator.playing && _wave.isAnimating) {
      _wave.stop();
    }
    // Halfway through counts as listening (for missions and badges).
    if (!_credited.contains(_topic) &&
        _narrator.chunks.isNotEmpty &&
        _narrator.index >= _narrator.chunks.length / 2) {
      _credited.add(_topic);
      AppScope.read(context).markListened(_topic);
    }
  }

  void _finished() {
    if (!mounted) return;
    final s = AppScope.read(context);
    if (!_credited.contains(_topic)) {
      _credited.add(_topic);
      s.markListened(_topic);
    }
    final key = 'dailyVoice@${s.todayKey}';
    if (widget.dailyMission && _topic == widget.topic && !s.isClaimed(key)) {
      final card = PowerCard.values[math.Random().nextInt(PowerCard.values.length)];
      s.claim(key, xpReward: 15, card: card);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Daily Voice Mission complete: +15 XP and a Power Card!')),
      );
    }
    if (_shuffle) {
      _switchTopic(math.Random().nextInt(topicCount) + 1, autoplay: true);
    }
  }

  void _toggle() {
    if (_narrator.playing) {
      _narrator.pause();
    } else {
      _narrator.play(onFinished: _finished);
      if (!_narrator.available) _unavailable();
    }
  }

  void _unavailable() {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Voice narration isn’t available on this device. You can still read the transcript.'),
      ),
    );
  }

  void _switchTopic(int topic, {bool autoplay = false}) {
    setState(() {
      _topic = topic;
      _showQueue = false;
    });
    _load(topic);
    if (autoplay) _narrator.play(onFinished: _finished);
  }

  void _skip(int delta) {
    final n = _narrator;
    final target = n.index + delta;
    if (target < 0) {
      if (_topic > 1) _switchTopic(_topic - 1, autoplay: n.playing);
      return;
    }
    if (target >= n.chunks.length) {
      if (_topic < topicCount) _switchTopic(_topic + 1, autoplay: n.playing);
      return;
    }
    n.seek(target, onFinished: _finished);
  }

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    return Scaffold(
      backgroundColor: AppColors.cocoa,
      body: PatternBackground(
        dark: true,
        child: SafeArea(
          child: ListenableBuilder(
            listenable: _narrator,
            builder: (context, _) {
              final n = _narrator;
              return ListView(
                padding: const EdgeInsets.fromLTRB(18, 8, 18, 24),
                children: [
                  Row(
                    children: [
                      _GlassIconButton(
                        icon: Icons.keyboard_arrow_down_rounded,
                        tooltip: 'Close',
                        onTap: () => Navigator.of(context).pop(),
                      ),
                      Expanded(
                        child: Column(
                          children: [
                            Text(
                              'OrienQuest',
                              style: TextStyle(
                                color: AppColors.goldLight.withValues(alpha: 0.7),
                                fontSize: 14,
                              ),
                            ),
                            const Text(
                              'Voice Audio',
                              style: TextStyle(
                                color: AppColors.goldLight,
                                fontSize: 24,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ],
                        ),
                      ),
                      _GlassIconButton(
                        icon: Icons.format_list_bulleted_rounded,
                        tooltip: 'Topic queue',
                        onTap: () => setState(() => _showQueue = !_showQueue),
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  Center(
                    child: Container(
                      width: 250,
                      height: 250,
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(30),
                        color: Colors.white.withValues(alpha: 0.12),
                        border: Border.all(color: AppColors.goldLight.withValues(alpha: 0.35)),
                        boxShadow: [
                          BoxShadow(
                            color: AppColors.gold.withValues(alpha: n.playing ? 0.45 : 0.2),
                            blurRadius: n.playing ? 34 : 18,
                          ),
                        ],
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(22),
                        child: Image.asset('assets/images/audio_art.png', fit: BoxFit.cover),
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Topic $_topic: ${topicById(_topic).short}',
                              style: const TextStyle(
                                color: AppColors.goldLight,
                                fontSize: 21,
                                fontWeight: FontWeight.w800,
                                height: 1.2,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              '${topicById(_topic).unitLabel} · Voice Note',
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: AppColors.goldLight.withValues(alpha: 0.75),
                                fontSize: 14,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 10),
                      _GlassIconButton(
                        icon: s.bookmarks.contains(_topic)
                            ? Icons.bookmark_rounded
                            : Icons.bookmark_border_rounded,
                        tooltip: 'Bookmark notes',
                        onTap: () => s.toggleBookmark(_topic),
                      ),
                    ],
                  ),
                  if (!n.available) ...[
                    const SizedBox(height: 10),
                    Text(
                      'Narration isn’t available on this device. Read along in the transcript below.',
                      style: TextStyle(color: AppColors.goldLight.withValues(alpha: 0.8)),
                    ),
                  ],
                  const SizedBox(height: 18),
                  AnimatedBuilder(
                    animation: _wave,
                    builder: (_, _) => SizedBox(
                      height: 70,
                      child: CustomPaint(
                        size: const Size(double.infinity, 70),
                        painter: _WavePainter(
                          progress: n.progress,
                          phase: _wave.value,
                          active: n.playing,
                        ),
                      ),
                    ),
                  ),
                  SliderTheme(
                    data: SliderTheme.of(context).copyWith(
                      activeTrackColor: AppColors.goldLight,
                      inactiveTrackColor: Colors.white.withValues(alpha: 0.2),
                      thumbColor: AppColors.goldLight,
                      overlayColor: AppColors.gold.withValues(alpha: 0.2),
                      trackHeight: 5,
                    ),
                    child: Slider(
                      value: n.chunks.isEmpty ? 0 : n.index.clamp(0, n.chunks.length - 1).toDouble(),
                      max: math.max(1, n.chunks.length - 1).toDouble(),
                      onChanged: (v) => n.seek(v.round(), onFinished: _finished),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 22),
                    child: Row(
                      children: [
                        Text(formatDuration(n.elapsed), style: _timeStyle),
                        const Spacer(),
                        Text(formatDuration(n.total), style: _timeStyle),
                      ],
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      IconButton(
                        tooltip: 'Shuffle topics',
                        onPressed: () => setState(() => _shuffle = !_shuffle),
                        icon: Icon(
                          Icons.shuffle_rounded,
                          color: _shuffle ? AppColors.gold : AppColors.goldLight.withValues(alpha: 0.6),
                          size: 28,
                        ),
                      ),
                      IconButton(
                        tooltip: 'Previous',
                        onPressed: () => _skip(-1),
                        icon: const Icon(Icons.skip_previous_rounded, color: AppColors.goldLight, size: 40),
                      ),
                      Semantics(
                        button: true,
                        label: n.playing ? 'Pause' : 'Play',
                        child: Bouncy(
                          onTap: _toggle,
                          child: Container(
                            width: 84,
                            height: 84,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              gradient: RadialGradient(
                                colors: [
                                  Colors.white.withValues(alpha: 0.3),
                                  Colors.white.withValues(alpha: 0.1),
                                ],
                              ),
                              border: Border.all(color: AppColors.goldLight.withValues(alpha: 0.5)),
                              boxShadow: [
                                BoxShadow(color: AppColors.gold.withValues(alpha: 0.3), blurRadius: 20),
                              ],
                            ),
                            child: Icon(
                              n.playing ? Icons.pause_rounded : Icons.play_arrow_rounded,
                              color: AppColors.goldLight,
                              size: 46,
                            ),
                          ),
                        ),
                      ),
                      IconButton(
                        tooltip: 'Next',
                        onPressed: () => _skip(1),
                        icon: const Icon(Icons.skip_next_rounded, color: AppColors.goldLight, size: 40),
                      ),
                      IconButton(
                        tooltip: 'Repeat',
                        onPressed: () => setState(() => n.repeat = !n.repeat),
                        icon: Icon(
                          Icons.repeat_rounded,
                          color: n.repeat ? AppColors.gold : AppColors.goldLight.withValues(alpha: 0.6),
                          size: 28,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.speed_rounded, color: AppColors.goldLight.withValues(alpha: 0.7), size: 20),
                      for (final r in const [(0.35, '0.75×'), (0.5, '1×'), (0.65, '1.25×')])
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 4),
                          child: ChoiceChip(
                            label: Text(r.$2),
                            selected: (n.rate - r.$1).abs() < 0.01,
                            onSelected: (_) {
                              n.setRate(r.$1);
                              s.setNarrationRate(r.$1);
                            },
                            showCheckmark: false,
                            selectedColor: AppColors.goldLight,
                            backgroundColor: Colors.white.withValues(alpha: 0.1),
                            side: BorderSide(color: AppColors.goldLight.withValues(alpha: 0.3)),
                            labelStyle: TextStyle(
                              color: (n.rate - r.$1).abs() < 0.01 ? AppColors.ink : AppColors.goldLight,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  _Segmented(
                    queue: _showQueue,
                    onChanged: (q) => setState(() => _showQueue = q),
                  ),
                  const SizedBox(height: 12),
                  if (_showQueue) _queue() else _transcriptView(n),
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  static final _timeStyle = TextStyle(color: AppColors.goldLight.withValues(alpha: 0.75), fontSize: 14);

  Widget _transcriptView(Narrator n) {
    return Container(
      height: 280,
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.goldLight.withValues(alpha: 0.2)),
      ),
      child: ListView.builder(
        controller: _transcript,
        padding: const EdgeInsets.all(14),
        itemCount: n.chunks.length,
        itemBuilder: (context, i) {
          final current = i == n.index;
          return InkWell(
            borderRadius: BorderRadius.circular(10),
            onTap: () => n.seek(i, onFinished: _finished),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: current ? AppColors.goldLight.withValues(alpha: 0.18) : null,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                n.chunks[i],
                style: TextStyle(
                  color: current ? Colors.white : AppColors.goldLight.withValues(alpha: 0.75),
                  fontSize: 15,
                  height: 1.45,
                  fontWeight: current ? FontWeight.w700 : FontWeight.w400,
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _queue() {
    return Column(
      children: [
        for (var u = 1; u <= topicCount; u++)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Material(
              color: Colors.white.withValues(alpha: u == _topic ? 0.2 : 0.08),
              borderRadius: BorderRadius.circular(16),
              child: ListTile(
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                leading: CircleAvatar(
                  backgroundColor: u == _topic ? AppColors.gold : AppColors.cocoaLight,
                  child: Text(
                    '$u',
                    style: TextStyle(
                      color: u == _topic ? AppColors.ink : AppColors.goldLight,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                title: Text(
                  topicById(u).short,
                  style: const TextStyle(color: AppColors.goldLight, fontWeight: FontWeight.w700),
                ),
                trailing: Icon(
                  u == _topic && _narrator.playing ? Icons.graphic_eq_rounded : Icons.play_arrow_rounded,
                  color: AppColors.goldLight,
                ),
                onTap: () => _switchTopic(u, autoplay: true),
              ),
            ),
          ),
      ],
    );
  }
}

class _Segmented extends StatelessWidget {
  const _Segmented({required this.queue, required this.onChanged});
  final bool queue;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    Widget seg(String label, IconData icon, bool selected, bool value) => Expanded(
      child: GestureDetector(
        onTap: () => onChanged(value),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          height: 50,
          decoration: BoxDecoration(
            color: selected ? AppColors.goldLight : Colors.transparent,
            borderRadius: BorderRadius.circular(26),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, color: selected ? AppColors.ink : AppColors.goldLight),
              const SizedBox(width: 8),
              Text(
                label,
                style: TextStyle(
                  color: selected ? AppColors.ink : AppColors.goldLight,
                  fontWeight: FontWeight.w800,
                  fontSize: 16,
                ),
              ),
            ],
          ),
        ),
      ),
    );
    return Container(
      padding: const EdgeInsets.all(5),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(30),
        border: Border.all(color: AppColors.goldLight.withValues(alpha: 0.25)),
      ),
      child: Row(
        children: [
          seg('Transcript', Icons.chat_bubble_outline_rounded, !queue, false),
          seg('Topic Queue', Icons.queue_music_rounded, queue, true),
        ],
      ),
    );
  }
}

class _GlassIconButton extends StatelessWidget {
  const _GlassIconButton({required this.icon, required this.tooltip, required this.onTap});
  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Tooltip(
    message: tooltip,
    child: Material(
      color: Colors.white.withValues(alpha: 0.14),
      shape: CircleBorder(side: BorderSide(color: AppColors.goldLight.withValues(alpha: 0.3))),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: SizedBox(
          width: 54,
          height: 54,
          child: Icon(icon, color: AppColors.goldLight, size: 28),
        ),
      ),
    ),
  );
}

/// Waveform bars: played portion in cream, the rest in copper.
class _WavePainter extends CustomPainter {
  _WavePainter({required this.progress, required this.phase, required this.active});
  final double progress;
  final double phase;
  final bool active;

  @override
  void paint(Canvas canvas, Size size) {
    const bars = 48;
    final gap = size.width / bars;
    for (var i = 0; i < bars; i++) {
      final base = 0.25 + 0.75 * ((math.sin(i * 1.7) + math.sin(i * 0.53) + 2) / 4);
      final wobble = active ? 0.15 * math.sin(phase * math.pi * 2 + i) : 0.0;
      final h = size.height * (base + wobble).clamp(0.12, 1.0);
      final x = gap * i + gap / 2;
      final played = i / bars <= progress;
      final p = Paint()
        ..color = played ? AppColors.goldLight : const Color(0xFFB77945)
        ..strokeWidth = gap * 0.45
        ..strokeCap = StrokeCap.round;
      canvas.drawLine(
        Offset(x, size.height / 2 - h / 2),
        Offset(x, size.height / 2 + h / 2),
        p,
      );
    }
  }

  @override
  bool shouldRepaint(_WavePainter old) =>
      old.progress != progress || old.phase != phase || old.active != active;
}
