import 'package:material_ui/material_ui.dart';
import '../../core/audio/kikizik_player_controller.dart';
import '../../core/models/music_models.dart';
import '../../core/storage/local_library_store.dart';
import '../../core/ytmusic/ytmusic_service.dart';
import '../widgets/artwork_image.dart';
import '../widgets/track_tile.dart';

class CollectionDetailScreen extends StatefulWidget {
  const CollectionDetailScreen({
    super.key,
    required this.ytMusic,
    required this.player,
    required this.library,
    required this.onBack,
    required this.onOpenArtist,
    required this.onOpenCollection,
    this.browseId,
    this.localPlaylistId,
  });

  final YtMusicService ytMusic;
  final KikiZikPlayerController player;
  final LocalLibraryStore library;
  final VoidCallback onBack;
  final void Function(String artistId) onOpenArtist;
  final void Function(String browseId) onOpenCollection;
  final String? browseId;
  final String? localPlaylistId;

  @override
  State<CollectionDetailScreen> createState() => _CollectionDetailScreenState();
}

class _CollectionDetailScreenState extends State<CollectionDetailScreen> {
  CollectionDetail? _remoteDetail;
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(covariant CollectionDetailScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.browseId != widget.browseId ||
        oldWidget.localPlaylistId != widget.localPlaylistId) {
      _load();
    }
  }

  Future<void> _load() async {
    if (widget.localPlaylistId != null) {
      setState(() {
        _loading = false;
        _error = null;
      });
      return;
    }

    final id = widget.browseId;
    if (id == null) return;

    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final detail = await widget.ytMusic.fetchCollection(id);
      if (!mounted) return;
      setState(() {
        _remoteDetail = detail;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = 'Impossible de charger cette collection ($e)';
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    final localPlaylist = widget.localPlaylistId == null
        ? null
        : widget.library.playlists
            .where((p) => p.id == widget.localPlaylistId)
            .firstOrNull;

    final title = localPlaylist?.name ?? _remoteDetail?.title ?? 'Collection';
    final subtitle = localPlaylist != null
        ? 'Playlist locale • ${localPlaylist.tracks.length} titres'
        : _remoteDetail?.subtitle;
    final thumbnail = localPlaylist != null
        ? (localPlaylist.tracks.isNotEmpty
            ? localPlaylist.tracks.first.thumbnailUrl
            : null)
        : _remoteDetail?.thumbnailUrl;
    final tracks = localPlaylist?.tracks ?? _remoteDetail?.tracks ?? const <Track>[];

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
                  title,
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
              : _error != null
                  ? Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(_error!, style: TextStyle(color: scheme.onSurfaceVariant)),
                          const SizedBox(height: 12),
                          FilledButton.tonal(
                            onPressed: _load,
                            child: const Text('Reessayer'),
                          ),
                        ],
                      ),
                    )
                  : ListView(
                      padding: const EdgeInsets.fromLTRB(24, 24, 24, 32),
                      children: [
                        Wrap(
                          spacing: 20,
                          runSpacing: 16,
                          crossAxisAlignment: WrapCrossAlignment.end,
                          children: [
                            ArtworkImage(
                              url: thumbnail,
                              size: 160,
                              borderRadius: 10,
                              fallbackIcon: Icons.album_rounded,
                            ),
                            ConstrainedBox(
                              constraints: const BoxConstraints(maxWidth: 520),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    title,
                                    style: theme.textTheme.headlineSmall?.copyWith(
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  if (subtitle != null && subtitle.isNotEmpty) ...[
                                    const SizedBox(height: 6),
                                    Text(
                                      subtitle,
                                      style: theme.textTheme.bodyMedium?.copyWith(
                                        color: scheme.onSurfaceVariant,
                                      ),
                                    ),
                                  ],
                                  const SizedBox(height: 16),
                                  Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      FilledButton.icon(
                                        icon: const Icon(Icons.play_arrow_rounded, size: 18),
                                        label: const Text('Tout lire'),
                                        onPressed: tracks.isEmpty
                                            ? null
                                            : () => widget.player.playTrackList(tracks),
                                      ),
                                      const SizedBox(width: 10),
                                      OutlinedButton.icon(
                                        icon: const Icon(Icons.shuffle_rounded, size: 18),
                                        label: const Text('Aleatoire'),
                                        onPressed: tracks.isEmpty
                                            ? null
                                            : () => widget.player.playTrackList(
                                                tracks,
                                                shuffle: true,
                                              ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 24),
                        if (tracks.isEmpty)
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 32),
                            child: Text(
                              'Aucun titre dans cette liste.',
                              style: TextStyle(color: scheme.onSurfaceVariant),
                            ),
                          )
                        else
                          ...tracks.asMap().entries.map((entry) {
                            final idx = entry.key;
                            final track = entry.value;
                            return TrackTile(
                              track: track,
                              indexNumber: idx + 1,
                              library: widget.library,
                              isCurrent: widget.player.currentTrack?.id == track.id,
                              isPlaying: widget.player.isPlaying,
                              onTap: () => widget.player.playTrackList(
                                tracks,
                                startIndex: idx,
                              ),
                              onPlayNext: () => widget.player.playNext(track),
                              onAddToQueue: () => widget.player.addToQueue(track),
                              onOpenArtist: widget.onOpenArtist,
                              onOpenAlbum: widget.onOpenCollection,
                              onRemoveFromPlaylist: localPlaylist == null
                                  ? null
                                  : () => widget.library.removeTrackFromPlaylist(
                                      localPlaylist.id,
                                      track.id,
                                    ),
                            );
                          }),
                      ],
                    ),
        ),
      ],
    );
  }
}
