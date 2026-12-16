import 'dart:async';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:media_kit/media_kit.dart' hide Track;

import '../models/music_models.dart';
import '../storage/local_library_store.dart';
import '../ytmusic/ytmusic_service.dart';
import 'listening_recorder.dart';

enum KikiZikRepeatMode {
  off,
  all,
  one;

  KikiZikRepeatMode get next => switch (this) {
    KikiZikRepeatMode.off => KikiZikRepeatMode.all,
    KikiZikRepeatMode.all => KikiZikRepeatMode.one,
    KikiZikRepeatMode.one => KikiZikRepeatMode.off,
  };
}

// Identity distinguishes two occurrences of the same track in a queue.
class _QueueItem {
  _QueueItem(this.track);
  final Track track;
}

/// Core audio playback & queue controller for KikiZik, powered by media_kit + YtMusicService.
class KikiZikPlayerController extends ChangeNotifier {
  KikiZikPlayerController({
    required this.ytMusic,
    required this.library,
    Player? player,
  }) : _player =
           player ??
           Player(configuration: const PlayerConfiguration(title: 'KikiZik')) {
    _volume = library.volume;
    _isMuted = _volume == 0;
    if (!_isMuted) _volumeBeforeMute = _volume;
    _repeatMode = KikiZikRepeatMode.values.firstWhere(
      (mode) => mode.name == library.repeatMode,
      orElse: () => KikiZikRepeatMode.off,
    );
    _bindStreams();
  }

  final YtMusicService ytMusic;
  final LocalLibraryStore library;
  final Player _player;

  late final _listening = ListeningRecorder(
    library.listeningHistory,
    onQualified: (track) => unawaited(library.recordPlay(track)),
  );
  int _pendingSeeks = 0;

  final List<StreamSubscription<dynamic>> _subscriptions = [];
  final Random _random = Random();

  final _queue = <_QueueItem>[];
  final _original = <_QueueItem>[];
  final _history = <_QueueItem>[];
  _QueueItem? _openedItem;
  Future<void> _volumeChanges = Future.value();
  int _currentIndex = -1;
  bool _isPlaying = false;
  bool _isBuffering = false;
  bool _isResolving = false;
  final positionNotifier = ValueNotifier(Duration.zero);
  final bufferedNotifier = ValueNotifier(Duration.zero);
  Duration _duration = Duration.zero;
  double _volume = 0.85;
  double _volumeBeforeMute = 0.85;
  bool _isMuted = false;
  bool _shuffleEnabled = false;
  KikiZikRepeatMode _repeatMode = KikiZikRepeatMode.off;
  AudioStreamInfo? _currentStream;
  String? _errorMessage;

  int _requestToken = 0;
  bool _handlingCompletion = false;
  bool _disposed = false;

  @override
  void notifyListeners() {
    if (_disposed) return;
    super.notifyListeners();
  }

  List<Track> get queue => List.unmodifiable(_queue.map((item) => item.track));
  int get currentIndex => _currentIndex;
  Track? get currentTrack =>
      (_currentIndex >= 0 && _currentIndex < _queue.length)
      ? _queue[_currentIndex].track
      : null;

  bool get isPlaying => _isPlaying;
  bool get isBuffering => _isBuffering || _isResolving;
  bool get isResolving => _isResolving;
  Duration get position => positionNotifier.value;
  Duration get duration => _duration;
  Duration get buffered => bufferedNotifier.value;
  double get volume => _isMuted ? 0.0 : _volume;
  bool get isMuted => _isMuted;
  bool get shuffleEnabled => _shuffleEnabled;
  KikiZikRepeatMode get repeatMode => _repeatMode;
  AudioStreamInfo? get currentStream => _currentStream;
  String? get errorMessage => _errorMessage;

  List<AudioDevice> get audioDevices => _player.state.audioDevices;
  AudioDevice get audioDevice => _player.state.audioDevice;
  Future<void> setAudioDevice(AudioDevice device) =>
      _player.setAudioDevice(device);

  bool get hasPrevious =>
      _queue.isNotEmpty &&
      (_history.isNotEmpty ||
          _currentIndex > 0 ||
          positionNotifier.value.inSeconds > 3 ||
          _repeatMode == KikiZikRepeatMode.all);
  bool get hasNext =>
      _queue.isNotEmpty &&
      (_currentIndex < _queue.length - 1 ||
          _repeatMode == KikiZikRepeatMode.all);

