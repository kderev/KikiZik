import 'package:material_ui/material_ui.dart';

import '../../core/audio/kikizik_player_controller.dart';
import '../../core/models/music_models.dart';
import '../../core/storage/local_library_store.dart';
import '../../core/ytmusic/ytmusic_service.dart';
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

  @override
  void initState() {
    super.initState();
    _loadHome();
  }

  Future<void> _loadHome() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final shelves = await widget.ytMusic.fetchHome();
      if (!mounted) return;
      setState(() {
        _shelves = shelves;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = 'Impossible de charger l\'accueil YouTube Music ($e)';
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final recents = widget.library.recentTracks;

    return RefreshIndicator(
      onRefresh: _loadHome,
      child: CustomScrollView(
        slivers: [
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(24, 24, 24, 12),
              child: Row(
                children: [
                  Text(
                    'Accueil',
                    style: theme.textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const Spacer(),
                  IconButton(
                    icon: const Icon(Icons.search_rounded),
                    tooltip: 'Rechercher',
                    onPressed: widget.onJumpToSearch,
                  ),
                  IconButton(
                    icon: const Icon(Icons.refresh_rounded),
                    tooltip: 'Actualiser',
                    onPressed: _loadHome,
                  ),
                ],
              ),
            ),
          ),

          if (recents.isNotEmpty) ...[
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(24, 8, 24, 8),
                child: Text(
                  'Écoutes récentes',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 14),
                child: Column(
                  children: recents.take(4).map((track) {
                    final isCurrent =
                        widget.player.currentTrack?.id == track.id;
                    return TrackTile(
                      track: track,
                      library: widget.library,
                      isCurrent: isCurrent,
                      isPlaying: widget.player.isPlaying,
                      onTap: () => widget.player.playTrack(track),
                      onPlayNext: () => widget.player.playNext(track),
                      onAddToQueue: () => widget.player.addToQueue(track),
                      onOpenArtist: widget.onOpenArtist,
                      onOpenAlbum: widget.onOpenCollection,
                    );
                  }).toList(),
                ),
              ),
            ),
            const SliverToBoxAdapter(child: SizedBox(height: 16)),
          ],

          if (_loading)
            const SliverFillRemaining(
              hasScrollBody: false,
              child: ListeningState(title: 'Chargement de la découverte'),
            )
          else if (_error != null)
            SliverFillRemaining(
              hasScrollBody: false,
              child: ListeningState(
                icon: Icons.cloud_off_rounded,
                title: 'Découverte indisponible',
                description: _error,
                action: FilledButton.tonal(
                  onPressed: _loadHome,
                  child: const Text('Réessayer'),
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
                (context, index) => _buildShelf(context, _shelves[index]),
                childCount: _shelves.length,
              ),
            ),

          const SliverToBoxAdapter(child: SizedBox(height: 32)),
        ],
      ),
    );
  }

  Widget _buildShelf(BuildContext context, HomeShelf shelf) {
    final theme = Theme.of(context);
    final allTracks = shelf.items.every((e) => e is TrackEntry);

    return Padding(
      padding: const EdgeInsets.only(bottom: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 4, 24, 10),
            child: Text(
              shelf.title,
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          if (allTracks)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14),
              child: Column(
                children: shelf.items.take(6).map((entry) {
                  final track = (entry as TrackEntry).track;
                  return TrackTile(
                    track: track,
                    library: widget.library,
                    isCurrent: widget.player.currentTrack?.id == track.id,
                    isPlaying: widget.player.isPlaying,
                    onTap: () => widget.player.playTrack(track),
                    onPlayNext: () => widget.player.playNext(track),
                    onAddToQueue: () => widget.player.addToQueue(track),
                    onOpenArtist: widget.onOpenArtist,
                    onOpenAlbum: widget.onOpenCollection,
                  );
                }).toList(),
              ),
            )
          else
            SizedBox(
              height: 178 + MediaQuery.textScalerOf(context).scale(44),
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 18),
                itemCount: shelf.items.length,
                separatorBuilder: (_, _) => const SizedBox(width: 6),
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
            ),
        ],
      ),
    );
  }
}
