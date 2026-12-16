import 'package:material_ui/material_ui.dart';

import '../../core/audio/kikizik_player_controller.dart';
import '../../core/models/music_models.dart';
import '../../core/storage/local_library_store.dart';
import '../../core/ytmusic/ytmusic_service.dart';
import '../theme/kikizik_theme.dart';
import '../widgets/artwork_image.dart';
import '../widgets/kiki_ui.dart';
import '../widgets/listening_state.dart';
import '../widgets/media_card.dart';
import '../widgets/track_tile.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({
    super.key,
    required this.ytMusic,
    required this.player,
    required this.library,
    required this.onOpenCollection,
    required this.onOpenArtist,
    required this.onJumpToSearch,
  });

  final YtMusicService ytMusic;
  final KikiZikPlayerController player;
  final LocalLibraryStore library;
  final void Function(String browseId) onOpenCollection;
  final void Function(String browseId) onOpenArtist;
  final VoidCallback onJumpToSearch;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  List<HomeShelf> _shelves = const [];
  bool _loading = true;
  String? _error;
  int _loadToken = 0;

  @override
  void initState() {
    super.initState();
    _loadHome(fromInit: true);
  }

  Future<void> _loadHome({bool fromInit = false}) async {
    final token = ++_loadToken;
    if (!fromInit) {
      setState(() {
        _loading = true;
        _error = null;
      });
    }
    try {
      final shelves = await widget.ytMusic.fetchHome();
      if (!mounted || token != _loadToken) return;
      setState(() {
        _shelves = shelves;
        _loading = false;
      });
    } catch (_) {
      if (!mounted || token != _loadToken) return;
      setState(() {
        _error = 'Vérifie ta connexion, puis réessaie dans un instant.';
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final recents = widget.library.recentTracks;
    final k = context.kiki;

    return RefreshIndicator(
      onRefresh: _loadHome,
      color: k.onGold,
      backgroundColor: k.gold,
      child: CustomScrollView(
        slivers: [
          SliverToBoxAdapter(
            child: _HomeHero(
              featured: widget.player.currentTrack ?? recents.firstOrNull,
              isNowPlaying: widget.player.currentTrack != null,
              isPlaying: widget.player.isPlaying,
              onPlay: () {
                final current = widget.player.currentTrack;
                if (current != null) {
                  widget.player.togglePlayPause();
                } else if (recents.isNotEmpty) {
                  widget.player.playTrackList(recents);
                }
              },
              onSearch: widget.onJumpToSearch,
              onRefresh: _loadHome,
            ),
          ),

          if (recents.isNotEmpty) ...[
            const SliverToBoxAdapter(
              child: SectionHeader(index: 1, title: 'Reprendre l’écoute'),
            ),
            SliverPadding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              sliver: SliverToBoxAdapter(
                child: _QuickPicks(
                  tracks: recents.take(6).toList(),
                  currentId: widget.player.currentTrack?.id,
                  isPlaying: widget.player.isPlaying,
                  onTap: (index) =>
                      widget.player.playTrackList(recents, startIndex: index),
                ),
              ),
            ),
          ],

          if (_loading)
            const SliverFillRemaining(
              hasScrollBody: false,
              child: ListeningState(title: 'On prépare la séance…'),
            )
          else if (_error != null)
            SliverFillRemaining(
              hasScrollBody: false,
              child: ListeningState(
                icon: Icons.cloud_off_rounded,
                title: 'Découverte indisponible',
                description: _error,
                action: FilledButton.icon(
                  icon: const Icon(Icons.refresh_rounded),
                  onPressed: _loadHome,
                  label: const Text('Réessayer'),
                ),
              ),
            )
          else if (_shelves.isEmpty)
            SliverFillRemaining(
              hasScrollBody: false,
              child: ListeningState(
                icon: Icons.album_rounded,
                title: 'Aucune suggestion pour le moment',
                action: OutlinedButton(
                  onPressed: widget.onJumpToSearch,
                  child: const Text('Rechercher un titre'),
                ),
              ),
            )
          else
            SliverList(
              delegate: SliverChildBuilderDelegate(
                (context, index) => _buildShelf(
                  context,
                  _shelves[index],
                  index + (recents.isNotEmpty ? 2 : 1),
                ),
                childCount: _shelves.length,
              ),
            ),

          const SliverToBoxAdapter(child: SizedBox(height: 40)),
        ],
      ),
    );
  }

  Widget _buildShelf(BuildContext context, HomeShelf shelf, int number) {
    final allTracks = shelf.items.every((e) => e is TrackEntry);

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SectionHeader(index: number, title: shelf.title),
          if (allTracks)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 18),
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final tracks = shelf.items
                      .take(8)
                      .map((e) => (e as TrackEntry).track)
                      .toList();
                  final twoColumns = constraints.maxWidth >= 980;
                  final tiles = tracks
                      .map(
                        (track) => TrackTile(
                          track: track,
                          library: widget.library,
                          isCurrent: widget.player.currentTrack?.id == track.id,
                          isPlaying: widget.player.isPlaying,
                          onTap: () => widget.player.playTrack(track),
                          onPlayNext: () => widget.player.playNext(track),
                          onAddToQueue: () => widget.player.addToQueue(track),
                          onOpenArtist: widget.onOpenArtist,
                          onOpenAlbum: widget.onOpenCollection,
                        ),
                      )
                      .toList();
                  if (!twoColumns) return Column(children: tiles);
                  final half = (tiles.length / 2).ceil();
                  return Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(child: Column(children: tiles.sublist(0, half))),
                      const SizedBox(width: 16),
                      Expanded(child: Column(children: tiles.sublist(half))),
                    ],
                  );
                },
              ),
            )
          else
            MediaShelf(
              itemCount: shelf.items.length,
              itemBuilder: (context, idx) {
                final entry = shelf.items[idx];
                return switch (entry) {
                  TrackEntry(:final track) => MediaCard(
                    title: track.title,
                    subtitle: track.artistText,
                    thumbnailUrl: track.thumbnailUrl,
                    fallbackIcon: Icons.music_note_rounded,
                    onTap: () => widget.player.playTrack(track),
                  ),
                  AlbumEntry(:final album) => MediaCard(
                    title: album.title,
                    subtitle: album.subtitle,
                    thumbnailUrl: album.thumbnailUrl,
                    fallbackIcon: Icons.album_rounded,
                    onTap: () => widget.onOpenCollection(album.id),
                  ),
                  ArtistEntry(:final artist) => MediaCard(
                    title: artist.name,
                    subtitle: artist.subtitle ?? 'Artiste',
                    thumbnailUrl: artist.thumbnailUrl,
                    isCircular: true,
                    fallbackIcon: Icons.person_rounded,
                    onTap: () => widget.onOpenArtist(artist.id),
                  ),
                  PlaylistEntry(:final playlist) => MediaCard(
                    title: playlist.title,
                    subtitle: playlist.author,
                    thumbnailUrl: playlist.thumbnailUrl,
                    fallbackIcon: Icons.queue_music_rounded,
                    onTap: () => widget.onOpenCollection(playlist.id),
                  ),
                };
              },
            ),
        ],
      ),
    );
  }
}

