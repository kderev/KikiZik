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
import '../screens/statistics_screen.dart';
import '../theme/kikizik_theme.dart';
import '../widgets/artwork_image.dart';
import '../widgets/kiki_ui.dart';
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
  int _tabIndex = 0;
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
        if (mounted) _searchFocusNode.requestFocus();
      });
    }
  }

  void _openCollection(String browseId) {
    setState(() => _detailStack.add(_CollectionRoute(browseId: browseId)));
  }

  void _openLocalPlaylist(String localId) {
    setState(
      () => _detailStack.add(_CollectionRoute(localPlaylistId: localId)),
    );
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
          height: MediaQuery.sizeOf(context).height * 0.78,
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

  KeyEventResult _handleGlobalKey(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent || ModalRoute.of(context)?.isCurrent != true) {
      return KeyEventResult.ignored;
    }
    if (event.logicalKey == LogicalKeyboardKey.escape &&
        _detailStack.isNotEmpty) {
      _popDetail();
      return KeyEventResult.handled;
    }

    final isMetaOrCtrl =
        HardwareKeyboard.instance.isMetaPressed ||
        HardwareKeyboard.instance.isControlPressed;

    if (isMetaOrCtrl && event.logicalKey == LogicalKeyboardKey.keyK) {
      _selectTab(1);
      return KeyEventResult.handled;
    }

    // Leave keys to the focused control (text field, slider, button, etc.).
    if (!node.hasPrimaryFocus ||
        isMetaOrCtrl ||
        HardwareKeyboard.instance.isAltPressed) {
      return KeyEventResult.ignored;
    }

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
    final isCompact = width < 760 || MediaQuery.sizeOf(context).height < 430;
    final inlineQueue = width >= 1120;

    final k = context.kiki;
    return PopScope<Object?>(
      canPop: _detailStack.isEmpty,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _popDetail();
      },
      child: Focus(
        autofocus: true,
        onKeyEvent: _handleGlobalKey,
        child: Scaffold(
          backgroundColor: k.background,
          body: KikiBackdrop(
            child: SafeArea(
              child: Column(
                children: [
                  Expanded(
                    child: Row(
                      children: [
                        if (!isCompact)
                          ListenableBuilder(
                            listenable: widget.library,
                            builder: (context, _) => _buildSidebar(context),
                          ),
                        Expanded(
                          child: AnimatedSwitcher(
                            duration: const Duration(milliseconds: 280),
                            switchInCurve: Curves.easeOutCubic,
                            switchOutCurve: Curves.easeInCubic,
                            transitionBuilder: (child, animation) =>
                                FadeTransition(
                                  opacity: animation,
                                  child: SlideTransition(
                                    position: Tween<Offset>(
                                      begin: const Offset(0, 0.015),
                                      end: Offset.zero,
                                    ).animate(animation),
                                    child: child,
                                  ),
                                ),
                            child: KeyedSubtree(
                              key: ValueKey(
                                _detailStack.isEmpty
                                    ? 'tabs'
                                    : 'detail-${_detailStack.length}-${identityHashCode(_detailStack.last)}',
                              ),
                              child: _buildMainView(),
                            ),
                          ),
                        ),
                        if (inlineQueue && _queueOpen)
                          ListenableBuilder(
                            listenable: widget.player,
                            builder: (context, _) => QueuePanel(
                              player: widget.player,
                              onClose: () => setState(() => _queueOpen = false),
                            ),
                          ),
                      ],
                    ),
                  ),
                  PlayerBar(
                    player: widget.player,
                    library: widget.library,
                    isQueueOpen: inlineQueue && _queueOpen,
                    onToggleQueue: () => _toggleQueue(!inlineQueue),
                    onOpenArtist: _openArtist,
                  ),
                ],
              ),
            ),
          ),
          bottomNavigationBar: isCompact
              ? DecoratedBox(
                  decoration: BoxDecoration(
                    border: Border(top: BorderSide(color: k.line)),
                  ),
                  child: NavigationBar(
                    selectedIndex: _tabIndex,
                    onDestinationSelected: _selectTab,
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
                        icon: Icon(Icons.bar_chart_outlined),
                        selectedIcon: Icon(Icons.bar_chart_rounded),
                        label: 'Stats',
                      ),
                      NavigationDestination(
                        icon: Icon(Icons.tune_outlined),
                        selectedIcon: Icon(Icons.tune_rounded),
                        label: 'Réglages',
                      ),
                    ],
                  ),
                )
              : null,
        ),
      ),
    );
  }

  Widget _buildSidebar(BuildContext context) {
    final theme = Theme.of(context);
    final k = context.kiki;

    final searchModifier = theme.platform == TargetPlatform.macOS
        ? '⌘'
        : 'Ctrl';

    return Container(
      width: 236,
      decoration: BoxDecoration(
        color: k.raised.withValues(alpha: 0.86),
        border: Border(right: BorderSide(color: k.line)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(22, 26, 16, 6),
            child: InkWell(
              onTap: () => _selectTab(0),
              borderRadius: BorderRadius.circular(6),
              child: const KikiBrand(size: 26),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(22, 0, 16, 22),
            child: Text(
              'la bande-son du club',
              style: KikiText.serif(15, color: k.textSoft),
            ),
          ),
          _navItem(
            context,
            index: 0,
            icon: Icons.home_outlined,
            activeIcon: Icons.home_rounded,
            label: 'Accueil',
          ),
          _navItem(
            context,
            index: 1,
            icon: Icons.search_rounded,
            activeIcon: Icons.search_rounded,
            label: 'Recherche',
          ),
          _navItem(
            context,
            index: 2,
            icon: Icons.library_music_outlined,
            activeIcon: Icons.library_music_rounded,
            label: 'Bibliothèque',
          ),
          _navItem(
            context,
            index: 3,
            icon: Icons.bar_chart_outlined,
            activeIcon: Icons.bar_chart_rounded,
            label: 'Statistiques',
          ),
          _navItem(
            context,
            index: 4,
            icon: Icons.tune_outlined,
            activeIcon: Icons.tune_rounded,
            label: 'Réglages',
          ),
          if (widget.library.playlists.isNotEmpty) ...[
            Padding(
              padding: const EdgeInsets.fromLTRB(22, 28, 16, 10),
              child: Eyebrow('Mes playlists', color: k.textSoft),
            ),
            Expanded(
              child: ListView.builder(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                itemCount: widget.library.playlists.length,
                itemBuilder: (context, idx) {
                  final pl = widget.library.playlists[idx];
                  final cover = pl.tracks.isNotEmpty
                      ? pl.tracks.first.thumbnailUrl
                      : null;
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 2),
                    child: ListTile(
                      dense: true,
                      contentPadding: const EdgeInsets.symmetric(horizontal: 8),
                      horizontalTitleGap: 12,
                      leading: ArtworkImage(
                        url: cover,
                        size: 34,
                        borderRadius: 5,
                        fallbackIcon: Icons.queue_music_rounded,
                      ),
                      title: Text(
                        pl.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          fontWeight: FontWeight.w600,
                          fontSize: 13.5,
                        ),
                      ),
                      subtitle: Text(
                        '${pl.tracks.length} titres',
                        style: KikiText.mono(color: k.textFaint, size: 10.5),
                      ),
                      onTap: () => _openLocalPlaylist(pl.id),
                    ),
                  );
                },
              ),
            ),
          ] else
            const Spacer(),
          Padding(
            padding: const EdgeInsets.fromLTRB(22, 10, 18, 18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _shortcut(context, [searchModifier, 'K'], 'Rechercher'),
                const SizedBox(height: 8),
                _shortcut(context, ['Espace'], 'Lecture / Pause'),
                const SizedBox(height: 8),
                _shortcut(context, ['←', '→'], '± 5 secondes'),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _shortcut(BuildContext context, List<String> keys, String label) {
    final k = context.kiki;
    return Row(
      children: [
        for (final key in keys) ...[KeyCap(key), const SizedBox(width: 4)],
        const SizedBox(width: 6),
        Expanded(
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(fontSize: 11.5, color: k.textFaint),
          ),
        ),
      ],
    );
  }

  Widget _navItem(
    BuildContext context, {
    required int index,
    required IconData icon,
    required IconData activeIcon,
    required String label,
  }) {
    final k = context.kiki;
    final active = _tabIndex == index && _detailStack.isEmpty;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
      child: Hoverable(
        cursor: SystemMouseCursors.click,
        builder: (context, hovered) => Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: () => _selectTab(index),
            borderRadius: BorderRadius.circular(10),
            hoverColor: Colors.transparent,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              curve: Curves.easeOut,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
              decoration: BoxDecoration(
                color: active
                    ? k.elevated
                    : hovered
                    ? k.text.withValues(alpha: 0.04)
                    : Colors.transparent,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Row(
                children: [
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    width: 30,
                    height: 30,
                    decoration: BoxDecoration(
                      color: active ? k.gold : Colors.transparent,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Icon(
                      active ? activeIcon : icon,
                      size: 18,
                      color: active
                          ? KikiZikColors.onGold
                          : hovered
                          ? k.text
                          : k.textSoft,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      label,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: active ? FontWeight.w700 : FontWeight.w500,
                        color: active || hovered ? k.text : k.textSoft,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _screen(Widget Function() build, {int? tab, bool playback = true}) {
    return ListenableBuilder(
      listenable: Listenable.merge([
        if (tab == null || tab == _tabIndex) ...[
          widget.library,
          if (playback) widget.player,
        ],
      ]),
      builder: (_, _) => build(),
    );
  }

  Widget _buildMainView() {
    if (_detailStack.isNotEmpty) {
      final top = _detailStack.last;
      return switch (top) {
        _CollectionRoute(:final browseId, :final localPlaylistId) => _screen(
          () => CollectionDetailScreen(
            ytMusic: widget.ytMusic,
            player: widget.player,
            library: widget.library,
            browseId: browseId,
            localPlaylistId: localPlaylistId,
            onBack: _popDetail,
            onOpenArtist: _openArtist,
            onOpenCollection: _openCollection,
          ),
        ),
        _ArtistRoute(:final browseId) => _screen(
          () => ArtistDetailScreen(
            browseId: browseId,
            ytMusic: widget.ytMusic,
            player: widget.player,
            library: widget.library,
            onBack: _popDetail,
            onOpenCollection: _openCollection,
            onOpenArtist: _openArtist,
          ),
        ),
      };
    }

    return IndexedStack(
      index: _tabIndex,
      children: [
        _screen(
          () => HomeScreen(
            ytMusic: widget.ytMusic,
            player: widget.player,
            library: widget.library,
            onOpenCollection: _openCollection,
            onOpenArtist: _openArtist,
            onJumpToSearch: () => _selectTab(1),
          ),
          tab: 0,
        ),
        _screen(
          () => SearchScreen(
            ytMusic: widget.ytMusic,
            player: widget.player,
            library: widget.library,
            focusNode: _searchFocusNode,
            onOpenCollection: _openCollection,
            onOpenArtist: _openArtist,
          ),
          tab: 1,
        ),
        _screen(
          () => LibraryScreen(
            library: widget.library,
            player: widget.player,
            onOpenLocalPlaylist: _openLocalPlaylist,
            onOpenArtist: _openArtist,
            onOpenCollection: _openCollection,
          ),
          tab: 2,
        ),
        StatisticsScreen(
          history: widget.library.listeningHistory,
          onPlay: widget.player.playTrack,
        ),
        _screen(
          () => SettingsScreen(library: widget.library),
          tab: 4,
          playback: false,
        ),
      ],
    );
  }
}
