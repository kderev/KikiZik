import 'package:material_ui/material_ui.dart';
import 'package:media_kit/media_kit.dart';
import 'core/audio/kikizik_player_controller.dart';
import 'core/storage/local_library_store.dart';
import 'core/ytmusic/ytmusic_service.dart';
import 'ui/shell/kikizik_shell.dart';
import 'ui/theme/kikizik_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  MediaKit.ensureInitialized();

  final library = LocalLibraryStore();
  await library.init();

  final ytMusic = YtMusicService();
  final player = KikiZikPlayerController(ytMusic: ytMusic, library: library);

  runApp(KikiZikApp(ytMusic: ytMusic, player: player, library: library));
}

class KikiZikApp extends StatefulWidget {
  const KikiZikApp({
    super.key,
    required this.ytMusic,
    required this.player,
    required this.library,
  });

  final YtMusicService ytMusic;
  final KikiZikPlayerController player;
  final LocalLibraryStore library;

  @override
  State<KikiZikApp> createState() => _KikiZikAppState();
}

class _KikiZikAppState extends State<KikiZikApp> {
  @override
  void dispose() {
    widget.player.dispose();
    widget.ytMusic.dispose();
    widget.library.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.library,
      builder: (context, _) {
        return MaterialApp(
          title: 'KikiZik',
          debugShowCheckedModeBanner: false,
          themeMode: widget.library.darkMode ? ThemeMode.dark : ThemeMode.light,
          theme: KikiZikTheme.light(),
          darkTheme: KikiZikTheme.dark(),
          home: KikiZikShell(
            ytMusic: widget.ytMusic,
            player: widget.player,
            library: widget.library,
          ),
        );
      },
    );
  }
}
