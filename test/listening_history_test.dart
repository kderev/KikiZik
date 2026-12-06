import 'package:flutter_test/flutter_test.dart';
import 'package:kikizik/core/audio/listening_recorder.dart';
import 'package:kikizik/core/models/music_models.dart';
import 'package:kikizik/core/storage/local_library_store.dart';
import 'package:shared_preferences/shared_preferences.dart';

const track = Track(id: 'test', title: 'Une piste', artists: []);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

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
      recorder.finish();

      final entry = library.listeningHistory.entries.single;
      expect(entry.track, track);
      expect(entry.listened, const Duration(milliseconds: 450));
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
      recorder.sample(const Duration(milliseconds: 200), playing: true);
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
      expect(saved.listened, const Duration(milliseconds: 200));
    },
  );
}
