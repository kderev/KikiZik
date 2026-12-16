import 'package:material_ui/material_ui.dart';

import '../../core/audio/kikizik_player_controller.dart';
import '../../core/storage/local_library_store.dart';
import '../theme/kikizik_theme.dart';
import '../widgets/artwork_image.dart';
import '../widgets/kiki_ui.dart';
import '../widgets/listening_state.dart';
import '../widgets/track_tile.dart';

class LibraryScreen extends StatefulWidget {
  const LibraryScreen({
    super.key,
    required this.library,
    required this.player,
    required this.onOpenLocalPlaylist,
    required this.onOpenArtist,
    required this.onOpenCollection,
  });

  final LocalLibraryStore library;
  final KikiZikPlayerController player;
  final void Function(String localPlaylistId) onOpenLocalPlaylist;
  final void Function(String artistId) onOpenArtist;
  final void Function(String browseId) onOpenCollection;

  @override
  State<LibraryScreen> createState() => _LibraryScreenState();
}

class _LibraryScreenState extends State<LibraryScreen> {
  int _segment = 0; // 0: Favoris, 1: Playlists, 2: Historique

  @override
  Widget build(BuildContext context) {
    final k = context.kiki;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ScreenHeader(
          eyebrow: 'Collection personnelle',
          title: 'Bibliothèque',
          tagline: 'Tes coups de cœur, tes playlists et tes séances passées.',
          padding: const EdgeInsets.fromLTRB(28, 28, 28, 16),
          actions: [
            FilledButton.icon(
              icon: const Icon(Icons.add_rounded, size: 19),
              label: const Text('Nouvelle playlist'),
              onPressed: () => _showCreatePlaylistDialog(context),
            ),
          ],
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(28, 0, 28, 14),
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: SegmentedButton<int>(
              segments: [
                ButtonSegment(
                  value: 0,
                  icon: const Icon(Icons.favorite_rounded, size: 16),
                  label: Text('Favoris (${widget.library.likedTracks.length})'),
                ),
                ButtonSegment(
                  value: 1,
                  icon: const Icon(Icons.queue_music_rounded, size: 16),
                  label: Text('Playlists (${widget.library.playlists.length})'),
                ),
                ButtonSegment(
                  value: 2,
                  icon: const Icon(Icons.history_rounded, size: 16),
                  label: Text(
                    'Historique (${widget.library.recentTracks.length})',
                  ),
                ),
              ],
              selected: {_segment},
              onSelectionChanged: (set) => setState(() => _segment = set.first),
            ),
          ),
        ),
        Divider(height: 1, color: k.line),
        Expanded(
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 220),
            child: KeyedSubtree(
              key: ValueKey(_segment),
              child: switch (_segment) {
                0 => _buildLiked(context, k),
                1 => _buildPlaylists(context, k),
                _ => _buildHistory(context, k),
              },
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildLiked(BuildContext context, KikiPalette k) {
    final liked = widget.library.likedTracks;
    if (liked.isEmpty) {
      return const ListeningState(
        icon: Icons.favorite_border_rounded,
        title: 'Aucun coup de cœur',
        description: 'Utilise le cœur à côté d’un titre pour le retrouver ici.',
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 40),
      itemCount: liked.length + 1,
      itemBuilder: (context, index) {
        if (index == 0) {
          return Padding(
            padding: const EdgeInsets.fromLTRB(10, 0, 10, 16),
            child: Wrap(
              spacing: 10,
              runSpacing: 10,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                FilledButton.icon(
                  icon: const Icon(Icons.play_arrow_rounded, size: 20),
                  label: const Text('Lire les favoris'),
                  onPressed: () => widget.player.playTrackList(liked),
                ),
                OutlinedButton.icon(
                  icon: const Icon(Icons.shuffle_rounded, size: 18),
                  label: const Text('Aléatoire'),
                  onPressed: () =>
                      widget.player.playTrackList(liked, shuffle: true),
                ),
                const SizedBox(width: 4),
                Eyebrow(
                  '${liked.length} titres sauvegardés',
                  color: k.textSoft,
                ),
              ],
            ),
          );
        }
        final track = liked[index - 1];
        return TrackTile(
          track: track,
          indexNumber: index,
          library: widget.library,
          isCurrent: widget.player.currentTrack?.id == track.id,
          isPlaying: widget.player.isPlaying,
          onTap: () =>
              widget.player.playTrackList(liked, startIndex: index - 1),
          onPlayNext: () => widget.player.playNext(track),
          onAddToQueue: () => widget.player.addToQueue(track),
          onOpenArtist: widget.onOpenArtist,
          onOpenAlbum: widget.onOpenCollection,
        );
      },
    );
  }

