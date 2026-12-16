import 'package:flutter_test/flutter_test.dart';
import 'package:kikizik/core/models/music_models.dart';
import 'package:kikizik/core/storage/local_library_store.dart';
import 'package:shared_preferences/shared_preferences.dart';

const track = Track(id: 'track', title: 'Title', artists: []);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late LocalLibraryStore library;
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    library = LocalLibraryStore();
    await library.init();
  });
  tearDown(() => library.dispose());

  test(
    'playlist creation, duplicate reporting, removal and deletion',
    () async {
      final playlist = await library.createPlaylist(' Mix ');
      expect(playlist.name, 'Mix');
      expect(await library.addTrackToPlaylist(playlist.id, track), isTrue);
      expect(await library.addTrackToPlaylist(playlist.id, track), isFalse);
      expect(library.playlists.single.tracks, [track]);
      await library.removeTrackFromPlaylist(playlist.id, track.id);
      expect(library.playlists.single.tracks, isEmpty);
      await library.deletePlaylist(playlist.id);
      expect(await library.addTrackToPlaylist(playlist.id, track), isFalse);
      await library.init();
      expect(library.playlists, isEmpty);
    },
  );

  test(
    'overlapping writes persist in order and last write waits for all',
    () async {
      final order = <int>[];
      final writes = [
        for (var i = 0; i < 9; i++)
          library.toggleLike(track).then((_) => order.add(i)),
      ];
      await writes.last;
      expect(order, List.generate(9, (i) => i));
      await library.setRepeatMode('one');
      await library.setVolume(0.35);
      final restored = LocalLibraryStore();
      addTearDown(restored.dispose);
      await restored.init();
      expect(restored.likedTracks, [track]);
      expect(restored.volume, 0.35);
      expect(restored.repeatMode, 'one');
    },
  );
}
