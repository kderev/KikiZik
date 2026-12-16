import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kikizik/ui/screens/collection_detail_screen.dart';
import 'package:kikizik/ui/screens/library_screen.dart';
import 'package:kikizik/ui/shell/kikizik_shell.dart';
import 'package:material_ui/material_ui.dart';
import 'package:kikizik/ui/theme/kikizik_theme.dart';
import 'package:kikizik/ui/widgets/player_bar.dart';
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

  test(
    'shuffle traverses each occurrence once and restores original order',
    () async {
      const tracks = [first, second, radioTrack, first];
      await controller.playTrackList(tracks, startIndex: 1, shuffle: true);
      expect(controller.currentTrack, second);
      final order = controller.queue;
      expect(order, unorderedEquals(tracks));
      for (var i = 1; i < order.length; i++) {
        await controller.skipNext();
        expect(controller.currentIndex, i);
        expect(controller.currentTrack, order[i]);
      }
      controller.toggleShuffle();
      expect(controller.queue, tracks);
      expect(controller.currentTrack, order.last);
      await controller.skipPrevious();
      expect(controller.currentTrack, order[2]);
      await controller.skipPrevious();
      expect(controller.currentTrack, order[1]);
      await controller.skipPrevious();
      expect(controller.currentTrack, second);
    },
  );

  test('jump history, queue edits and explicit shuffle reset', () async {
    await controller.playTrackList([first, second, radioTrack]);
    await controller.jumpToQueueIndex(2);
    await controller.skipPrevious();
    expect(controller.currentTrack, first);
    controller.toggleShuffle();
    controller.playNext(second);
    controller.removeFromQueue(1);
    controller.toggleShuffle();
    expect(controller.queue, [first, second, radioTrack]);
    controller.toggleShuffle();
    await controller.playTrackList([second, first], shuffle: false);
    expect(controller.shuffleEnabled, isFalse);
    expect(controller.queue, [second, first]);
    expect(controller.hasPrevious, isFalse);
  });

  test('progress ticks do not notify global listeners', () async {
    await controller.playTrack(first, startRadio: false);
    var notifications = 0;
    controller.addListener(() => notifications++);
    platform.progress();
    await Future<void>.delayed(Duration.zero);
    expect(controller.positionNotifier.value, const Duration(seconds: 6));
    expect(controller.bufferedNotifier.value, const Duration(seconds: 20));
    expect(notifications, 0);
  });

  test('stale errors and completion are ignored while resolving', () async {
    await controller.playTrack(first, startRadio: false);
    final pending = music.pendingStream = Completer<AudioStreamInfo>();
    final loading = controller.playTrack(second, startRadio: false);
    platform.staleEvents();
    await Future<void>.delayed(Duration.zero);
    expect(controller.errorMessage, isNull);
    expect(music.radioRequests, 0);
    pending.complete(_audioStream());
    await loading;
    expect(controller.currentTrack, second);
    expect(controller.errorMessage, isNull);
  });

  test(
    'expired paused stream refreshes and resumes at playback position',
    () async {
      music.expired = true;
      await controller.playTrack(first, startRadio: false);
      platform.progress();
      await Future<void>.delayed(Duration.zero);
      music.expired = false;
      await controller.togglePlayPause();
      expect(music.refreshed, isTrue);
      expect(platform.openCount, 2);
      expect(platform.lastSeek, const Duration(seconds: 6));
      expect(platform.plays, 1);
    },
  );

  test('repeat-one refreshes expired stream from the start', () async {
    controller.cycleRepeatMode();
    controller.cycleRepeatMode();
    music.expired = true;
    await controller.playTrack(first, startRadio: false);
    platform.complete();
    await Future<void>.delayed(Duration.zero);
    expect(music.refreshed, isTrue);
    expect(platform.openCount, 2);
    expect(controller.position, Duration.zero);
    expect(controller.currentTrack, first);
  });

  test('backend failures preserve volume and mute state', () async {
    await controller.setVolume(0.42);
    platform.failVolume = true;
    await controller.toggleMute();
    await controller.setVolume(0.8);
    expect(controller.isMuted, isFalse);
    expect(controller.volume, 0.42);
    platform.failVolume = false;
    await controller.toggleMute();
    expect(controller.isMuted, isTrue);
    await controller.toggleMute();
    expect(controller.volume, 0.42);
  });

  testWidgets('compact player expands, seeks and updates controls', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 844);
    addTearDown(tester.view.reset);
    await controller.playTrackList([first, second]);
    await tester.pumpWidget(
      MaterialApp(
        theme: KikiZikTheme.light(),
        home: Scaffold(
          bottomNavigationBar: PlayerBar(
            player: controller,
            library: controller.library,
            isQueueOpen: false,
            onToggleQueue: () {},
          ),
        ),
      ),
    );
    platform.progress();
    await tester.pump();
    await tester.pump();
    expect(
      tester
          .widget<LinearProgressIndicator>(find.byType(LinearProgressIndicator))
          .value,
      0.1,
    );
    await tester.tap(find.text('First'));
    await tester.pumpAndSettle();
    expect(find.byTooltip('Précédent'), findsOneWidget);
    await tester.tap(find.byTooltip('Ajouter aux favoris'));
    await tester.pumpAndSettle();
    expect(controller.library.isLiked(first.id), isTrue);
    await tester.tap(find.byTooltip('Aléatoire'));
    await tester.tap(find.byTooltip('Répéter'));
    await tester.pumpAndSettle();
    expect(controller.shuffleEnabled, isTrue);
    expect(controller.repeatMode, KikiZikRepeatMode.all);
    await tester.tap(find.byType(Slider));
    await tester.pumpAndSettle();
    expect(platform.seekCount, 1);
    await tester.tap(find.byTooltip('Suivant'));
    await tester.pumpAndSettle();
    expect(controller.currentTrack, second);
    await tester.tap(find.byTooltip('Précédent'));
    await tester.pumpAndSettle();
    expect(controller.currentTrack, first);
    await tester.tap(find.byTooltip('Réduire'));
    await tester.pumpAndSettle();
    expect(find.byType(Slider), findsNothing);
  });

  testWidgets(
    'shell preserves its scaffold on ticks, back and Escape close details',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(390, 844);
      addTearDown(tester.view.reset);
      final library = controller.library;
      final playlist = await library.createPlaylist('Mix');
      await library.addTrackToPlaylist(playlist.id, first);
      await controller.playTrackList([first, second]);
      await tester.pumpWidget(
        MaterialApp(
          theme: KikiZikTheme.light(),
          home: KikiZikShell(
            ytMusic: music,
            library: library,
            player: controller,
          ),
        ),
      );
      await tester.pumpAndSettle();
      final scaffold = tester.widget<Scaffold>(find.byType(Scaffold));
      final tabs = tester.widget<IndexedStack>(find.byType(IndexedStack));
      platform.progress();
      await tester.pump();
      await tester.pump();
      await library.toggleLike(first);
      await tester.pump();
      expect(tester.widget<Scaffold>(find.byType(Scaffold)), same(scaffold));
      expect(
        tester.widget<IndexedStack>(find.byType(IndexedStack)),
        same(tabs),
      );
      await tester.tap(find.text('Biblio'));
      await tester.pumpAndSettle();
      for (final escape in [false, true]) {
        tester
            .widget<LibraryScreen>(find.byType(LibraryScreen))
            .onOpenLocalPlaylist(playlist.id);
        await tester.pumpAndSettle();
        expect(find.byType(CollectionDetailScreen), findsOneWidget);
        if (escape) {
          await tester.sendKeyEvent(LogicalKeyboardKey.escape);
        } else {
          await tester.binding.handlePopRoute();
        }
        await tester.pumpAndSettle();
        expect(find.byType(CollectionDetailScreen), findsNothing);
        expect(find.byType(LibraryScreen), findsOneWidget);
      }
      await tester.tap(find.text('Recherche'));
      await tester.pumpAndSettle();
      await tester.sendKeyEvent(LogicalKeyboardKey.space);
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
      expect(platform.playOrPauseCount, 0);
      expect(platform.seekCount, 0);
    },
  );

  test('previous skips tracks that failed before opening', () async {
    await controller.playTrackList([first, second, radioTrack]);
    music.streamError = StateError('unavailable');
    await controller.skipNext();
    music.streamError = null;
    await controller.skipNext();
    await controller.skipPrevious();
    expect(controller.currentTrack, first);
  });

  testWidgets(
    'desktop progress shows the buffered fraction without rebuilding controls',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(1024, 768);
      addTearDown(tester.view.reset);
      await controller.playTrackList([first, second]);
      await tester.pumpWidget(
        MaterialApp(
          theme: KikiZikTheme.dark(),
          home: Scaffold(
            bottomNavigationBar: PlayerBar(
              player: controller,
              library: controller.library,
              isQueueOpen: false,
              onToggleQueue: () {},
            ),
          ),
        ),
      );
      final title = tester.widget<Text>(find.text('First'));
      platform.progress();
      await tester.pump();
      await tester.pump();
      expect(tester.widget<Text>(find.text('First')), same(title));
      final seek = tester.widgetList<Slider>(find.byType(Slider)).first;
      expect(seek.value, 0.1);
      expect(seek.secondaryTrackValue, closeTo(1 / 3, 0.0001));
    },
  );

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

  test('switching to a failing track stops previous playback and clears stale stream', () async {
    await controller.playTrack(first, startRadio: false);
    expect(controller.currentStream, isNotNull);

    music.streamError = StateError('network down');
    await controller.playTrack(second, startRadio: false);

    expect(controller.currentTrack, second);
    expect(controller.currentStream, isNull);
    expect(controller.isPlaying, isFalse);
    expect(controller.errorMessage, isNotNull);
    expect(platform.stopCount, 1);
  });

  test('hasPrevious is false when queue is empty even in repeat-all mode', () {
    controller.cycleRepeatMode(); // off -> all
    expect(controller.repeatMode, KikiZikRepeatMode.all);
    expect(controller.hasPrevious, isFalse);
  });
}

