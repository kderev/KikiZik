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
  int _loadToken = 0;

  @override
  void initState() {
    super.initState();
    _load(fromInit: true);
  }

  @override
  void didUpdateWidget(covariant ArtistDetailScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.browseId != widget.browseId) {
      _load();
    }
  }

  Future<void> _load({bool fromInit = false}) async {
    final token = ++_loadToken;
    if (!fromInit) {
      setState(() {
        _loading = true;
        _error = null;
      });
    }
    try {
      final detail = await widget.ytMusic.fetchArtist(widget.browseId);
      if (!mounted || token != _loadToken) return;
      setState(() {
        _artist = detail;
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
    final k = context.kiki;
    final artist = _artist;

    if (_loading) {
      return Column(
        children: [
          _topBar('Artiste', k),
          const Expanded(
            child: ListeningState(title: 'Chargement du portrait…'),
          ),
        ],
      );
    }

    if (_error != null || artist == null) {
      return Column(
        children: [
          _topBar('Artiste', k),
          Expanded(
            child: ListeningState(
              icon: Icons.cloud_off_rounded,
              title: 'Artiste indisponible',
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
    var sectionIndex = 0;

    return ListView(
      padding: const EdgeInsets.only(bottom: 44),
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
                  if (artist.thumbnailUrl != null &&
                      artist.thumbnailUrl!.isNotEmpty)
                    Positioned(
                      top: 0,
                      bottom: 0,
                      right: 0,
                      width: narrow ? width : width * 0.56,
                      child: ColorFiltered(
                        colorFilter: kSepiaPrint,
                        child: Image.network(
                          artist.thumbnailUrl!,
                          fit: BoxFit.cover,
                          alignment: const Alignment(0, -0.35),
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
                              ? const [Color(0xF010130F), Color(0xCC10130F)]
                              : const [
                                  Color(0xFB10130F),
                                  Color(0xEC11150F),
                                  Color(0x99151810),
                                  Color(0x00151810),
                                ],
                          stops: narrow ? null : const [0.0, 0.4, 0.65, 0.94],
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
                          stops: [0, 0.42],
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
                      narrow ? 24 : 34,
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
                            const Expanded(
                              child: Eyebrow(
                                'Portrait / Artiste',
                                color: KikiZikColors.gold,
                              ),
                            ),
                          ],
                        ),
                        SizedBox(height: narrow ? 20 : 28),
                        Wrap(
                          spacing: 24,
                          runSpacing: 18,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            ArtworkImage(
                              url: artist.thumbnailUrl,
                              size: narrow ? 118 : 148,
                              isCircular: true,
                              fallbackIcon: Icons.person_rounded,
                              shadow: true,
                            ),
                            ConstrainedBox(
                              constraints: const BoxConstraints(maxWidth: 560),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    artist.name.toUpperCase(),
                                    style: KikiText.display(
                                      narrow ? 46 : 72,
                                      color: heroText,
                                    ),
                                  ),
                                  if (artist.subscribers != null) ...[
                                    const SizedBox(height: 6),
                                    Text(
                                      artist.subscribers!,
                                      style: KikiText.serif(
                                        narrow ? 19 : 23,
                                        color: KikiZikColors.goldPale,
                                      ),
                                    ),
                                  ],
                                  if (artist.description != null &&
                                      artist.description!.isNotEmpty) ...[
                                    const SizedBox(height: 10),
                                    Text(
                                      artist.description!,
                                      maxLines: 3,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        color: KikiZikColors.faint,
                                        fontSize: 13.5,
                                        height: 1.5,
                                      ),
                                    ),
                                  ],
                                  if (artist.topSongs.isNotEmpty) ...[
                                    const SizedBox(height: 20),
                                    Wrap(
                                      spacing: 10,
                                      runSpacing: 10,
                                      children: [
                                        FilledButton.icon(
                                          icon: const Icon(
                                            Icons.play_arrow_rounded,
                                            size: 20,
                                          ),
                                          label: const Text(
                                            'Lire les titres populaires',
                                          ),
                                          onPressed: () => widget.player
                                              .playTrackList(artist.topSongs),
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
                                          onPressed: () =>
                                              widget.player.playTrackList(
                                                artist.topSongs,
                                                shuffle: true,
                                              ),
                                        ),
                                      ],
                                    ),
                                  ],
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
        if (artist.topSongs.isNotEmpty) ...[
          SectionHeader(index: ++sectionIndex, title: 'Titres populaires'),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 18),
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
          SectionHeader(index: ++sectionIndex, title: 'Albums'),
          MediaShelf(
            itemCount: artist.albums.length,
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
        ],
        if (artist.singles.isNotEmpty) ...[
          SectionHeader(index: ++sectionIndex, title: 'Singles et EP'),
          MediaShelf(
            itemCount: artist.singles.length,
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
        ],
      ],
    );
  }

  Widget _topBar(String title, KikiPalette k) {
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