  void _bindStreams() {
    _volumeChanges = _player.setVolume(_volume * 100).catchError((_) {});

    _subscriptions.add(
      _player.stream.audioDevice.listen((_) => notifyListeners()),
    );
    _subscriptions.add(
      _player.stream.audioDevices.listen((_) => notifyListeners()),
    );

    _subscriptions.add(
      _player.stream.playing.listen((playing) {
        if (_isResolving && _currentStream == null) return;
        if (_isPlaying != playing) {
          _isPlaying = playing;
          if (!playing) _listening.interrupt();
          notifyListeners();
        }
      }),
    );

    _subscriptions.add(
      _player.stream.buffering.listen((buffering) {
        if (_isResolving && _currentStream == null) return;
        if (_isBuffering != buffering) {
          _isBuffering = buffering;
          if (buffering) _listening.interrupt();
          notifyListeners();
        }
      }),
    );

    _subscriptions.add(
      _player.stream.position.listen((pos) {
        if (_isResolving && _currentStream == null) return;
        _listening.sample(
          pos,
          playing: _isPlaying && !_isBuffering && _pendingSeeks == 0,
        );
        positionNotifier.value = pos;
      }),
    );

    _subscriptions.add(
      _player.stream.duration.listen((dur) {
        if (_isResolving && _currentStream == null) return;
        if (dur > Duration.zero && _duration != dur) {
          _duration = dur;
          notifyListeners();
        }
      }),
    );

    _subscriptions.add(
      _player.stream.buffer.listen((buf) {
        if (_isResolving && _currentStream == null) return;
        bufferedNotifier.value = buf;
      }),
    );

    _subscriptions.add(
      _player.stream.completed.listen((completed) {
        if (_isResolving && _currentStream == null) return;
        if (completed) _listening.finish();
        if (completed && !_isResolving && !_handlingCompletion) {
          unawaited(_onTrackCompleted());
        }
      }),
    );

    _subscriptions.add(
      _player.stream.error.listen((err) {
        if (_isResolving && _currentStream == null) return;
        if (err.isNotEmpty) {
          _listening.interrupt();
          _errorMessage =
              'La lecture a été interrompue. Réessaie dans un instant.';
          notifyListeners();
        }
      }),
    );
  }

  Future<void> playTrack(Track track, {bool startRadio = true}) async {
    _replaceQueue([track], 0, false);
    await _loadAndPlayCurrent(startRadio: startRadio);
  }

  Future<void> playTrackList(
    List<Track> tracks, {
    int startIndex = 0,
    bool shuffle = false,
  }) async {
    if (tracks.isEmpty) return;
    _replaceQueue(tracks, startIndex.clamp(0, tracks.length - 1), shuffle);
    await _loadAndPlayCurrent();
  }

  void _replaceQueue(List<Track> tracks, int index, bool shuffle) {
    _history.clear();
    _openedItem = null;
    _original
      ..clear()
      ..addAll(tracks.map(_QueueItem.new));
    _queue
      ..clear()
      ..addAll(_original);
    _currentIndex = index;
    _shuffleEnabled = shuffle;
    if (shuffle) _shuffleFromCurrent();
  }

  void _shuffleFromCurrent() {
    final current = _queue.removeAt(_currentIndex);
    _queue.shuffle(_random); // Fisher-Yates without replacement.
    _queue.insert(0, current);
    _currentIndex = 0;
  }

  void _rememberCurrent() {
    // A selection that was superseded or failed to open was never played.
    if (_openedItem != _queue[_currentIndex]) return;
    if (_history.length == 1000) _history.removeAt(0);
    _history.add(_queue[_currentIndex]);
  }

  void addToQueue(Track track) {
    if (_queue.isEmpty) {
      unawaited(playTrack(track, startRadio: false));
      return;
    }
    final item = _QueueItem(track);
    _original.add(item);
    _queue.add(item);
    notifyListeners();
  }

  void playNext(Track track) {
    if (_queue.isEmpty) {
      unawaited(playTrack(track, startRadio: false));
      return;
    }
    final insertAt = (_currentIndex + 1).clamp(0, _queue.length);
    final item = _QueueItem(track);
    _original.insert(_original.indexOf(_queue[_currentIndex]) + 1, item);
    _queue.insert(insertAt, item);
    notifyListeners();
  }

  void removeFromQueue(int index) {
    if (index < 0 || index >= _queue.length) return;
    final item = _queue[index];
    _original.remove(item);
    _history.removeWhere((previous) => previous == item);
    if (index == _currentIndex) {
      _queue.removeAt(index);
      if (_queue.isEmpty) {
        unawaited(clearQueue());
        return;
      } else {
        _currentIndex = index.clamp(0, _queue.length - 1);
        unawaited(_loadAndPlayCurrent());
      }
    } else {
      _queue.removeAt(index);
      if (index < _currentIndex) {
        _currentIndex--;
      }
    }
    notifyListeners();
  }

