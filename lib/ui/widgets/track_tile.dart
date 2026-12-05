import 'package:material_ui/material_ui.dart';

import '../../core/models/music_models.dart';
import '../../core/storage/local_library_store.dart';
import 'artwork_image.dart';

enum TrackMenuAction {
  playNext,
  addToQueue,
  addToPlaylist,
  openArtist,
  openAlbum,
  removeFromPlaylist,
}

class TrackTile extends StatelessWidget {
  const TrackTile({
    super.key,
    required this.track,
    required this.onTap,
    required this.library,
    this.isCurrent = false,
    this.isPlaying = false,
    this.indexNumber,
    this.onPlayNext,
    this.onAddToQueue,
    this.onOpenArtist,
    this.onOpenAlbum,
    this.onRemoveFromPlaylist,
  });

  final Track track;
  final VoidCallback onTap;
  final LocalLibraryStore library;
  final bool isCurrent;
  final bool isPlaying;
  final int? indexNumber;
  final VoidCallback? onPlayNext;
  final VoidCallback? onAddToQueue;
  final void Function(String artistId)? onOpenArtist;
  final void Function(String albumId)? onOpenAlbum;
  final VoidCallback? onRemoveFromPlaylist;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final liked = library.isLiked(track.id);
    final primaryArtistId = track.artists
        .where((a) => a.id != null && a.id!.isNotEmpty)
        .map((a) => a.id!)
        .firstOrNull;
    final albumId = track.album?.id;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
        decoration: BoxDecoration(
          color: isCurrent
              ? scheme.primary.withValues(alpha: 0.12)
              : Colors.transparent,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Row(
          children: [
            if (indexNumber != null)
              SizedBox(
                width: 28,
                child: isCurrent
                    ? Icon(
                        isPlaying
                            ? Icons.equalizer_rounded
                            : Icons.pause_rounded,
                        size: 16,
                        color: scheme.primary,
                      )
                    : Text(
                        '$indexNumber',
                        textAlign: TextAlign.center,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: scheme.onSurfaceVariant,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
              ),
            if (indexNumber != null) const SizedBox(width: 8),
            Stack(
              alignment: Alignment.center,
              children: [
                ArtworkImage(
                  url: track.thumbnailUrl,
                  size: 48,
                  borderRadius: 6,
                ),
                if (isCurrent && indexNumber == null)
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.52),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Icon(
                      isPlaying ? Icons.equalizer_rounded : Icons.pause_rounded,
                      size: 20,
                      color: Colors.white,
                    ),
                  ),
              ],
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          track.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            fontWeight: isCurrent
                                ? FontWeight.w600
                                : FontWeight.w500,
                            color: isCurrent
                                ? scheme.primary
                                : scheme.onSurface,
                          ),
                        ),
                      ),
                      if (track.isExplicit) ...[
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 4,
                            vertical: 1,
                          ),
                          decoration: BoxDecoration(
                            color: scheme.surfaceContainerHigh,
                            borderRadius: BorderRadius.circular(3),
                          ),
                          child: Text(
                            'E',
                            style: theme.textTheme.labelSmall?.copyWith(
                              fontSize: 9,
                              fontWeight: FontWeight.w700,
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                    track.album != null && track.album!.name.isNotEmpty
                        ? '${track.artistText} • ${track.album!.name}'
                        : track.artistText,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            if (track.durationSeconds != null)
              Text(
                track.formattedDuration,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: scheme.onSurfaceVariant,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            const SizedBox(width: 4),
            IconButton(
              icon: Icon(
                liked ? Icons.favorite_rounded : Icons.favorite_border_rounded,
                size: 18,
                color: liked ? scheme.primary : scheme.onSurfaceVariant,
              ),
              tooltip: liked ? 'Retirer des favoris' : 'Ajouter aux favoris',
              visualDensity: VisualDensity.compact,
              onPressed: () => library.toggleLike(track),
            ),
            PopupMenuButton<TrackMenuAction>(
              icon: Icon(
                Icons.more_vert_rounded,
                size: 18,
                color: scheme.onSurfaceVariant,
              ),
              tooltip: 'Options',
              onSelected: (action) {
                switch (action) {
                  case TrackMenuAction.playNext:
                    onPlayNext?.call();
                  case TrackMenuAction.addToQueue:
                    onAddToQueue?.call();
                  case TrackMenuAction.addToPlaylist:
                    _showAddToPlaylistDialog(context);
                  case TrackMenuAction.openArtist:
                    if (primaryArtistId != null) {
                      onOpenArtist?.call(primaryArtistId);
                    }
                  case TrackMenuAction.openAlbum:
                    if (albumId != null) {
                      onOpenAlbum?.call(albumId);
                    }
                  case TrackMenuAction.removeFromPlaylist:
                    onRemoveFromPlaylist?.call();
                }
              },
              itemBuilder: (context) => [
                if (onPlayNext != null)
                  const PopupMenuItem(
                    value: TrackMenuAction.playNext,
                    child: Text('Lire juste apres'),
                  ),
                if (onAddToQueue != null)
                  const PopupMenuItem(
                    value: TrackMenuAction.addToQueue,
                    child: Text('Ajouter a la file'),
                  ),
                const PopupMenuItem(
                  value: TrackMenuAction.addToPlaylist,
                  child: Text('Ajouter a une playlist'),
                ),
                if (primaryArtistId != null && onOpenArtist != null)
                  const PopupMenuItem(
                    value: TrackMenuAction.openArtist,
                    child: Text('Voir l\'artiste'),
                  ),
                if (albumId != null &&
                    albumId.isNotEmpty &&
                    onOpenAlbum != null)
                  const PopupMenuItem(
                    value: TrackMenuAction.openAlbum,
                    child: Text('Voir l\'album'),
                  ),
                if (onRemoveFromPlaylist != null)
                  const PopupMenuItem(
                    value: TrackMenuAction.removeFromPlaylist,
                    child: Text('Retirer de la playlist'),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _showAddToPlaylistDialog(BuildContext context) async {
    final nameController = TextEditingController();
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Ajouter a une playlist'),
        content: SizedBox(
          width: 340,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (library.playlists.isEmpty)
                const Padding(
                  padding: EdgeInsets.only(bottom: 12),
                  child: Text('Aucune playlist locale pour le moment.'),
                )
              else
                ConstrainedBox(
                  constraints: const BoxConstraints(maxHeight: 220),
                  child: ListView.builder(
                    shrinkWrap: true,
                    itemCount: library.playlists.length,
                    itemBuilder: (_, idx) {
                      final playlist = library.playlists[idx];
                      return ListTile(
                        dense: true,
                        leading: const Icon(Icons.playlist_play_rounded),
                        title: Text(playlist.name),
                        subtitle: Text('${playlist.tracks.length} titres'),
                        onTap: () {
                          library.addTrackToPlaylist(playlist.id, track);
                          Navigator.of(ctx).pop();
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text('Ajoute a "${playlist.name}"'),
                              duration: const Duration(seconds: 2),
                            ),
                          );
                        },
                      );
                    },
                  ),
                ),
              const Divider(),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: nameController,
                      decoration: const InputDecoration(
                        hintText: 'Nouvelle playlist...',
                        isDense: true,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  FilledButton(
                    onPressed: () async {
                      final name = nameController.text.trim();
                      if (name.isEmpty) return;
                      final created = await library.createPlaylist(name);
                      await library.addTrackToPlaylist(created.id, track);
                      if (ctx.mounted) Navigator.of(ctx).pop();
                    },
                    child: const Text('Créer'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
    nameController.dispose();
  }
}
