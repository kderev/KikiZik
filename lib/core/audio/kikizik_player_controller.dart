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

/// Core audio playback & queue controller for KikiZik, powered by media_kit + YtMusicService.
class KikiZikPlayerController extends ChangeNotifier {
  KikiZikPlayerController({
    required this.ytMusic,
    required this.library,
    Player? player,
  }) : _player =
           player ??
           Player(configuration: const PlayerConfiguration(title: 'KikiZik')) {
    _bindStreams();
  }

  final YtMusicService ytMusic;
  final LocalLibraryStore library;
  final Player _player;

  late final _listening = ListeningRecorder(library.listeningHistory);
  int _pendingSeeks = 0;

  final List<StreamSubscription<dynamic>> _subscriptions = [];
  final Random _random = Random();

  List<Track> _queue = <Track>[];
  int _currentIndex = -1;
  bool _isPlaying = false;
  bool _isBuffering = false;
  bool _isResolving = false;
  Duration _position = Duration.zero;
  Duration _duration = Duration.zero;
  Duration _buffered = Duration.zero;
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

  List<Track> get queue => List.unmodifiable(_queue);
  int get currentIndex => _currentIndex;
  Track? get currentTrack =>
      (_currentIndex >= 0 && _currentIndex < _queue.length)
      ? _queue[_currentIndex]
      : null;

  bool get isPlaying => _isPlaying;
  bool get isBuffering => _isBuffering || _isResolving;
  bool get isResolving => _isResolving;
  Duration get position => _position;
  Duration get duration => _duration;
  Duration get buffered => _buffered;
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
      _currentIndex > 0 ||
      _position.inSeconds > 3 ||
      _repeatMode == KikiZikRepeatMode.all;
  bool get hasNext =>
      _queue.isNotEmpty &&
      (_currentIndex < _queue.length - 1 ||
          _repeatMode == KikiZikRepeatMode.all ||
          _shuffleEnabled);

  void _bindStreams() {
    unawaited(_player.setVolume(_volume * 100).catchError((_) {}));

    _subscriptions.add(
      _player.stream.audioDevice.listen((_) => notifyListeners()),
    );
    _subscriptions.add(
      _player.stream.audioDevices.listen((_) => notifyListeners()),
    );

    _subscriptions.add(
      _player.stream.playing.listen((playing) {
        if (_isPlaying != playing) {
          _isPlaying = playing;
          if (!playing) _listening.interrupt();
          notifyListeners();
        }
      }),
    );

    _subscriptions.add(
      _player.stream.buffering.listen((buffering) {
        if (_isBuffering != buffering) {
          _isBuffering = buffering;
          if (buffering) _listening.interrupt();
          notifyListeners();
        }
      }),
    );

    _subscriptions.add(
      _player.stream.position.listen((pos) {
        _listening.sample(
          pos,
          playing: _isPlaying && !_isBuffering && _pendingSeeks == 0,
        );
        _position = pos;
        notifyListeners();
      }),
    );

    _subscriptions.add(
      _player.stream.duration.listen((dur) {
        if (dur > Duration.zero && _duration != dur) {
          _duration = dur;
          notifyListeners();
        }
      }),
    );

    _subscriptions.add(
      _player.stream.buffer.listen((buf) {
        _buffered = buf;
        notifyListeners();
      }),
    );

    _subscriptions.add(
      _player.stream.completed.listen((completed) {
        if (completed) _listening.finish();
        if (completed && !_isResolving && !_handlingCompletion) {
          _onTrackCompleted();
        }
      }),
    );

    _subscriptions.add(
      _player.stream.error.listen((err) {
        if (err.isNotEmpty) {
          _listening.interrupt();
          _errorMessage = 'Erreur audio : $err';
          notifyListeners();
        }
      }),
    );
  }

  Future<void> playTrack(Track track, {bool startRadio = true}) async {
    _queue = <Track>[track];
    _currentIndex = 0;
    await _loadAndPlayCurrent(startRadio: startRadio);
  }

  Future<void> playTrackList(
    List<Track> tracks, {
    int startIndex = 0,
    bool shuffle = false,
  }) async {
    if (tracks.isEmpty) return;
    final list = List<Track>.from(tracks);
    var targetIndex = startIndex.clamp(0, list.length - 1);

    if (shuffle) {
      final chosen = list.removeAt(targetIndex);
      list.shuffle(_random);
      list.insert(0, chosen);
      targetIndex = 0;
      _shuffleEnabled = true;
    }

    _queue = list;
    _currentIndex = targetIndex;
    notifyListeners();
    await _loadAndPlayCurrent();
  }

  void addToQueue(Track track) {
    if (_queue.isEmpty) {
      unawaited(playTrack(track, startRadio: false));
      return;
    }
    _queue.add(track);
    notifyListeners();
  }

  void playNext(Track track) {
    if (_queue.isEmpty) {
      unawaited(playTrack(track, startRadio: false));
      return;
    }
    final insertAt = (_currentIndex + 1).clamp(0, _queue.length);
    _queue.insert(insertAt, track);
    notifyListeners();
  }

  void removeFromQueue(int index) {
    if (index < 0 || index >= _queue.length) return;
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
    _currentIndex = index;
    notifyListeners();
    await _loadAndPlayCurrent();
  }

