import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:kikizik/core/audio/listening_recorder.dart';
import 'package:kikizik/core/models/music_models.dart';
import 'package:kikizik/core/storage/listening_history.dart';
import 'package:kikizik/core/storage/local_library_store.dart';
import 'package:shared_preferences/shared_preferences.dart';

const track = Track(id: 'test', title: 'Une piste', artists: []);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'short skips are ignored, first checkpoint is at five seconds',
    () async {
      SharedPreferences.setMockInitialValues({});
      final library = LocalLibraryStore();
      addTearDown(library.dispose);
      await library.init();
      final history = library.listeningHistory;
      final recorder = ListeningRecorder(history);
      void play(int ticks) {
        recorder.start(track);
        for (var i = 0; i <= ticks; i++) {
          recorder.sample(Duration(milliseconds: 100 * i), playing: true);
        }
      }

      play(49);
      recorder.finish();
      expect(history.entries, isEmpty);
      play(50);
      expect(history.entries.single.listened, const Duration(seconds: 5));
      recorder.sample(const Duration(milliseconds: 5200), playing: true);
      recorder.interrupt();
      expect(
        history.entries.single.listened,
        const Duration(milliseconds: 5200),
      );
      await library.recordPlay(track);
      play(60);
      expect(await library.clearListeningHistory(), isTrue);
      recorder.finish();
      expect(history.entries, isEmpty);
      await library.init();
      expect(history.entries, isEmpty);
      expect(library.recentTracks, isEmpty);
    },
  );

  test(
    'tracks actual progress without counting pause, seek or buffering',
    () async {
      final library = LocalLibraryStore();
      addTearDown(library.dispose);
      final recorder = ListeningRecorder(library.listeningHistory)
        ..start(track);

      void sample(int ms, {bool playing = true}) {
        recorder.sample(Duration(milliseconds: ms), playing: playing);
      }

      sample(0);
      sample(100);
      sample(150, playing: false);
      sample(150);
      sample(250);
      recorder.interrupt();
      sample(60000);
      sample(60150);
      sample(180000); // A discontinuity must not count as playback.
      sample(180100);
      expect(library.listeningHistory.entries, isEmpty);
      for (var i = 1; i <= 50; i++) {
        sample(180100 + i * 100);
      }
      recorder.finish();

      final entry = library.listeningHistory.entries.single;
      expect(entry.track, track);
      expect(entry.listened, const Duration(milliseconds: 5450));
    },
  );

  test(
    'checkpoints persist as a single listen and preserve recent tracks',
    () async {
      SharedPreferences.setMockInitialValues({});
      final library = LocalLibraryStore();
      addTearDown(library.dispose);
      await library.init();
      await library.recordPlay(track);
      final recorder = ListeningRecorder(library.listeningHistory)
        ..start(track);
      recorder.sample(Duration.zero, playing: true);
      recorder.sample(const Duration(milliseconds: 100), playing: true);
      for (var i = 2; i <= 302; i++) {
        recorder.sample(Duration(milliseconds: i * 100), playing: true);
      }
      expect(
        library.listeningHistory.entries.single.listened,
        const Duration(seconds: 30),
      );
      recorder.finish();
      final entry = library.listeningHistory.entries.single;
      // Also waits for outstanding checkpoint writes.
      await library.listeningHistory.save(entry);

      final reloaded = LocalLibraryStore();
      addTearDown(reloaded.dispose);
      await reloaded.init();
      expect(reloaded.recentTracks, [track]);
      final saved = reloaded.listeningHistory.entries.single;
      expect(saved.track, track);
      expect(saved.startedAt.isAtSameMomentAs(entry.startedAt), isTrue);
      expect(saved.listened, const Duration(milliseconds: 30200));
    },
  );

  test(
    'local and UTC timestamps for the same listen deduplicate cleanly',
    () async {
      final history = ListeningHistory();
      addTearDown(history.dispose);
      final local = DateTime(2026, 12, 15, 18, 0, 0);
      await history.save(
        ListeningEntry(
          track: track,
          startedAt: local,
          listened: const Duration(seconds: 10),
        ),
      );
      await history.save(
        ListeningEntry(
          track: track,
          startedAt: local.toUtc(),
          listened: const Duration(seconds: 25),
        ),
      );

      expect(history.entries, hasLength(1));
      expect(history.entries.single.listened, const Duration(seconds: 25));
    },
  );

  test(
    'malformed liked track entry does not wipe intact entries on init',
    () async {
      SharedPreferences.setMockInitialValues({
        'kikizik_liked_tracks_v1': jsonEncode([
          {'title': 'Corrupted without id'},
          track.toJson(),
        ]),
      });
      final library = LocalLibraryStore();
      addTearDown(library.dispose);
      await library.init();

      expect(library.likedTracks, [track]);
    },
  );
}
