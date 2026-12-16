import 'package:material_ui/material_ui.dart';

import '../../core/models/music_models.dart';
import '../../core/storage/local_library_store.dart';
import '../theme/kikizik_theme.dart';
import 'artwork_image.dart';
import 'kiki_ui.dart';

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
    final k = context.kiki;
    final liked = library.isLiked(track.id);
    final primaryArtistId = track.artists
        .where((a) => a.id != null && a.id!.isNotEmpty)
        .map((a) => a.id!)
        .firstOrNull;
    final albumId = track.album?.id;
    final compact = MediaQuery.sizeOf(context).width < 520;

    return Hoverable(
      cursor: SystemMouseCursors.click,
      builder: (context, hovered) {
        final showHeart = liked || hovered || compact;
        return Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(10),
            hoverColor: Colors.transparent,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
              decoration: BoxDecoration(
                color: isCurrent
                    ? k.gold.withValues(alpha: k.isDark ? 0.10 : 0.18)
                    : hovered
                    ? k.text.withValues(alpha: 0.05)
                    : Colors.transparent,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Row(
                children: [
                  if (indexNumber != null) ...[
                    SizedBox(
                      width: 30,
                      child: Center(
                        child: isCurrent
                            ? EqualizerBars(playing: isPlaying, size: 14)
                            : hovered
                            ? Icon(
                                Icons.play_arrow_rounded,
                                size: 20,
                                color: k.text,
                              )
                            : Text(
                                indexNumber!.toString().padLeft(2, '0'),
                                style: KikiText.mono(
                                  color: k.textFaint,
                                  size: 12,
                                ),
                              ),
                      ),
                    ),
                    const SizedBox(width: 8),
                  ],
                  Stack(
                    alignment: Alignment.center,
                    children: [
                      ArtworkImage(
                        url: track.thumbnailUrl,
                        size: 48,
                        borderRadius: 6,
                      ),
                      if (indexNumber == null && (isCurrent || hovered))
                        Container(
                          width: 48,
                          height: 48,
                          decoration: BoxDecoration(
                            color: Colors.black.withValues(alpha: 0.5),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          alignment: Alignment.center,
                          child: isCurrent
                              ? EqualizerBars(
                                  playing: isPlaying,
                                  size: 18,
                                  color: KikiZikColors.gold,
                                )
                              : const Icon(
                                  Icons.play_arrow_rounded,
                                  size: 24,
                                  color: Colors.white,
                                ),
                        ),
                    ],
                  ),
                  const SizedBox(width: 14),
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
                                  fontWeight: FontWeight.w600,
                                  color: isCurrent ? k.accent : k.text,
                                ),
                              ),
                            ),
                            if (track.isExplicit) ...[
                              const SizedBox(width: 6),
                              const ExplicitBadge(),
                            ],
                          ],
                        ),
                        const SizedBox(height: 3),
                        Text(
                          track.album != null && track.album!.name.isNotEmpty
                              ? '${track.artistText}  ·  ${track.album!.name}'
                              : track.artistText,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  AnimatedOpacity(
                    opacity: showHeart ? 1 : 0,
                    duration: const Duration(milliseconds: 160),
                    child: IconButton(
                      icon: AnimatedSwitcher(
                        duration: const Duration(milliseconds: 260),
                        transitionBuilder: (child, anim) => ScaleTransition(
                          scale: CurvedAnimation(
                            parent: anim,
                            curve: Curves.elasticOut,
                          ),
                          child: child,
                        ),
                        child: Icon(
                          liked
                              ? Icons.favorite_rounded
                              : Icons.favorite_border_rounded,
                          key: ValueKey(liked),
                          size: 18,
                          color: liked ? k.accent : k.textSoft,
                        ),
                      ),
                      tooltip: liked
                          ? 'Retirer des favoris'
                          : 'Ajouter aux favoris',
                      visualDensity: VisualDensity.compact,
                      onPressed: () => library.toggleLike(track),
                    ),
                  ),
                  if (track.durationSeconds != null && !compact)
                    SizedBox(
                      width: 48,
                      child: Text(
                        track.formattedDuration,
                        textAlign: TextAlign.right,
                        style: KikiText.mono(color: k.textSoft, size: 12),
                      ),
                    ),
                  PopupMenuButton<TrackMenuAction>(
                    icon: Icon(
                      Icons.more_horiz_rounded,
                      size: 20,
                      color: k.textSoft,
                    ),
                    tooltip: 'Options',
                    position: PopupMenuPosition.under,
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
                        _menuItem(
                          context,
                          TrackMenuAction.playNext,
                          Icons.playlist_play_rounded,
                          'Lire juste après',
                        ),
                      if (onAddToQueue != null)
                        _menuItem(
                          context,
                          TrackMenuAction.addToQueue,
                          Icons.queue_music_rounded,
                          'Ajouter à la file',
                        ),
                      _menuItem(
                        context,
                        TrackMenuAction.addToPlaylist,
                        Icons.playlist_add_rounded,
                        'Ajouter à une playlist',
                      ),
                      if (primaryArtistId != null && onOpenArtist != null)
                        _menuItem(
                          context,
                          TrackMenuAction.openArtist,
                          Icons.person_outline_rounded,
                          'Voir l\'artiste',
                        ),
                      if (albumId != null &&
                          albumId.isNotEmpty &&
                          onOpenAlbum != null)
                        _menuItem(
                          context,
                          TrackMenuAction.openAlbum,
                          Icons.album_outlined,
                          'Voir l\'album',
                        ),
                      if (onRemoveFromPlaylist != null)
                        _menuItem(
                          context,
                          TrackMenuAction.removeFromPlaylist,
                          Icons.remove_circle_outline_rounded,
                          'Retirer de la playlist',
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  PopupMenuItem<TrackMenuAction> _menuItem(
    BuildContext context,
    TrackMenuAction value,
    IconData icon,
    String label,
  ) {
    final k = context.kiki;
    return PopupMenuItem(
      value: value,
      height: 42,
      child: Row(
        children: [
          Icon(icon, size: 18, color: k.accent),
          const SizedBox(width: 12),
          Text(label),
        ],
      ),
    );
  }

  Future<void> _showAddToPlaylistDialog(BuildContext context) async {
    final nameController = TextEditingController();
    await showDialog<void>(
      context: context,
      builder: (ctx) {
        final k = ctx.kiki;
        return AlertDialog(
          title: const Text('AJOUTER À UNE PLAYLIST'),
          content: SizedBox(
            width: 360,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (library.playlists.isEmpty)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 14),
                    child: Text(
                      'Aucune playlist locale pour le moment.',
                      style: KikiText.serif(18, color: k.textSoft),
                    ),
                  )
                else
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxHeight: 240),
                    child: ListView.builder(
                      shrinkWrap: true,
                      itemCount: library.playlists.length,
                      itemBuilder: (_, idx) {
                        final playlist = library.playlists[idx];
                        final cover = playlist.tracks.isNotEmpty
                            ? playlist.tracks.first.thumbnailUrl
                            : null;
                        return ListTile(
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 8,
                          ),
                          leading: ArtworkImage(
                            url: cover,
                            size: 40,
                            borderRadius: 5,
                            fallbackIcon: Icons.queue_music_rounded,
                          ),
                          title: Text(
                            playlist.name,
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                          subtitle: Text(
                            '${playlist.tracks.length} titres',
                            style: KikiText.mono(color: k.textSoft, size: 11),
                          ),
                          onTap: () async {
                            final added = await library.addTrackToPlaylist(
                              playlist.id,
                              track,
                            );
                            if (ctx.mounted) Navigator.of(ctx).pop();
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    added
                                        ? 'Ajouté à « ${playlist.name} »'
                                        : 'Déjà dans « ${playlist.name} »',
                                  ),
                                  duration: const Duration(seconds: 2),
                                ),
                              );
                            }
                          },
                        );
                      },
                    ),
                  ),
                const SizedBox(height: 10),
                Eyebrow('Ou en créer une', color: k.textSoft),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: nameController,
                        decoration: const InputDecoration(
                          hintText: 'Nouvelle playlist…',
                          isDense: true,
                        ),
                        onSubmitted: (val) async {
                          final name = val.trim();
                          if (name.isEmpty) return;
                          final created = await library.createPlaylist(name);
                          await library.addTrackToPlaylist(created.id, track);
                          if (ctx.mounted) Navigator.of(ctx).pop();
                        },
                      ),
                    ),
                    const SizedBox(width: 10),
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
        );
      },
    );
    nameController.dispose();
  }
}