  Future<void> jumpToQueueIndex(int index) async {
    if (index < 0 || index >= _queue.length) return;
    if (_currentIndex != index) _rememberCurrent();
    _currentIndex = index;
    await _loadAndPlayCurrent();
  }

  Future<void> clearQueue() async {
    _listening.finish();
    _requestToken++;
    _history.clear();
    _openedItem = null;
    _original.clear();
    _queue.clear();
    _currentIndex = -1;
    _isPlaying = false;
    _isBuffering = false;
    _isResolving = false;
    _currentStream = null;
    positionNotifier.value = Duration.zero;
    _duration = Duration.zero;
    bufferedNotifier.value = Duration.zero;
    _errorMessage = null;
    final stopping = _player.stop();
    notifyListeners();
    await stopping;
  }

  Future<void> togglePlayPause() async {
    if (currentTrack == null || _isResolving) return;
    if (!_isPlaying && _currentStream?.isExpired == true) {
      await _loadAndPlayCurrent(forceRefresh: true, resumeAt: position);
      return;
    }
    if (_errorMessage != null || _currentStream == null) {
      await _loadAndPlayCurrent(forceRefresh: true);
      return;
    }
    await _player.playOrPause();
  }

  Future<void> seek(Duration target) async {
    if (currentTrack == null || _currentStream == null) return;
    final maxMs = _duration.inMilliseconds;
    final clamped = Duration(
      milliseconds: maxMs > 0
          ? target.inMilliseconds.clamp(0, maxMs)
          : max(0, target.inMilliseconds),
    );
    positionNotifier.value = clamped;
    _listening.interrupt();
    _pendingSeeks++;
    try {
      await _player.seek(clamped);
    } finally {
      _pendingSeeks--;
    }
  }

  Future<void> seekRelative(Duration delta) async {
    await seek(positionNotifier.value + delta);
  }

  Future<void> skipNext() async {
    if (_queue.isEmpty) return;

    if (_currentIndex < _queue.length - 1) {
      await jumpToQueueIndex(_currentIndex + 1);
      return;
    }

    if (_repeatMode == KikiZikRepeatMode.all) {
      if (_shuffleEnabled && _queue.length > 1) {
        _rememberCurrent();
        _shuffleFromCurrent();
        _queue.add(_queue.removeAt(0));
        await _loadAndPlayCurrent();
      } else {
        await jumpToQueueIndex(0);
      }
      return;
    }

    // End of queue: fetch radio continuation from current track so playback stays alive.
    final seed = currentTrack;
    if (seed != null) {
      final token = _requestToken;
      await _appendRadioFor(seed, token);
      if (token == _requestToken && _currentIndex + 1 < _queue.length) {
        await jumpToQueueIndex(_currentIndex + 1);
      }
    }
  }

  Future<void> skipPrevious() async {
    if (_queue.isEmpty) return;
    if (positionNotifier.value.inSeconds > 3) {
      await seek(Duration.zero);
      return;
    }
    if (_history.isNotEmpty) {
      _currentIndex = _queue.indexOf(_history.removeLast());
      await _loadAndPlayCurrent();
    } else if (_currentIndex > 0) {
      _currentIndex--;
      await _loadAndPlayCurrent();
    } else if (_repeatMode == KikiZikRepeatMode.all) {
      _currentIndex = _queue.length - 1;
      await _loadAndPlayCurrent();
    } else {
      await seek(Duration.zero);
    }
  }

  void toggleShuffle() {
    _shuffleEnabled = !_shuffleEnabled;
    if (_queue.isNotEmpty) {
      if (_shuffleEnabled) {
        _shuffleFromCurrent();
      } else {
        final current = _queue[_currentIndex];
        _queue
          ..clear()
          ..addAll(_original);
        _currentIndex = _queue.indexOf(current);
      }
    }
    notifyListeners();
  }

  void cycleRepeatMode() {
    _repeatMode = _repeatMode.next;
    unawaited(library.setRepeatMode(_repeatMode.name));
    notifyListeners();
  }

  Future<void> setVolume(double value) => _changeVolume(value.clamp(0.0, 1.0));

  Future<void> toggleMute() => _changeVolume(null);

