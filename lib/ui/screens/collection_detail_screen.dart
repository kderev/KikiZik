import 'package:material_ui/material_ui.dart';

import '../../core/audio/kikizik_player_controller.dart';
import '../../core/models/music_models.dart';
import '../../core/storage/local_library_store.dart';
import '../../core/ytmusic/ytmusic_service.dart';
import '../theme/kikizik_theme.dart';
import '../widgets/artwork_image.dart';
import '../widgets/kiki_ui.dart';
import '../widgets/listening_state.dart';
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
  int _loadToken = 0;

  @override
  void initState() {
    super.initState();
    if (widget.localPlaylistId != null) {
      _loading = false;
    } else {
      _load(fromInit: true);
    }
  }

  @override
  void didUpdateWidget(covariant CollectionDetailScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.browseId != widget.browseId ||
        oldWidget.localPlaylistId != widget.localPlaylistId) {
      _load();
    }
  }

  Future<void> _load({bool fromInit = false}) async {
    final token = ++_loadToken;
    if (widget.localPlaylistId != null) {
      if (!fromInit) {
        setState(() {
          _remoteDetail = null;
          _loading = false;
          _error = null;
        });
      }
      return;
    }

    final id = widget.browseId;
    if (id == null) {
      if (!fromInit) {
        setState(() {
          _remoteDetail = null;
          _loading = false;
          _error = null;
        });
      } else {
        _loading = false;
      }
      return;
    }

    if (!fromInit) {
      setState(() {
        _remoteDetail = null;
        _loading = true;
        _error = null;
      });
    }

    try {
      final detail = await widget.ytMusic.fetchCollection(id);
      if (!mounted || token != _loadToken) return;
      setState(() {
        _remoteDetail = detail;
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

  String _formatTotalDuration(List<Track> tracks) {
    final total = tracks.fold<int>(
      0,
      (sum, t) => sum + (t.durationSeconds ?? 0),
    );
    if (total <= 0) return '';
    final hours = total ~/ 3600;
    final mins = (total % 3600) ~/ 60;
    if (hours > 0) return '${hours}h ${mins.toString().padLeft(2, '0')} min';
    return '$mins min';
  }

  @override
  Widget build(BuildContext context) {
    final k = context.kiki;

    final localPlaylist = widget.localPlaylistId == null
        ? null
        : widget.library.playlists
              .where((p) => p.id == widget.localPlaylistId)
              .firstOrNull;

    if (widget.localPlaylistId != null && localPlaylist == null) {
      return Column(
        children: [
          _topBar('Playlist'),
          Expanded(
            child: ListeningState(
              icon: Icons.queue_music_rounded,
              title: 'Playlist introuvable',
              description: 'Cette playlist locale a peut-être été supprimée.',
              action: FilledButton(
                onPressed: widget.onBack,
                child: const Text('Retour'),
              ),
            ),
          ),
        ],
      );
    }

    final title = localPlaylist?.name ?? _remoteDetail?.title ?? 'Collection';
    final kindLabel = localPlaylist != null
        ? 'Playlist locale'
        : (_remoteDetail?.isAlbum ?? false)
        ? 'Album'
        : 'Playlist';
    final subtitle = localPlaylist != null
        ? '${localPlaylist.tracks.length} ${localPlaylist.tracks.length > 1 ? 'titres' : 'titre'}'
        : _remoteDetail?.subtitle;
    final description = _remoteDetail?.description;
    final thumbnail = localPlaylist != null
        ? (localPlaylist.tracks.isNotEmpty
              ? localPlaylist.tracks.first.thumbnailUrl
              : null)
        : _remoteDetail?.thumbnailUrl;
    final tracks =
        localPlaylist?.tracks ?? _remoteDetail?.tracks ?? const <Track>[];
    final totalDur = _formatTotalDuration(tracks);

    if (_loading) {
      return Column(
        children: [
          _topBar(title),
          const Expanded(
            child: ListeningState(title: 'Chargement de la sélection…'),
          ),
        ],
      );
    }

    if (_error != null) {
      return Column(
        children: [
          _topBar(title),
          Expanded(
            child: ListeningState(
              icon: Icons.cloud_off_rounded,
              title: 'Collection indisponible',
              description: _error,
              action: FilledButton.icon(
                icon: const Icon(Icons.refresh_rounded, size: 18),
                onPressed: _load,
                label: const Text('Réessayer'),
              ),
            ),
          ),
        ],
      );
    }

    final width = MediaQuery.sizeOf(context).width;
    final narrow = width < 680;
    const heroText = KikiZikColors.cream;

    return CustomScrollView(
      slivers: [
        SliverList.list(
          children: [
            Padding(
              padding: EdgeInsets.fromLTRB(
                narrow ? 12 : 24,
                narrow ? 12 : 20,
                narrow ? 12 : 24,
                8,
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(18),
                child: Container(
                  color: const Color(0xFF151812),
                  child: Stack(
                    children: [
                      if (thumbnail != null && thumbnail.isNotEmpty)
                        Positioned.fill(
                          child: ColorFiltered(
                            colorFilter: kSepiaPrint,
                            child: Image.network(
                              thumbnail,
                              fit: BoxFit.cover,
                              excludeFromSemantics: true,
                              errorBuilder: (_, _, _) =>
                                  const SizedBox.shrink(),
                            ),
                          ),
                        ),
                      const Positioned.fill(
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                              colors: [
                                Color(0xEE10130F),
                                Color(0xDF141712),
                                Color(0xF5101211),
                              ],
                            ),
                          ),
                        ),
                      ),
                      const Positioned.fill(child: FilmGrain(opacity: 0.06)),
                      Padding(
                        padding: EdgeInsets.fromLTRB(
                          narrow ? 18 : 34,
                          narrow ? 18 : 26,
                          narrow ? 18 : 34,
                          narrow ? 24 : 32,
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                GlassIconButton(
                                  icon: Icons.arrow_back_rounded,
                                  tooltip: 'Retour',
                                  onPressed: widget.onBack,
                                ),
                                const SizedBox(width: 14),
                                Expanded(
                                  child: Eyebrow(
                                    kindLabel,
                                    color: KikiZikColors.gold,
                                  ),
                                ),
                              ],
                            ),
                            SizedBox(height: narrow ? 20 : 28),
                            Wrap(
                              spacing: 26,
                              runSpacing: 20,
                              crossAxisAlignment: WrapCrossAlignment.end,
                              children: [
                                ArtworkImage(
                                  url: thumbnail,
                                  size: narrow ? 156 : 196,
                                  borderRadius: 8,
                                  fallbackIcon: Icons.album_rounded,
                                  shadow: true,
                                ),
                                ConstrainedBox(
                                  constraints: const BoxConstraints(
                                    maxWidth: 560,
                                  ),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Text(
                                        title.toUpperCase(),
                                        style: KikiText.display(
                                          narrow ? 42 : 62,
                                          color: heroText,
                                        ),
                                      ),
                                      if (subtitle != null &&
                                          subtitle.isNotEmpty) ...[
                                        const SizedBox(height: 8),
                                        Text(
                                          totalDur.isNotEmpty &&
                                                  !subtitle.contains('min')
                                              ? '$subtitle  ·  $totalDur'
                                              : subtitle,
                                          style: KikiText.serif(
                                            narrow ? 19 : 23,
                                            color: KikiZikColors.goldPale,
                                          ),
                                        ),
                                      ],
                                      if (description != null &&
                                          description.isNotEmpty) ...[
                                        const SizedBox(height: 10),
                                        Text(
                                          description,
                                          maxLines: 3,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                            color: KikiZikColors.faint,
                                            fontSize: 13.5,
                                            height: 1.5,
                                          ),
                                        ),
                                      ],
                                      const SizedBox(height: 22),
                                      Wrap(
                                        spacing: 10,
                                        runSpacing: 10,
                                        crossAxisAlignment:
                                            WrapCrossAlignment.center,
                                        children: [
                                          FilledButton.icon(
                                            icon: const Icon(
                                              Icons.play_arrow_rounded,
                                              size: 20,
                                            ),
                                            label: const Text('Tout lire'),
                                            onPressed: tracks.isEmpty
                                                ? null
                                                : () => widget.player
                                                      .playTrackList(tracks),
                                          ),
                                          OutlinedButton.icon(
                                            style: OutlinedButton.styleFrom(
                                              foregroundColor: heroText,
                                              side: const BorderSide(
                                                color: Color(0x66F4F0E6),
                                              ),
                                            ),
                                            icon: const Icon(
                                              Icons.shuffle_rounded,
                                              size: 18,
                                            ),
                                            label: const Text('Aléatoire'),
                                            onPressed: tracks.isEmpty
                                                ? null
                                                : () => widget.player
                                                      .playTrackList(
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
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            SectionHeader(
              index: 1,
              title: 'Programme',
              trailing: Text(
                '${tracks.length} ${tracks.length > 1 ? 'TITRES' : 'TITRE'}',
                style: KikiText.eyebrow(color: k.textSoft),
              ),
            ),
            if (tracks.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 28),
                child: ListeningState(
                  icon: Icons.queue_music_rounded,
                  title: 'Aucun titre dans cette liste',
                  description: 'Ajoute des morceaux depuis leur menu d’options pour la remplir.',
                ),
              ),
          ],
        ),
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(18, 0, 18, 44),
          sliver: SliverList.builder(
            itemCount: tracks.length,
            itemBuilder: (_, idx) {
              final track = tracks[idx];
              return TrackTile(
                track: track,
                indexNumber: idx + 1,
                library: widget.library,
                isCurrent: widget.player.currentTrack?.id == track.id,
                isPlaying: widget.player.isPlaying,
                onTap: () =>
                    widget.player.playTrackList(tracks, startIndex: idx),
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
            },
          ),
        ),
      ],
    );
  }

  Widget _topBar(String title) {
    final k = context.kiki;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 24, 8),
      child: Row(
        children: [
          IconButton(
            icon: const Icon(Icons.arrow_back_rounded),
            tooltip: 'Retour',
            onPressed: widget.onBack,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              title.toUpperCase(),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: KikiText.display(26, color: k.text),
            ),
          ),
        ],
      ),
    );
  }
}
