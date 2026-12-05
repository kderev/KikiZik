import 'package:material_ui/material_ui.dart';

import '../../core/audio/kikizik_player_controller.dart';
import '../../core/storage/local_library_store.dart';
import 'artwork_image.dart';
import 'listening_state.dart';

class PlayerBar extends StatelessWidget {
  const PlayerBar({
    super.key,
    required this.player,
    required this.library,
    required this.isQueueOpen,
    required this.onToggleQueue,
    this.onOpenArtist,
  });

  final KikiZikPlayerController player;
  final LocalLibraryStore library;
  final bool isQueueOpen;
  final VoidCallback onToggleQueue;
  final void Function(String artistId)? onOpenArtist;

  @override
  Widget build(BuildContext context) {
    final track = player.currentTrack;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final width = MediaQuery.sizeOf(context).width;
    final compact = width < 760;

    return Container(
      decoration: BoxDecoration(
        color: scheme.surfaceContainer,
        border: Border(top: BorderSide(color: scheme.outline)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (player.errorMessage != null)
            Container(
              width: double.infinity,
              color: scheme.errorContainer,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
              child: Row(
                children: [
                  Icon(
                    Icons.error_outline_rounded,
                    size: 16,
                    color: scheme.onErrorContainer,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      player.errorMessage!,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: scheme.onErrorContainer,
                      ),
                    ),
                  ),
                  TextButton(
                    onPressed: player.togglePlayPause,
                    child: const Text('Réessayer'),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close_rounded, size: 16),
                    visualDensity: VisualDensity.compact,
                    tooltip: 'Masquer le message',
                    onPressed: player.dismissError,
                  ),
                ],
              ),
            ),
          if (compact)
            _buildCompactBar(context, track, theme, scheme)
          else
            _buildDesktopBar(context, track, theme, scheme),
        ],
      ),
    );
  }

  Widget _buildDesktopBar(
    BuildContext context,
    dynamic track,
    ThemeData theme,
    ColorScheme scheme,
  ) {
    final currentTrack = player.currentTrack;
    final liked = currentTrack != null && library.isLiked(currentTrack.id);
    final totalMs = player.duration.inMilliseconds;
    final posMs = player.position.inMilliseconds.clamp(
      0,
      totalMs > 0 ? totalMs : 1,
    );

    return SizedBox(
      height: 82,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Row(
          children: [
            // Left: Track info
            SizedBox(
              width: MediaQuery.sizeOf(context).width < 900 ? 190 : 260,
              child: currentTrack == null
                  ? Row(
                      children: [
                        const ArtworkImage(url: null, size: 48),
                        const SizedBox(width: 12),
                        Text(
                          'Aucune lecture',
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    )
                  : Row(
                      children: [
                        ArtworkImage(url: currentTrack.thumbnailUrl, size: 48),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                currentTrack.title,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: theme.textTheme.bodyMedium?.copyWith(
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const SizedBox(height: 2),
                              InkWell(
                                onTap: () {
                                  final artistId = currentTrack.artists
                                      .where((a) => a.id != null)
                                      .map((a) => a.id!)
                                      .firstOrNull;
                                  if (artistId != null) {
                                    onOpenArtist?.call(artistId);
                                  }
                                },
                                child: Text(
                                  currentTrack.artistText,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: scheme.onSurfaceVariant,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          icon: Icon(
                            liked
                                ? Icons.favorite_rounded
                                : Icons.favorite_border_rounded,
                            size: 19,
                            color: liked
                                ? scheme.primary
                                : scheme.onSurfaceVariant,
                          ),
                          visualDensity: VisualDensity.compact,
                          tooltip: liked
                              ? 'Retirer des favoris'
                              : 'Ajouter aux favoris',
                          onPressed: () => library.toggleLike(currentTrack),
                        ),
                      ],
                    ),
            ),

            // Center: Controls + Progress bar
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      IconButton(
                        icon: Icon(
                          Icons.shuffle_rounded,
                          size: 18,
                          color: player.shuffleEnabled
                              ? scheme.primary
                              : scheme.onSurfaceVariant,
                        ),
                        tooltip: 'Aléatoire',
                        visualDensity: VisualDensity.compact,
                        onPressed: player.toggleShuffle,
                      ),
                      const SizedBox(width: 4),
                      IconButton(
                        icon: const Icon(Icons.skip_previous_rounded, size: 22),
                        tooltip: 'Précédent',
                        visualDensity: VisualDensity.compact,
                        onPressed: currentTrack == null
                            ? null
                            : player.skipPrevious,
                      ),
                      const SizedBox(width: 6),
                      SizedBox(
                        width: 36,
                        height: 36,
                        child: FilledButton(
                          style: FilledButton.styleFrom(
                            padding: EdgeInsets.zero,
                            shape: const CircleBorder(),
                          ),
                          onPressed: currentTrack == null
                              ? null
                              : player.togglePlayPause,
                          child: player.isBuffering
                              ? SizedBox(
                                  width: 16,
                                  height: 16,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: scheme.onPrimary,
                                  ),
                                )
                              : Icon(
                                  player.isPlaying
                                      ? Icons.pause_rounded
                                      : Icons.play_arrow_rounded,
                                  semanticLabel: player.isPlaying
                                      ? 'Pause'
                                      : 'Lire',
                                  size: 22,
                                ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      IconButton(
                        icon: const Icon(Icons.skip_next_rounded, size: 22),
                        tooltip: 'Suivant',
                        visualDensity: VisualDensity.compact,
                        onPressed: currentTrack == null
                            ? null
                            : player.skipNext,
                      ),
                      const SizedBox(width: 4),
                      IconButton(
                        icon: Icon(
                          player.repeatMode == KikiZikRepeatMode.one
                              ? Icons.repeat_one_rounded
                              : Icons.repeat_rounded,
                          size: 18,
                          color: player.repeatMode != KikiZikRepeatMode.off
                              ? scheme.primary
                              : scheme.onSurfaceVariant,
                        ),
                        tooltip: 'Répéter',
                        visualDensity: VisualDensity.compact,
                        onPressed: player.cycleRepeatMode,
                      ),
                    ],
                  ),
                  const SizedBox(height: 2),
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 520),
                    child: Row(
                      children: [
                        Text(
                          _fmtDuration(player.position),
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: scheme.onSurfaceVariant,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                        Expanded(
                          child: Slider(
                            semanticFormatterCallback: (v) =>
                                'Position : ${_fmtDuration(Duration(milliseconds: (v * totalMs).round()))}',
                            value: totalMs > 0 ? posMs / totalMs : 0.0,
                            onChanged: totalMs > 0
                                ? (v) => player.seek(
                                    Duration(
                                      milliseconds: (v * totalMs).round(),
                                    ),
                                  )
                                : null,
                          ),
                        ),
                        Text(
                          _fmtDuration(player.duration),
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: scheme.onSurfaceVariant,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            // Right: Quality badge, Volume, Queue
            SizedBox(
              width: 260,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  if (player.currentStream != null)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 7,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: scheme.surfaceContainerHigh,
                        borderRadius: BorderRadius.circular(5),
                        border: Border.all(color: scheme.outline),
                      ),
                      child: Text(
                        player.currentStream!.qualityBadge,
                        style: theme.textTheme.labelSmall?.copyWith(
                          fontSize: 10,
                          color: scheme.onSurfaceVariant,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ),
                  const SizedBox(width: 6),
                  IconButton(
                    icon: Icon(
                      player.isMuted || player.volume == 0
                          ? Icons.volume_off_rounded
                          : player.volume < 0.5
                          ? Icons.volume_down_rounded
                          : Icons.volume_up_rounded,
                      size: 19,
                      color: scheme.onSurfaceVariant,
                    ),
                    visualDensity: VisualDensity.compact,
                    tooltip: player.isMuted
                        ? 'Rétablir le son'
                        : 'Couper le son',
                    onPressed: player.toggleMute,
                  ),
                  SizedBox(
                    width: 84,
                    child: Slider(
                      semanticFormatterCallback: (v) =>
                          'Volume : ${(100 * v).round()} %',
                      value: player.volume,
                      onChanged: player.setVolume,
                    ),
                  ),
                  IconButton(
                    icon: Icon(
                      Icons.queue_music_rounded,
                      size: 20,
                      color: isQueueOpen
                          ? scheme.primary
                          : scheme.onSurfaceVariant,
                    ),
                    tooltip: 'File d\'attente',
                    visualDensity: VisualDensity.compact,
                    onPressed: onToggleQueue,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCompactBar(
    BuildContext context,
    dynamic track,
    ThemeData theme,
    ColorScheme scheme,
  ) {
    final currentTrack = player.currentTrack;
    final totalMs = player.duration.inMilliseconds;
    final progress = totalMs > 0
        ? (player.position.inMilliseconds / totalMs).clamp(0.0, 1.0)
        : 0.0;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        LinearProgressIndicator(
          value: currentTrack == null ? 0 : progress,
          minHeight: 2,
          backgroundColor: scheme.outline,
        ),
        InkWell(
          onTap: onToggleQueue,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            child: Row(
              children: [
                ArtworkImage(url: currentTrack?.thumbnailUrl, size: 42),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        currentTrack?.title ?? 'Aucune lecture',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      if (currentTrack != null)
                        Text(
                          currentTrack.artistText,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: player.isPlaying ? 'Pause' : 'Lire',
                  icon: player.isBuffering
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : Icon(
                          player.isPlaying
                              ? Icons.pause_rounded
                              : Icons.play_arrow_rounded,
                        ),
                  onPressed: currentTrack == null
                      ? null
                      : player.togglePlayPause,
                ),
                IconButton(
                  tooltip: 'Titre suivant',
                  icon: const Icon(Icons.skip_next_rounded),
                  onPressed: currentTrack == null ? null : player.skipNext,
                ),
                IconButton(
                  tooltip: 'Ouvrir la file d’attente',
                  icon: const Icon(Icons.queue_music_rounded),
                  onPressed: onToggleQueue,
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  String _fmtDuration(Duration d) {
    final totalSeconds = d.inSeconds;
    if (totalSeconds <= 0) return '0:00';
    final hours = totalSeconds ~/ 3600;
    final minutes = (totalSeconds % 3600) ~/ 60;
    final seconds = totalSeconds % 60;
    if (hours > 0) {
      return '$hours:${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')}';
    }
    return '$minutes:${seconds.toString().padLeft(2, '0')}';
  }
}

class QueuePanel extends StatelessWidget {
  const QueuePanel({super.key, required this.player, required this.onClose});

  final KikiZikPlayerController player;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Container(
      width: 340,
      decoration: BoxDecoration(
        color: scheme.surfaceContainer,
        border: Border(left: BorderSide(color: scheme.outline)),
      ),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 8, 10),
            child: Row(
              children: [
                Text(
                  'File d\'attente (${player.queue.length})',
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const Spacer(),
                if (player.queue.isNotEmpty)
                  TextButton(
                    onPressed: player.clearQueue,
                    child: const Text('Vider'),
                  ),
                IconButton(
                  icon: const Icon(Icons.close_rounded, size: 18),
                  visualDensity: VisualDensity.compact,
                  tooltip: 'Fermer la file',
                  onPressed: onClose,
                ),
              ],
            ),
          ),
          Divider(height: 1, color: scheme.outline),
          Expanded(
            child: player.queue.isEmpty
                ? const ListeningState(
                    icon: Icons.queue_music_rounded,
                    title: 'La file est vide',
                    description:
                        'Ajoute un titre depuis son menu ou lance une lecture.',
                  )
                : ListView.builder(
                    padding: const EdgeInsets.all(8),
                    itemCount: player.queue.length,
                    itemBuilder: (context, index) {
                      final track = player.queue[index];
                      final isCurrent = index == player.currentIndex;
                      return ListTile(
                        selected: isCurrent,
                        selectedTileColor: scheme.surfaceContainerHigh,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                        tileColor: isCurrent
                            ? scheme.primary.withValues(alpha: 0.14)
                            : null,
                        leading: ArtworkImage(
                          url: track.thumbnailUrl,
                          size: 38,
                          borderRadius: 5,
                        ),
                        title: Text(
                          track.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodySmall?.copyWith(
                            fontWeight: isCurrent
                                ? FontWeight.w700
                                : FontWeight.w500,
                            color: isCurrent ? scheme.primary : null,
                          ),
                        ),
                        subtitle: Text(
                          track.artistText,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                        trailing: IconButton(
                          icon: const Icon(Icons.close_rounded, size: 16),
                          visualDensity: VisualDensity.compact,
                          tooltip: 'Retirer ${track.title} de la file',
                          onPressed: () => player.removeFromQueue(index),
                        ),
                        onTap: () => player.jumpToQueueIndex(index),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
