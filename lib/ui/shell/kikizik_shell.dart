import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import '../../core/audio/kikizik_player_controller.dart';
import '../../core/storage/local_library_store.dart';
import '../../core/ytmusic/ytmusic_service.dart';
import '../screens/artist_detail_screen.dart';
import '../screens/collection_detail_screen.dart';
import '../screens/home_screen.dart';
import '../screens/library_screen.dart';
import '../screens/search_screen.dart';
import '../screens/settings_screen.dart';
import '../widgets/player_bar.dart';

sealed class _DetailRoute {
  const _DetailRoute();
}

class _CollectionRoute extends _DetailRoute {
  const _CollectionRoute({this.browseId, this.localPlaylistId});
  final String? browseId;
  final String? localPlaylistId;
}

class _ArtistRoute extends _DetailRoute {
  const _ArtistRoute(this.browseId);
  final String browseId;
}

class KikiZikShell extends StatefulWidget {
  const KikiZikShell({
    super.key,
    required this.ytMusic,
    required this.player,
    required this.library,
  });

  final YtMusicService ytMusic;
  final KikiZikPlayerController player;
  final LocalLibraryStore library;

  @override
  State<KikiZikShell> createState() => _KikiZikShellState();
}

class _KikiZikShellState extends State<KikiZikShell> {
  int _tabIndex = 0; // 0: Accueil, 1: Recherche, 2: Bibliotheque, 3: Reglages
  final List<_DetailRoute> _detailStack = <_DetailRoute>[];
  bool _queueOpen = false;
  final FocusNode _searchFocusNode = FocusNode();

  @override
  void dispose() {
    _searchFocusNode.dispose();
    super.dispose();
  }