class _MusicService extends YtMusicService {
  @override
  Future<List<HomeShelf>> fetchHome() async => [];
  final radio = Completer<List<Track>>();
  Completer<AudioStreamInfo>? pendingStream;
  Object? streamError;
  int radioRequests = 0;
  bool expired = false;
  bool refreshed = false;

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
    refreshed = forceRefresh;
    return pendingStream?.future ?? _audioStream(expired: expired);
  }
}

AudioStreamInfo _audioStream({bool expired = false}) => AudioStreamInfo(
  url: 'https://example.test/track',
  mimeType: 'audio/webm',
  codec: 'opus',
  bitrate: 128000,
  itag: 251,
  expiresAt: DateTime.utc(expired ? 2000 : 2040),
  durationMs: 60000,
  headers: const {},
  sourceClient: 'test',
);

class _PlatformPlayer extends PlatformPlayer {
  _PlatformPlayer() : super(configuration: const PlayerConfiguration());

  bool failVolume = false;
  int plays = 0;
  Duration? lastSeek;
  void progress() {
    positionController.add(const Duration(seconds: 6));
    bufferController.add(const Duration(seconds: 20));
  }

  void complete() => completedController.add(true);
  void staleEvents() {
    errorController.add('old error');
    complete();
  }

  @override
  Future<void> play() async {
    plays++;
  }

  int openCount = 0;
  int seekCount = 0;
  int playOrPauseCount = 0;
  int stopCount = 0;

  @override
  Future<void> open(Playable playable, {bool play = true}) async {
    openCount++;
  }

  @override
  Future<void> seek(Duration duration) async {
    lastSeek = duration;
    seekCount++;
  }

  @override
  Future<void> playOrPause() async {
    playOrPauseCount++;
  }

  @override
  Future<void> stop() async {
    stopCount++;
  }

  @override
  Future<void> setVolume(double volume) async {
    if (failVolume) throw StateError('volume unavailable');
  }
}
