import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:kikizik/core/audio/kikizik_player_controller.dart';
import 'package:kikizik/core/models/music_models.dart';
import 'package:kikizik/core/storage/local_library_store.dart';
import 'package:kikizik/core/ytmusic/ytmusic_service.dart';
import 'package:media_kit/media_kit.dart' hide Track;

const first = Track(id: 'first', title: 'First', artists: []);
const second = Track(id: 'second', title: 'Second', artists: []);
const radioTrack = Track(id: 'radio', title: 'Radio', artists: []);

void main() {
  late _MusicService music;
  late _PlatformPlayer platform;
  late KikiZikPlayerController controller;

  setUp(() {
    music = _MusicService();
    platform = _PlatformPlayer();
    controller = KikiZikPlayerController(
      ytMusic: music,
      library: LocalLibraryStore(),
      player: Player(platformPlayer: platform),
    );
    addTearDown(controller.dispose);
  });

  test('radio from a replaced queue is discarded', () async {
    await controller.playTrack(first);
    await controller.playTrack(second, startRadio: false);

    music.radio.complete([radioTrack]);
    await Future<void>.delayed(Duration.zero);

    expect(controller.queue, [second]);
    expect(controller.currentTrack, second);
  });

  test('radio requested by Next cannot restart a cleared queue', () async {
    await controller.playTrack(first, startRadio: false);
    final skipping = controller.skipNext();

    await controller.clearQueue();
    music.radio.complete([radioTrack]);
    await skipping;

    expect(controller.queue, isEmpty);
    expect(controller.currentTrack, isNull);
    expect(platform.openCount, 1);
  });

  test('Next plays a radio track when the queue is still current', () async {
    await controller.playTrack(first, startRadio: false);
    final skipping = controller.skipNext();

    music.radio.complete([first, radioTrack]);
    await skipping;

    expect(controller.queue, [first, radioTrack]);
    expect(controller.currentTrack, radioTrack);
    expect(platform.openCount, 2);
  });

  test('removing the last track cancels pending stream resolution', () async {
    final pendingStream = Completer<AudioStreamInfo>();
    music.pendingStream = pendingStream;
    final playing = controller.playTrack(first);
    expect(controller.isResolving, isTrue);

    controller.removeFromQueue(0);
    pendingStream.complete(_audioStream());
    await playing;

    expect(controller.queue, isEmpty);
    expect(controller.isBuffering, isFalse);
    expect(controller.currentStream, isNull);
    expect(platform.openCount, 0);
    expect(music.radioRequests, 0);
  });

  test('seek is a no-op when no track is loaded', () async {
    await controller.seek(const Duration(seconds: 15));

    expect(controller.position, Duration.zero);
    expect(platform.seekCount, 0);
  });

  test('togglePlayPause is ignored while resolving a stream', () async {
    final pendingStream = Completer<AudioStreamInfo>();
    music.pendingStream = pendingStream;
    final playing = controller.playTrack(first, startRadio: false);

    await controller.togglePlayPause();
    expect(platform.playOrPauseCount, 0);

    pendingStream.complete(_audioStream());
    await playing;
  });

  test('failed stream resolution does not fetch radio', () async {
    music.streamError = StateError('network down');

    await controller.playTrack(first);

    expect(controller.errorMessage, isNotNull);
    expect(music.radioRequests, 0);
  });
}

class _MusicService extends YtMusicService {
  final radio = Completer<List<Track>>();
  Completer<AudioStreamInfo>? pendingStream;
  Object? streamError;
  int radioRequests = 0;

  @override
  Future<List<Track>> fetchRadio(String videoId, {String? playlistId}) {
    radioRequests++;
    return radio.future;
  }

  @override
  Future<AudioStreamInfo> resolveAudioStream(
    String videoId, {
    AudioQualityPreference quality = AudioQualityPreference.high,
    bool forceRefresh = false,
  }) async {
    if (streamError != null) throw streamError!;
    return pendingStream?.future ?? _audioStream();
  }
}

AudioStreamInfo _audioStream() => AudioStreamInfo(
  url: 'https://example.test/track',
  mimeType: 'audio/webm',
  codec: 'opus',
  bitrate: 128000,
  itag: 251,
  expiresAt: DateTime.utc(2040),
  headers: const {},
  sourceClient: 'test',
);

class _PlatformPlayer extends PlatformPlayer {
  _PlatformPlayer() : super(configuration: const PlayerConfiguration());

  int openCount = 0;
  int seekCount = 0;
  int playOrPauseCount = 0;

  @override
  Future<void> open(Playable playable, {bool play = true}) async {
    openCount++;
  }

  @override
  Future<void> seek(Duration duration) async {
    seekCount++;
  }

  @override
  Future<void> playOrPause() async {
    playOrPauseCount++;
  }

  @override
  Future<void> stop() async {}

  @override
  Future<void> setVolume(double volume) async {}
}
