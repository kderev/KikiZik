import 'package:material_ui/material_ui.dart';
import '../../core/audio/kikizik_player_controller.dart';
import '../../core/models/music_models.dart';
import '../../core/storage/local_library_store.dart';
import '../../core/ytmusic/ytmusic_service.dart';
import '../widgets/artwork_image.dart';
import '../widgets/media_card.dart';
import '../widgets/track_tile.dart';

class ArtistDetailScreen extends StatefulWidget {
  const ArtistDetailScreen({
    super.key,
    required this.browseId,
    required this.ytMusic,
    required this.player,
    required this.library,
    required this.onBack,
    required this.onOpenCollection,
    required this.onOpenArtist,
  });

  final String browseId;
  final YtMusicService ytMusic;
  final KikiZikPlayerController player;
  final LocalLibraryStore library;
  final VoidCallback onBack;
  final void Function(String browseId) onOpenCollection;
  final void Function(String artistId) onOpenArtist;

  @override
  State<ArtistDetailScreen> createState() => _ArtistDetailScreenState();
}

class _ArtistDetailScreenState extends State<ArtistDetailScreen> {
  ArtistDetail? _artist;
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(covariant ArtistDetailScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.browseId != widget.browseId) {
      _load();
    }
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final detail = await widget.ytMusic.fetchArtist(widget.browseId);
      if (!mounted) return;
      setState(() {
        _artist = detail;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = 'Impossible de charger cet artiste ($e)';
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final artist = _artist;

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 12, 24, 8),
          child: Row(
            children: [
              IconButton(
                icon: const Icon(Icons.arrow_back_rounded),
                onPressed: widget.onBack,
              ),
              const SizedBox(width: 4),
              Expanded(
                child: Text(
                  artist?.name ?? 'Artiste',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ),
        Divider(height: 1, color: scheme.outline),
        Expanded(
          child: _loading
              ? const Center(child: CircularProgressIndicator())
              : _error != null || artist == null
                  ? Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            _error ?? 'Artiste introuvable',
                            style: TextStyle(color: scheme.onSurfaceVariant),
                          ),
                          const SizedBox(height: 12),
                          FilledButton.tonal(
                            onPressed: _load,
                            child: const Text('Reessayer'),
                          ),
                        ],
                      ),
                    )
                  : ListView(
                      padding: const EdgeInsets.only(bottom: 32),
                      children: [
                        Padding(
                          padding: const EdgeInsets.all(24),
                          child: Row(
                            children: [
                              ArtworkImage(
                                url: artist.thumbnailUrl,
                                size: 112,
                                isCircular: true,
                                fallbackIcon: Icons.person_rounded,
                              ),
                              const SizedBox(width: 20),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      artist.name,
                                      style: theme.textTheme.headlineSmall?.copyWith(
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                    if (artist.subscribers != null) ...[
                                      const SizedBox(height: 4),
                                      Text(
                                        artist.subscribers!,
                                        style: theme.textTheme.bodySmall?.copyWith(
                                          color: scheme.onSurfaceVariant,
                                        ),
                                      ),
                                    ],
                                    if (artist.topSongs.isNotEmpty) ...[
                                      const SizedBox(height: 14),
                                      FilledButton.icon(
                                        icon: const Icon(Icons.play_arrow_rounded, size: 18),
                                        label: const Text('Lire les titres populaires'),
                                        onPressed: () => widget.player.playTrackList(
                                          artist.topSongs,
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (artist.topSongs.isNotEmpty) ...[
                          Padding(
                            padding: const EdgeInsets.fromLTRB(24, 4, 24, 10),
                            child: Text(
                              'Titres populaires',
                              style: theme.textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 14),
                            child: Column(
                              children: artist.topSongs.asMap().entries.map((e) {
                                final track = e.value;
                                return TrackTile(
                                  track: track,
                                  indexNumber: e.key + 1,
                                  library: widget.library,
                                  isCurrent: widget.player.currentTrack?.id == track.id,
                                  isPlaying: widget.player.isPlaying,
                                  onTap: () => widget.player.playTrackList(
                                    artist.topSongs,
                                    startIndex: e.key,
                                  ),
                                  onPlayNext: () => widget.player.playNext(track),
                                  onAddToQueue: () => widget.player.addToQueue(track),
                                  onOpenArtist: widget.onOpenArtist,
                                  onOpenAlbum: widget.onOpenCollection,
                                );
                              }).toList(),
                            ),
                          ),
                        ],
                        if (artist.albums.isNotEmpty) ...[
                          Padding(
                            padding: const EdgeInsets.fromLTRB(24, 24, 24, 10),
                            child: Text(
                              'Albums',
                              style: theme.textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          SizedBox(
                            height: 222,
                            child: ListView.separated(
                              scrollDirection: Axis.horizontal,
                              padding: const EdgeInsets.symmetric(horizontal: 18),
                              itemCount: artist.albums.length,
                              separatorBuilder: (_, _) => const SizedBox(width: 6),
                              itemBuilder: (_, idx) {
                                final album = artist.albums[idx];
                                return MediaCard(
                                  title: album.title,
                                  subtitle: album.subtitle,
                                  thumbnailUrl: album.thumbnailUrl,
                                  onTap: () => widget.onOpenCollection(album.id),
                                );
                              },
                            ),
                          ),
                        ],
                        if (artist.singles.isNotEmpty) ...[
                          Padding(
                            padding: const EdgeInsets.fromLTRB(24, 24, 24, 10),
                            child: Text(
                              'Singles et EP',
                              style: theme.textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          SizedBox(
                            height: 222,
                            child: ListView.separated(
                              scrollDirection: Axis.horizontal,
                              padding: const EdgeInsets.symmetric(horizontal: 18),
                              itemCount: artist.singles.length,
                              separatorBuilder: (_, _) => const SizedBox(width: 6),
                              itemBuilder: (_, idx) {
                                final single = artist.singles[idx];
                                return MediaCard(
                                  title: single.title,
                                  subtitle: single.subtitle,
                                  thumbnailUrl: single.thumbnailUrl,
                                  onTap: () => widget.onOpenCollection(single.id),
                                );
                              },
                            ),
                          ),
                        ],
                      ],
                    ),
        ),
      ],
    );
  }
}