/// Bandeau d'accueil façon affiche KikiFlix : pochette en tirage sépia,
/// voile dégradé, grand titre condensé et accroche serif.
class _HomeHero extends StatelessWidget {
  const _HomeHero({
    required this.featured,
    required this.isNowPlaying,
    required this.isPlaying,
    required this.onPlay,
    required this.onSearch,
    required this.onRefresh,
  });

  final Track? featured;
  final bool isNowPlaying;
  final bool isPlaying;
  final VoidCallback onPlay;
  final VoidCallback onSearch;
  final VoidCallback onRefresh;

  ({String greeting, String tagline}) _momentOfDay() {
    final h = DateTime.now().hour;
    if (h < 5) {
      return (
        greeting: 'Nuit blanche',
        tagline: 'Les meilleures séances sont tardives.',
      );
    }
    if (h < 12) {
      return (greeting: 'Bonjour', tagline: 'Un café, et quelle bande-son ?');
    }
    if (h < 18) {
      return (
        greeting: 'Bel après-midi',
        tagline: 'De quoi accompagner la lumière.',
      );
    }
    return (greeting: 'Bonsoir', tagline: 'Qu’est-ce qu’on écoute ce soir ?');
  }

  @override
  Widget build(BuildContext context) {
    final moment = _momentOfDay();
    final width = MediaQuery.sizeOf(context).width;
    final narrow = width < 700;
    final track = featured;

    // Le bandeau reste sombre dans les deux thèmes, comme une salle de cinéma.
    const heroText = KikiZikColors.cream;

    return Padding(
      padding: EdgeInsets.fromLTRB(
        narrow ? 12 : 24,
        narrow ? 12 : 24,
        narrow ? 12 : 24,
        4,
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(18),
        child: Container(
          constraints: BoxConstraints(minHeight: narrow ? 300 : 340),
          color: const Color(0xFF151812),
          child: Stack(
            children: [
              if (track?.thumbnailUrl != null)
                Positioned(
                  top: 0,
                  bottom: 0,
                  right: 0,
                  width: narrow ? width : width * 0.55,
                  child: ColorFiltered(
                    colorFilter: kSepiaPrint,
                    child: Image.network(
                      track!.thumbnailUrl!,
                      fit: BoxFit.cover,
                      alignment: const Alignment(0, -0.3),
                      excludeFromSemantics: true,
                      errorBuilder: (_, _, _) => const SizedBox.shrink(),
                    ),
                  ),
                ),
              Positioned.fill(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: narrow
                          ? const [Color(0xF2101310), Color(0xC0101310)]
                          : const [
                              Color(0xFB10130F),
                              Color(0xEB11150F),
                              Color(0xA0151810),
                              Color(0x00151810),
                            ],
                      stops: narrow ? null : const [0.0, 0.38, 0.6, 0.92],
                    ),
                  ),
                ),
              ),
              const Positioned.fill(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.bottomCenter,
                      end: Alignment.topCenter,
                      colors: [Color(0xDD0C0E0C), Color(0x000C0E0C)],
                      stops: [0, 0.4],
                    ),
                  ),
                ),
              ),
              const Positioned.fill(child: FilmGrain(opacity: 0.06)),
              Padding(
                padding: EdgeInsets.fromLTRB(
                  narrow ? 22 : 40,
                  narrow ? 26 : 38,
                  narrow ? 22 : 40,
                  narrow ? 22 : 30,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Eyebrow(
                            isNowPlaying
                                ? 'À l’affiche / En lecture'
                                : track != null
                                ? 'À l’affiche / Dernière séance'
                                : 'Programme / Séance 01',
                            color: KikiZikColors.gold,
                          ),
                        ),
                        IconButton(
                          tooltip: 'Actualiser',
                          onPressed: onRefresh,
                          icon: const Icon(
                            Icons.refresh_rounded,
                            color: KikiZikColors.creamSoft,
                          ),
                        ),
                      ],
                    ),
                    SizedBox(height: narrow ? 14 : 22),
                    Text(
                      moment.greeting.toUpperCase(),
                      style: KikiText.display(
                        narrow ? 62 : 104,
                        color: heroText,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      moment.tagline,
                      style: KikiText.serif(
                        narrow ? 22 : 30,
                        color: KikiZikColors.goldPale,
                      ),
                    ),
                    if (track != null) ...[
                      const SizedBox(height: 18),
                      ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 440),
                        child: Row(
                          children: [
                            ArtworkImage(
                              url: track.thumbnailUrl,
                              size: 40,
                              borderRadius: 5,
                            ),
                            const SizedBox(width: 12),
                            Flexible(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    track.title,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      color: heroText,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  Text(
                                    track.artistText,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      color: KikiZikColors.faint,
                                      fontSize: 12.5,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                    SizedBox(height: narrow ? 20 : 26),
                    Wrap(
                      spacing: 10,
                      runSpacing: 10,
                      children: [
                        if (track != null)
                          FilledButton.icon(
                            icon: Icon(
                              isNowPlaying && isPlaying
                                  ? Icons.pause_rounded
                                  : Icons.play_arrow_rounded,
                            ),
                            label: Text(
                              isNowPlaying
                                  ? (isPlaying ? 'Pause' : 'Reprendre')
                                  : 'Relancer la séance',
                            ),
                            onPressed: onPlay,
                          ),
                        OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(
                            foregroundColor: heroText,
                            side: const BorderSide(color: Color(0x66F4F0E6)),
                          ),
                          icon: const Icon(Icons.search_rounded, size: 18),
                          label: const Text('Chercher un morceau'),
                          onPressed: onSearch,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Grille de raccourcis vers les dernières écoutes.
class _QuickPicks extends StatelessWidget {
  const _QuickPicks({
    required this.tracks,
    required this.currentId,
    required this.isPlaying,
    required this.onTap,
  });

  final List<Track> tracks;
  final String? currentId;
  final bool isPlaying;
  final void Function(int index) onTap;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = constraints.maxWidth >= 1000
            ? 3
            : constraints.maxWidth >= 560
            ? 2
            : 1;
        const gap = 10.0;
        final tileWidth =
            (constraints.maxWidth - gap * (columns - 1)) / columns;
        return Wrap(
          spacing: gap,
          runSpacing: gap,
          children: [
            for (var i = 0; i < tracks.length; i++)
              SizedBox(
                width: tileWidth,
                child: _QuickPickTile(
                  track: tracks[i],
                  isCurrent: tracks[i].id == currentId,
                  isPlaying: isPlaying,
                  onTap: () => onTap(i),
                ),
              ),
          ],
        );
      },
    );
  }
}

class _QuickPickTile extends StatelessWidget {
  const _QuickPickTile({
    required this.track,
    required this.isCurrent,
    required this.isPlaying,
    required this.onTap,
  });

  final Track track;
  final bool isCurrent;
  final bool isPlaying;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final k = context.kiki;
    return Hoverable(
      cursor: SystemMouseCursors.click,
      builder: (context, hovered) => AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        decoration: BoxDecoration(
          color: hovered ? k.elevated : k.surface,
          borderRadius: BorderRadius.circular(10),
          boxShadow: hovered
              ? [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: k.isDark ? 0.3 : 0.1),
                    blurRadius: 16,
                    offset: const Offset(0, 6),
                  ),
                ]
              : null,
        ),
        clipBehavior: Clip.antiAlias,
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: onTap,
            child: Row(
              children: [
                ArtworkImage(
                  url: track.thumbnailUrl,
                  size: 60,
                  borderRadius: 0,
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        track.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 14,
                          color: isCurrent ? k.accent : k.text,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        track.artistText,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: 12, color: k.textSoft),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.only(right: 12, left: 8),
                  child: isCurrent
                      ? EqualizerBars(playing: isPlaying, size: 16)
                      : AnimatedOpacity(
                          opacity: hovered ? 1 : 0,
                          duration: const Duration(milliseconds: 160),
                          child: Container(
                            width: 32,
                            height: 32,
                            decoration: BoxDecoration(
                              color: k.gold,
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(
                              Icons.play_arrow_rounded,
                              size: 20,
                              color: KikiZikColors.onGold,
                            ),
                          ),
                        ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