  Future<void> clearQueue() async {
    _listening.finish();
    _requestToken++;
    _queue.clear();
    _currentIndex = -1;
    _isPlaying = false;
    _isBuffering = false;
    _isResolving = false;
    _currentStream = null;
    _position = Duration.zero;
    _duration = Duration.zero;
    _buffered = Duration.zero;
    _errorMessage = null;
    final stopping = _player.stop();
    notifyListeners();
    await stopping;
  }

  Future<void> togglePlayPause() async {
    if (currentTrack == null || _isResolving) return;
    if (_errorMessage != null) {
      await _loadAndPlayCurrent(forceRefresh: true);
      return;
    }
    await _player.playOrPause();
  }

  Future<void> seek(Duration target) async {
    if (currentTrack == null) return;
    final maxMs = _duration.inMilliseconds;
    final clamped = Duration(
      milliseconds: maxMs > 0
          ? target.inMilliseconds.clamp(0, maxMs)
          : target.inMilliseconds.clamp(0, 0),
    );
    _position = clamped;
    notifyListeners();
    _listening.interrupt();
    _pendingSeeks++;
    try {
      await _player.seek(clamped);
    } finally {
      _pendingSeeks--;
    }
  }

  Future<void> seekRelative(Duration delta) async {
    await seek(_position + delta);
  }

  Future<void> skipNext() async {
    if (_queue.isEmpty) return;

    if (_shuffleEnabled && _queue.length > 1) {
      int nextIdx;
      do {
        nextIdx = _random.nextInt(_queue.length);
      } while (nextIdx == _currentIndex);
      _currentIndex = nextIdx;
      notifyListeners();
      await _loadAndPlayCurrent();
      return;
    }

    if (_currentIndex < _queue.length - 1) {
      _currentIndex++;
      notifyListeners();
      await _loadAndPlayCurrent();
      return;
    }

    if (_repeatMode == KikiZikRepeatMode.all) {
      _currentIndex = 0;
      notifyListeners();
      await _loadAndPlayCurrent();
      return;
    }

    // End of queue: fetch radio continuation from current track so playback stays alive.
    final seed = currentTrack;
    if (seed != null) {
      final token = _requestToken;
      await _appendRadioFor(seed, token);
      if (token == _requestToken && _currentIndex + 1 < _queue.length) {
        _currentIndex++;
        notifyListeners();
        await _loadAndPlayCurrent();
      }
    }
  }

  Future<void> skipPrevious() async {
    if (_queue.isEmpty) return;
    if (_position.inSeconds > 3) {
      await seek(Duration.zero);
      return;
    }
    if (_currentIndex > 0) {
      _currentIndex--;
      notifyListeners();
      await _loadAndPlayCurrent();
    } else if (_repeatMode == KikiZikRepeatMode.all) {
      _currentIndex = _queue.length - 1;
      notifyListeners();
      await _loadAndPlayCurrent();
    } else {
      await seek(Duration.zero);
    }
  }

  void toggleShuffle() {
    _shuffleEnabled = !_shuffleEnabled;
    notifyListeners();
  }

  void cycleRepeatMode() {
    _repeatMode = _repeatMode.next;
    notifyListeners();
  }

  Future<void> setVolume(double value) async {
    final clamped = value.clamp(0.0, 1.0);
    _volume = clamped;
    _isMuted = clamped == 0.0;
    if (clamped > 0) _volumeBeforeMute = clamped;
    await _player.setVolume(clamped * 100);
    notifyListeners();
  }

  Future<void> toggleMute() async {
    if (_isMuted) {
      _isMuted = false;
      _volume = _volumeBeforeMute > 0 ? _volumeBeforeMute : 0.85;
      await _player.setVolume(_volume * 100);
    } else {
      _volumeBeforeMute = _volume > 0 ? _volume : 0.85;
      _isMuted = true;
      await _player.setVolume(0);
    }
    notifyListeners();
  }

  void dismissError() {
    _errorMessage = null;
    notifyListeners();
  }

  Future<void> _onTrackCompleted() async {
    _handlingCompletion = true;
    try {
      if (_repeatMode == KikiZikRepeatMode.one) {
        await seek(Duration.zero);
        final track = currentTrack;
        if (track != null) _listening.start(track);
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
  }) async {
    final track = currentTrack;
    if (track == null) return;

    final token = ++_requestToken;
    _isResolving = true;
    _errorMessage = null;
    _position = Duration.zero;
    _buffered = Duration.zero;
    _duration = track.durationSeconds != null
        ? Duration(seconds: track.durationSeconds!)
        : Duration.zero;
    notifyListeners();

    var playbackStarted = false;
    try {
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

      _listening.finish();
      await _player.open(
        Media(
          stream.url,
          httpHeaders: stream.headers.isEmpty ? null : stream.headers,
        ),
        play: true,
      );
      if (token != _requestToken) return;

      _listening.start(track);
      playbackStarted = true;
      unawaited(library.recordPlay(track));
    } catch (e) {
      if (token != _requestToken) return;
      _errorMessage = 'Impossible de lire "${track.title}" : $e';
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
      final existingIds = _queue.map((t) => t.id).toSet();
      final additions = radioTracks
          .where((t) => existingIds.add(t.id))
          .take(25)
          .toList();
      if (additions.isNotEmpty) {
        _queue.addAll(additions);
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
      sub.cancel();
    }
    unawaited(_player.dispose());
    super.dispose();
  }
}