  Future<void> _changeVolume(double? requested) {
    return _volumeChanges = _volumeChanges.then((_) async {
      if (_disposed) return;
      final next = requested ?? (_isMuted ? _volumeBeforeMute : 0.0);
      try {
        await _player.setVolume(next * 100);
      } catch (error) {
        debugPrint('Volume inchangé : $error');
        return;
      }
      if (_disposed) return;
      _volume = next;
      _isMuted = next == 0;
      if (!_isMuted) _volumeBeforeMute = next;
      unawaited(library.setVolume(next));
      notifyListeners();
    });
  }

  void dismissError() {
    _errorMessage = null;
    notifyListeners();
  }

  Future<void> _onTrackCompleted() async {
    _handlingCompletion = true;
    final token = _requestToken;
    try {
      if (_repeatMode == KikiZikRepeatMode.one) {
        if (_currentStream?.isExpired == true) {
          await _loadAndPlayCurrent(forceRefresh: true);
          return;
        }
        await seek(Duration.zero);
        if (token != _requestToken) return;
        final track = currentTrack;
        if (track == null) return;
        _listening.start(track);
        await _player.play();
      } else {
        await skipNext();
      }
    } finally {
      _handlingCompletion = false;
    }
  }

  Future<void> _loadAndPlayCurrent({
    bool forceRefresh = false,
    bool startRadio = false,
    Duration? resumeAt,
  }) async {
    final track = currentTrack;
    if (track == null) return;

    final token = ++_requestToken;
    final shouldStop = _currentStream != null || _isPlaying || _isBuffering;
    _openedItem = null;
    if (resumeAt == null) {
      _listening.finish();
    } else {
      _listening.interrupt();
    }
    _currentStream = null;
    _isPlaying = false;
    _isBuffering = false;
    _isResolving = true;
    _errorMessage = null;
    positionNotifier.value = resumeAt ?? Duration.zero;
    bufferedNotifier.value = Duration.zero;
    if (resumeAt == null) {
      _duration = track.durationSeconds != null
          ? Duration(seconds: track.durationSeconds!)
          : Duration.zero;
    }
    notifyListeners();

    var playbackStarted = false;
    try {
      if (shouldStop) {
        try {
          await _player.stop();
        } catch (_) {}
        if (token != _requestToken) return;
      }

      final stream = await ytMusic.resolveAudioStream(
        track.id,
        quality: library.audioQuality,
        forceRefresh: forceRefresh,
      );
      if (token != _requestToken) return;

      _currentStream = stream;
      if (stream.durationMs != null && stream.durationMs! > 0) {
        _duration = Duration(milliseconds: stream.durationMs!);
      }

      await _player.open(
        Media(
          stream.url,
          httpHeaders: stream.headers.isEmpty ? null : stream.headers,
        ),
        play: resumeAt == null,
      );
      if (token != _requestToken) return;

      if (resumeAt != null) {
        if (resumeAt > Duration.zero) await seek(resumeAt);
        if (token != _requestToken) return;
        await _player.play();
        if (token != _requestToken) return;
      } else {
        _listening.start(track);
      }
      _openedItem = _queue[_currentIndex];
      playbackStarted = true;
    } catch (e) {
      if (token != _requestToken) return;
      debugPrint('Échec de lecture : $e');
      _errorMessage =
          'Impossible de lire « ${track.title} ». Vérifie ta connexion ou essaie un autre titre.';
    } finally {
      if (token == _requestToken) {
        _isResolving = false;
        notifyListeners();
        if (playbackStarted && startRadio && token == _requestToken) {
          unawaited(_appendRadioFor(track, token));
        }
      }
    }
  }

  Future<void> _appendRadioFor(Track seed, int token) async {
    try {
      final radioTracks = await ytMusic.fetchRadio(seed.id);
      if (token != _requestToken || radioTracks.isEmpty) return;
      final existingIds = _queue.map((t) => t.track.id).toSet();
      final additions = radioTracks
          .where((t) => existingIds.add(t.id))
          .take(25)
          .toList();
      if (additions.isNotEmpty) {
        final items = additions.map(_QueueItem.new).toList();
        _original.addAll(items);
        if (_shuffleEnabled) items.shuffle(_random);
        _queue.addAll(items);
        notifyListeners();
      }
    } catch (_) {
      // Radio population is best-effort and never interrupts playback.
    }
  }

  @override
  void dispose() {
    _listening.finish();
    _disposed = true;
    _requestToken++;
    for (final sub in _subscriptions) {
      unawaited(sub.cancel());
    }
    positionNotifier.dispose();
    bufferedNotifier.dispose();
    unawaited(_player.dispose());
    super.dispose();
  }
}