  void _selectTab(int index) {
    setState(() {
      _tabIndex = index;
      _detailStack.clear();
    });
    if (index == 1) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _searchFocusNode.requestFocus();
      });
    }
  }

  void _openCollection(String browseId) {
    setState(() => _detailStack.add(_CollectionRoute(browseId: browseId)));
  }

  void _openLocalPlaylist(String localId) {
    setState(() => _detailStack.add(_CollectionRoute(localPlaylistId: localId)));
  }

  void _openArtist(String browseId) {
    setState(() => _detailStack.add(_ArtistRoute(browseId)));
  }

  void _popDetail() {
    if (_detailStack.isEmpty) return;
    setState(() => _detailStack.removeLast());
  }

  void _toggleQueue(bool isCompact) {
    if (isCompact) {
      showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        builder: (_) => SizedBox(
          height: MediaQuery.sizeOf(context).height * 0.72,
          child: ListenableBuilder(
            listenable: widget.player,
            builder: (context, _) => QueuePanel(
              player: widget.player,
              onClose: () => Navigator.of(context).pop(),
            ),
          ),
        ),
      );
      return;
    }
    setState(() => _queueOpen = !_queueOpen);
  }

  bool _isEditingText() {
    if (_searchFocusNode.hasFocus) return true;
    final ctx = FocusManager.instance.primaryFocus?.context;
    if (ctx == null) return false;
    if (ctx.widget is EditableText) return true;
    if (ctx.findAncestorWidgetOfExactType<EditableText>() != null) return true;
    if (ctx.findAncestorWidgetOfExactType<TextField>() != null) return true;
    return false;
  }

  KeyEventResult _handleGlobalKey(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent) return KeyEventResult.ignored;

    final isMetaOrCtrl =
        HardwareKeyboard.instance.isMetaPressed ||
        HardwareKeyboard.instance.isControlPressed;

    if (isMetaOrCtrl && event.logicalKey == LogicalKeyboardKey.keyK) {
      _selectTab(1);
      return KeyEventResult.handled;
    }

    if (_isEditingText()) return KeyEventResult.ignored;

    if (event.logicalKey == LogicalKeyboardKey.space) {
      widget.player.togglePlayPause();
      return KeyEventResult.handled;
    }
    if (event.logicalKey == LogicalKeyboardKey.arrowRight) {
      widget.player.seekRelative(const Duration(seconds: 5));
      return KeyEventResult.handled;
    }
    if (event.logicalKey == LogicalKeyboardKey.arrowLeft) {
      widget.player.seekRelative(const Duration(seconds: -5));
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final isCompact = width < 760;

    return Focus(
      autofocus: false,
      onKeyEvent: _handleGlobalKey,
      child: ListenableBuilder(
        listenable: Listenable.merge([widget.player, widget.library]),
        builder: (context, _) {
          return Scaffold(
            body: SafeArea(
              child: Column(
                children: [
                  Expanded(
                    child: Row(
                      children: [
                        if (!isCompact) _buildSidebar(context),
                        Expanded(child: _buildMainView()),
                        if (!isCompact && _queueOpen)
                          QueuePanel(
                            player: widget.player,
                            onClose: () => setState(() => _queueOpen = false),
                          ),
                      ],
                    ),
                  ),
                  PlayerBar(
                    player: widget.player,
                    library: widget.library,
                    isQueueOpen: _queueOpen,
                    onToggleQueue: () => _toggleQueue(isCompact),
                    onOpenArtist: _openArtist,
                  ),
                ],
              ),
            ),
            bottomNavigationBar: isCompact
                ? NavigationBar(
                    selectedIndex: _tabIndex,
                    onDestinationSelected: _selectTab,
                    height: 62,
                    destinations: const [
                      NavigationDestination(
                        icon: Icon(Icons.home_outlined),
                        selectedIcon: Icon(Icons.home_rounded),
                        label: 'Accueil',
                      ),
                      NavigationDestination(
                        icon: Icon(Icons.search_rounded),
                        label: 'Recherche',
                      ),
                      NavigationDestination(
                        icon: Icon(Icons.library_music_outlined),
                        selectedIcon: Icon(Icons.library_music_rounded),
                        label: 'Biblio',
                      ),
                      NavigationDestination(
                        icon: Icon(Icons.settings_outlined),
                        selectedIcon: Icon(Icons.settings_rounded),
                        label: 'Reglages',
                      ),
                    ],
                  )
                : null,
          );
        },
      ),
    );
  }

  Widget _buildSidebar(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Container(
      width: 224,
      decoration: BoxDecoration(
        color: scheme.surfaceContainer,
        border: Border(right: BorderSide(color: scheme.outline)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 20, 16, 18),
            child: Row(
              children: [
                Container(
                  width: 28,
                  height: 28,
                  decoration: BoxDecoration(
                    color: scheme.primary,
                    borderRadius: BorderRadius.circular(7),
                  ),
                  alignment: Alignment.center,
                  child: Icon(
                    Icons.graphic_eq_rounded,
                    size: 18,
                    color: scheme.onPrimary,
                  ),
                ),
                const SizedBox(width: 10),
                Text(
                  'KikiZik',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.3,
                  ),
                ),
              ],
            ),
          ),
          _navItem(
            context,
            index: 0,
            icon: Icons.home_rounded,
            label: 'Accueil',
          ),
          _navItem(
            context,
            index: 1,
            icon: Icons.search_rounded,
            label: 'Recherche',
          ),
          _navItem(
            context,
            index: 2,
            icon: Icons.library_music_rounded,
            label: 'Bibliotheque',
          ),
          _navItem(
            context,
            index: 3,
            icon: Icons.tune_rounded,
            label: 'Reglages',
          ),
          if (widget.library.playlists.isNotEmpty) ...[
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 22, 16, 8),
              child: Text(
                'PLAYLISTS',
                style: theme.textTheme.labelSmall?.copyWith(
                  color: scheme.onSurfaceVariant,
                  letterSpacing: 0.8,
                ),
              ),
            ),
            Expanded(
              child: ListView.builder(
                padding: const EdgeInsets.symmetric(horizontal: 10),
                itemCount: widget.library.playlists.length,
                itemBuilder: (context, idx) {
                  final pl = widget.library.playlists[idx];
                  return ListTile(
                    dense: true,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                    leading: Icon(
                      Icons.playlist_play_rounded,
                      size: 18,
                      color: scheme.onSurfaceVariant,
                    ),
                    title: Text(
                      pl.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall,
                    ),
                    onTap: () => _openLocalPlaylist(pl.id),
                  );
                },
              ),
            ),
          ] else
            const Spacer(),
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 8, 18, 14),
            child: Text(
              'Cmd+K : Recherche\nEspace : Lecture / Pause',
              style: theme.textTheme.labelSmall?.copyWith(
                color: scheme.onSurfaceVariant.withValues(alpha: 0.7),
                height: 1.45,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _navItem(
    BuildContext context, {
    required int index,
    required IconData icon,
    required String label,
  }) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final active = _tabIndex == index && _detailStack.isEmpty;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
      child: InkWell(
        onTap: () => _selectTab(index),
        borderRadius: BorderRadius.circular(8),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            color: active
                ? scheme.primary.withValues(alpha: 0.14)
                : Colors.transparent,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Row(
            children: [
              Icon(
                icon,
                size: 19,
                color: active ? scheme.primary : scheme.onSurfaceVariant,
              ),
              const SizedBox(width: 12),
              Text(
                label,
                style: theme.textTheme.bodyMedium?.copyWith(
                  fontWeight: active ? FontWeight.w600 : FontWeight.w500,
                  color: active ? scheme.primary : scheme.onSurface,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildMainView() {
    if (_detailStack.isNotEmpty) {
      final top = _detailStack.last;
      return switch (top) {
        _CollectionRoute(:final browseId, :final localPlaylistId) =>
          CollectionDetailScreen(
            ytMusic: widget.ytMusic,
            player: widget.player,
            library: widget.library,
            browseId: browseId,
            localPlaylistId: localPlaylistId,
            onBack: _popDetail,
            onOpenArtist: _openArtist,
            onOpenCollection: _openCollection,
          ),
        _ArtistRoute(:final browseId) => ArtistDetailScreen(
          browseId: browseId,
          ytMusic: widget.ytMusic,
          player: widget.player,
          library: widget.library,
          onBack: _popDetail,
          onOpenCollection: _openCollection,
          onOpenArtist: _openArtist,
        ),
      };
    }

    return IndexedStack(
      index: _tabIndex,
      children: [
        HomeScreen(
          ytMusic: widget.ytMusic,
          player: widget.player,
          library: widget.library,
          onOpenCollection: _openCollection,
          onOpenArtist: _openArtist,
          onJumpToSearch: () => _selectTab(1),
        ),
        SearchScreen(
          ytMusic: widget.ytMusic,
          player: widget.player,
          library: widget.library,
          focusNode: _searchFocusNode,
          onOpenCollection: _openCollection,
          onOpenArtist: _openArtist,
        ),
        LibraryScreen(
          library: widget.library,
          player: widget.player,
          onOpenLocalPlaylist: _openLocalPlaylist,
          onOpenArtist: _openArtist,
          onOpenCollection: _openCollection,
        ),
        SettingsScreen(library: widget.library),
      ],
    );
  }
}
