import 'package:flutter/foundation.dart'
    show TargetPlatform, defaultTargetPlatform;
import 'package:material_ui/material_ui.dart';
import 'package:media_kit/media_kit.dart';

import 'core/audio/kikizik_player_controller.dart';
import 'core/storage/local_library_store.dart';
import 'core/ytmusic/ytmusic_service.dart';
import 'ui/shell/kikizik_shell.dart';
import 'ui/theme/kikizik_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    MediaKit.ensureInitialized();
  } catch (error) {
    final platform = defaultTargetPlatform;
    if (platform != TargetPlatform.linux &&
        platform != TargetPlatform.windows &&
        platform != TargetPlatform.macOS) {
      rethrow;
    }
    final instructions = switch (platform) {
      TargetPlatform.linux => 'Installe la bibliothèque audio libmpv de ta distribution, puis relance KikiZik.',
      TargetPlatform.macOS => 'Vérifie que l’application KikiZik a bien été copiée dans Applications (avec ses frameworks embarqués), puis relance-la.',
      _ => 'Vérifie que le dossier de KikiZik contient les bibliothèques livrées avec l’application, puis relance-la.',
    };
    runApp(
      MaterialApp(
        title: 'KikiZik',
        debugShowCheckedModeBanner: false,
        theme: KikiZikTheme.light(),
        darkTheme: KikiZikTheme.dark(),
        home: Scaffold(
          body: SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 480),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.volume_off_rounded, size: 32),
                      const SizedBox(height: 16),
                      const Text('Impossible de démarrer le moteur audio'),
                      const SizedBox(height: 8),
                      Text(instructions, textAlign: TextAlign.center),
                      const SizedBox(height: 16),
                      SelectableText(
                        error.toString(),
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    return;
  }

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
  final _light = KikiZikTheme.light();
  final _dark = KikiZikTheme.dark();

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
      listenable: widget.library.darkModeNotifier,
      builder: (context, _) {
        return MaterialApp(
          title: 'KikiZik',
          debugShowCheckedModeBanner: false,
          themeMode: widget.library.darkMode ? ThemeMode.dark : ThemeMode.light,
          theme: _light,
          darkTheme: _dark,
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
