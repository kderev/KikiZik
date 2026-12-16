import 'dart:async';

import '../models/music_models.dart';
import '../storage/listening_history.dart';

/// Measures media progress while the player is producing audio.
class ListeningRecorder {
  ListeningRecorder(this.history, {this.onQualified});

  final void Function(Track)? onQualified;
  int _generation = 0;

  final ListeningHistory history;
  final _clock = Stopwatch()..start();
  Track? _track;
  DateTime? _startedAt;
  Duration? _lastPosition;
  Duration _lastTick = Duration.zero;
  Duration _listened = Duration.zero;
  Duration _saved = Duration.zero;

  void start(Track track) {
    finish();
    _generation = history.generation;
    _track = track;
  }

  void sample(Duration position, {required bool playing}) {
    if (_track == null) return;
    if (_generation != history.generation) {
      _generation = history.generation;
      _resetEntry();
      _lastPosition = null;
    }
    if (!playing) {
      interrupt();
      return;
    }
    final tick = _clock.elapsed;
    final previous = _lastPosition;
    final elapsed = tick - _lastTick;
    _lastTick = tick;
    _lastPosition = position;
    if (previous == null || position <= previous) return;

    final advance = position - previous;
    // Allow normal decoder/event jitter while ignoring position jumps.
    if (advance > elapsed + const Duration(milliseconds: 350)) return;

    final now = DateTime.now();
    final startedAt = _startedAt;
    if (startedAt != null && listeningDay(startedAt) != listeningDay(now)) {
      _save();
      _resetEntry();
    }
    _startedAt ??= now;
    _listened += advance;
    if ((_saved == Duration.zero &&
            _listened >= ListeningHistory.minimumListen) ||
        _listened - _saved >= const Duration(seconds: 25)) {
      _save();
    }
  }

  void interrupt() {
    _lastPosition = null;
    _save();
  }

  void finish() {
    interrupt();
    _resetEntry();
    _track = null;
  }

  void _resetEntry() {
    _startedAt = null;
    _listened = Duration.zero;
    _saved = Duration.zero;
  }

  void _save() {
    final track = _track;
    final startedAt = _startedAt;
    if (track == null || startedAt == null || _listened <= _saved) return;
    if (_generation != history.generation ||
        _listened < ListeningHistory.minimumListen) {
      return;
    }
    if (_saved == Duration.zero) onQualified?.call(track);
    _saved = _listened;
    unawaited(
      history.save(
        ListeningEntry(track: track, startedAt: startedAt, listened: _listened),
      ),
    );
  }
}
