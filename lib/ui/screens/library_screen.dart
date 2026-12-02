import 'package:material_ui/material_ui.dart';
import '../../core/audio/kikizik_player_controller.dart';
import '../../core/storage/local_library_store.dart';
import '../widgets/artwork_image.dart';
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
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(24, 24, 24, 14),
          child: Row(
            children: [
              Text(
                'Bibliotheque',
                style: theme.textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const Spacer(),
              OutlinedButton.icon(
                icon: const Icon(Icons.add_rounded, size: 18),
                label: const Text('Nouvelle playlist'),
                onPressed: () => _showCreatePlaylistDialog(context),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(24, 0, 24, 12),
          child: SegmentedButton<int>(
            segments: [
              ButtonSegment(
                value: 0,
                label: Text('Favoris (${widget.library.likedTracks.length})'),
              ),
              ButtonSegment(
                value: 1,
                label: Text('Playlists (${widget.library.playlists.length})'),
              ),
              ButtonSegment(
                value: 2,
                label: Text('Historique (${widget.library.recentTracks.length})'),
              ),
            ],
            selected: {_segment},
            onSelectionChanged: (set) => setState(() => _segment = set.first),
          ),
        ),
        Divider(height: 1, color: scheme.outline),
        Expanded(
          child: switch (_segment) {
            0 => _buildLiked(theme, scheme),
            1 => _buildPlaylists(theme, scheme),
            _ => _buildHistory(theme, scheme),
          },
        ),
      ],
    );
  }

  Widget _buildLiked(ThemeData theme, ColorScheme scheme) {
    final liked = widget.library.likedTracks;
    if (liked.isEmpty) {
      return Center(
        child: Text(
          'Aucun titre favori. Clique sur le coeur pour enregistrer un titre.',
          style: TextStyle(color: scheme.onSurfaceVariant),
        ),
      );
    }

    return ListView(
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 32),
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(10, 0, 10, 12),
          child: Row(
            children: [
              FilledButton.icon(
                icon: const Icon(Icons.play_arrow_rounded, size: 18),
                label: const Text('Lire les favoris'),
                onPressed: () => widget.player.playTrackList(liked),
              ),
              const SizedBox(width: 8),
              OutlinedButton.icon(
                icon: const Icon(Icons.shuffle_rounded, size: 18),
                label: const Text('Aleatoire'),
                onPressed: () => widget.player.playTrackList(liked, shuffle: true),
              ),
            ],
          ),
        ),
        ...liked.asMap().entries.map((entry) {
          final track = entry.value;
          return TrackTile(
            track: track,
            library: widget.library,
            isCurrent: widget.player.currentTrack?.id == track.id,
            isPlaying: widget.player.isPlaying,
            onTap: () => widget.player.playTrackList(liked, startIndex: entry.key),
            onPlayNext: () => widget.player.playNext(track),
            onAddToQueue: () => widget.player.addToQueue(track),
            onOpenArtist: widget.onOpenArtist,
            onOpenAlbum: widget.onOpenCollection,
          );
        }),
      ],
    );
  }

  Widget _buildPlaylists(ThemeData theme, ColorScheme scheme) {
    final playlists = widget.library.playlists;
    if (playlists.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Aucune playlist locale pour le moment.',
              style: TextStyle(color: scheme.onSurfaceVariant),
            ),
            const SizedBox(height: 12),
            FilledButton.tonalIcon(
              icon: const Icon(Icons.add_rounded, size: 18),
              label: const Text('Creer une playlist'),
              onPressed: () => _showCreatePlaylistDialog(context),
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(14),
      itemCount: playlists.length,
      itemBuilder: (context, idx) {
        final playlist = playlists[idx];
        final cover = playlist.tracks.isNotEmpty
            ? playlist.tracks.first.thumbnailUrl
            : null;
        return ListTile(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
          leading: ArtworkImage(
            url: cover,
            size: 46,
            borderRadius: 6,
            fallbackIcon: Icons.queue_music_rounded,
          ),
          title: Text(playlist.name),
          subtitle: Text('${playlist.tracks.length} titres'),
          trailing: IconButton(
            icon: Icon(
              Icons.delete_outline_rounded,
              size: 19,
              color: scheme.onSurfaceVariant,
            ),
            tooltip: 'Supprimer la playlist',
            onPressed: () => widget.library.deletePlaylist(playlist.id),
          ),
          onTap: () => widget.onOpenLocalPlaylist(playlist.id),
        );
      },
    );
  }

  Widget _buildHistory(ThemeData theme, ColorScheme scheme) {
    final recent = widget.library.recentTracks;
    if (recent.isEmpty) {
      return Center(
        child: Text(
          'Ton historique d\'ecoute apparaitra ici.',
          style: TextStyle(color: scheme.onSurfaceVariant),
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 32),
      itemCount: recent.length,
      itemBuilder: (context, idx) {
        final track = recent[idx];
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
      },
    );
  }

  Future<void> _showCreatePlaylistDialog(BuildContext context) async {
    final controller = TextEditingController();
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Nouvelle playlist'),
        content: TextField(
          controller: controller,
          autofocus: true,
          decoration: const InputDecoration(hintText: 'Nom de la playlist'),
          onSubmitted: (val) async {
            if (val.trim().isEmpty) return;
            await widget.library.createPlaylist(val);
            if (ctx.mounted) Navigator.of(ctx).pop();
          },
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
            child: const Text('Creer'),
          ),
        ],
      ),
    );
    controller.dispose();
  }
}