  Widget _buildPlaylists(BuildContext context, KikiPalette k) {
    final playlists = widget.library.playlists;
    if (playlists.isEmpty) {
      return ListeningState(
        icon: Icons.queue_music_rounded,
        title: 'Aucune playlist locale',
        description:
            'Assemble tes propres sélections pour les garder sous la main.',
        action: FilledButton.icon(
          icon: const Icon(Icons.add_rounded, size: 19),
          label: const Text('Créer une playlist'),
          onPressed: () => _showCreatePlaylistDialog(context),
        ),
      );
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        final cols = constraints.maxWidth >= 1080
            ? 5
            : constraints.maxWidth >= 820
            ? 4
            : constraints.maxWidth >= 560
            ? 3
            : 2;
        return GridView.builder(
          padding: const EdgeInsets.fromLTRB(24, 24, 24, 40),
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: cols,
            crossAxisSpacing: 16,
            mainAxisSpacing: 20,
            childAspectRatio: 0.78,
          ),
          itemCount: playlists.length,
          itemBuilder: (context, idx) {
            final playlist = playlists[idx];
            final cover = playlist.tracks.isNotEmpty
                ? playlist.tracks.first.thumbnailUrl
                : null;
            return _PlaylistCard(
              name: playlist.name,
              trackCount: playlist.tracks.length,
              coverUrl: cover,
              onTap: () => widget.onOpenLocalPlaylist(playlist.id),
              onDelete: () =>
                  _confirmDeletePlaylist(context, playlist.id, playlist.name),
            );
          },
        );
      },
    );
  }

  Widget _buildHistory(BuildContext context, KikiPalette k) {
    final recent = widget.library.recentTracks;
    if (recent.isEmpty) {
      return const ListeningState(
        icon: Icons.history_rounded,
        title: 'Aucune écoute récente',
        description: 'Les titres écoutés apparaîtront ici au fil des séances.',
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 40),
      itemCount: recent.length,
      itemBuilder: (context, idx) {
        final track = recent[idx];
        return TrackTile(
          track: track,
          indexNumber: idx + 1,
          library: widget.library,
          isCurrent: widget.player.currentTrack?.id == track.id,
          isPlaying: widget.player.isPlaying,
          onTap: () => widget.player.playTrack(track),
          onPlayNext: () => widget.player.playNext(track),
          onAddToQueue: () => widget.player.addToQueue(track),
          onOpenArtist: widget.onOpenArtist,
          onOpenAlbum: widget.onOpenCollection,
        );
      },
    );
  }

  Future<void> _showCreatePlaylistDialog(BuildContext context) async {
    final controller = TextEditingController();
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('NOUVELLE PLAYLIST'),
        content: SizedBox(
          width: 360,
          child: TextField(
            controller: controller,
            autofocus: true,
            decoration: const InputDecoration(hintText: 'Nom de la playlist…'),
            onSubmitted: (val) async {
              if (val.trim().isEmpty) return;
              await widget.library.createPlaylist(val);
              if (ctx.mounted) Navigator.of(ctx).pop();
            },
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Annuler'),
          ),
          FilledButton(
            onPressed: () async {
              if (controller.text.trim().isEmpty) return;
              await widget.library.createPlaylist(controller.text);
              if (ctx.mounted) Navigator.of(ctx).pop();
            },
            child: const Text('Créer'),
          ),
        ],
      ),
    );
    controller.dispose();
  }

  Future<void> _confirmDeletePlaylist(
    BuildContext context,
    String playlistId,
    String playlistName,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('SUPPRIMER LA PLAYLIST'),
        content: Text('Supprimer définitivement « $playlistName » ?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Annuler'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Supprimer'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await widget.library.deletePlaylist(playlistId);
    }
  }
}

class _PlaylistCard extends StatelessWidget {
  const _PlaylistCard({
    required this.name,
    required this.trackCount,
    required this.coverUrl,
    required this.onTap,
    required this.onDelete,
  });

  final String name;
  final int trackCount;
  final String? coverUrl;
  final VoidCallback onTap;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final k = context.kiki;
    return Hoverable(
      cursor: SystemMouseCursors.click,
      builder: (context, hovered) => Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(14),
          hoverColor: Colors.transparent,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 220),
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: hovered ? k.elevated : k.surface,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: hovered ? k.lineStrong : k.line),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: LayoutBuilder(
                    builder: (context, c) {
                      final side = c.maxWidth;
                      return Stack(
                        children: [
                          Positioned.fill(
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(8),
                              child: AnimatedScale(
                                scale: hovered ? 1.03 : 1,
                                duration: const Duration(milliseconds: 360),
                                curve: Curves.easeOutCubic,
                                child: ArtworkImage(
                                  url: coverUrl,
                                  size: side,
                                  borderRadius: 8,
                                  fallbackIcon: Icons.queue_music_rounded,
                                ),
                              ),
                            ),
                          ),
                          Positioned(
                            top: 6,
                            right: 6,
                            child: AnimatedOpacity(
                              opacity: hovered ? 1 : 0,
                              duration: const Duration(milliseconds: 180),
                              child: Material(
                                color: Colors.black.withValues(alpha: 0.62),
                                shape: const CircleBorder(),
                                child: IconButton(
                                  icon: const Icon(
                                    Icons.delete_outline_rounded,
                                    size: 16,
                                    color: KikiZikColors.cream,
                                  ),
                                  visualDensity: VisualDensity.compact,
                                  tooltip: 'Supprimer la playlist',
                                  onPressed: onDelete,
                                ),
                              ),
                            ),
                          ),
                        ],
                      );
                    },
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 14.5,
                    color: hovered ? k.accent : k.text,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '$trackCount ${trackCount > 1 ? 'titres' : 'titre'}',
                  style: KikiText.mono(color: k.textSoft, size: 11),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
