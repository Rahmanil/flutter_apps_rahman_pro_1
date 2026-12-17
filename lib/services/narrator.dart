import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_tts/flutter_tts.dart';

/// Text-to-speech narration for voice notes and read-aloud questions.
///
/// A "track" is a list of text chunks (sentences) read one after another,
/// so the player can show progress, skip and resume. If the platform has no
/// speech engine, [available] turns false and playback calls do nothing.
class Narrator extends ChangeNotifier {
  Narrator({FlutterTts Function()? factory}) : _factory = factory ?? FlutterTts.new;

  final FlutterTts Function() _factory;
  FlutterTts? _tts;
  bool available = true;

  String title = '';
  int? topic;
  List<String> chunks = const [];
  int index = 0;
  bool playing = false;
  bool repeat = false;
  double rate = 0.5;
  int _session = 0;

  Future<FlutterTts?> _engine() async {
    if (!available) return null;
    if (_tts != null) return _tts;
    try {
      final t = _factory();
      await t.awaitSpeakCompletion(true);
      await t.setLanguage('en-US');
      await t.setSpeechRate(rate);
      await t.setPitch(1.0);
      _tts = t;
      return t;
    } catch (e) {
      debugPrint('OrienQuest: text-to-speech unavailable ($e)');
      available = false;
      notifyListeners();
      return null;
    }
  }

  double get progress => chunks.isEmpty ? 0 : index / chunks.length;

  /// Rough elapsed / total durations from word counts, for the time labels.
  Duration get elapsed => _estimate(chunks.take(index));
  Duration get total => _estimate(chunks);

  Duration _estimate(Iterable<String> cs) {
    final words = cs.fold<int>(0, (n, c) => n + c.split(' ').length);
    final wps = 1.6 + rate * 2.2; // words per second at this rate
    return Duration(seconds: (words / wps).round());
  }

  /// Loads a new track without starting it.
  void load({required String title, required List<String> chunks, int? topic}) {
    if (this.topic == topic && this.title == title && chunks.length == this.chunks.length) {
      return;
    }
    stop();
    this.title = title;
    this.topic = topic;
    this.chunks = chunks;
    index = 0;
    notifyListeners();
  }

  Future<void> setRate(double r) async {
    rate = r;
    try {
      await _tts?.setSpeechRate(r);
    } catch (_) {}
    notifyListeners();
  }

  /// Plays from the current chunk. [onFinished] runs when the last chunk ends.
  Future<void> play({VoidCallback? onFinished}) async {
    final tts = await _engine();
    if (tts == null || chunks.isEmpty) return;
    if (index >= chunks.length) index = 0;
    playing = true;
    final session = ++_session;
    notifyListeners();
    while (playing && session == _session && index < chunks.length) {
      try {
        await tts.speak(chunks[index]);
      } catch (e) {
        debugPrint('OrienQuest: speak failed ($e)');
        playing = false;
        break;
      }
      if (!playing || session != _session) return;
      index++;
      if (index >= chunks.length) {
        onFinished?.call();
        if (repeat) {
          index = 0;
        } else {
          playing = false;
        }
      }
      notifyListeners();
    }
    notifyListeners();
  }

  Future<void> pause() async {
    playing = false;
    _session++;
    notifyListeners();
    try {
      await _tts?.stop();
    } catch (_) {}
  }

  Future<void> stop() async {
    await pause();
  }

  Future<void> seek(int i, {VoidCallback? onFinished}) async {
    final wasPlaying = playing;
    await pause();
    index = i.clamp(0, chunks.isEmpty ? 0 : chunks.length - 1);
    notifyListeners();
    if (wasPlaying) unawaited(play(onFinished: onFinished));
  }

  /// Reads a single piece of text (e.g. a quiz question) right away.
  Future<void> speakOnce(String text) async {
    await pause();
    final tts = await _engine();
    if (tts == null) return;
    try {
      await tts.speak(text);
    } catch (_) {}
  }

  /// Splits paragraphs into sentence-sized chunks for narration.
  static List<String> chunk(Iterable<String> paragraphs) {
    final out = <String>[];
    for (final p in paragraphs) {
      for (final s in p.split(RegExp(r'(?<=[.!?])\s+(?=[A-Z“"‘(])'))) {
        final t = s.trim();
        if (t.isEmpty) continue;
        if (out.isNotEmpty && out.last.length + t.length < 140) {
          out[out.length - 1] = '${out.last} $t';
        } else {
          out.add(t);
        }
      }
    }
    return out;
  }

  @override
  void dispose() {
    _session++;
    try {
      _tts?.stop();
    } catch (_) {}
    super.dispose();
  }
}
