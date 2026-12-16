import 'package:material_ui/material_ui.dart';

import '../../core/audio/kikizik_player_controller.dart';
import '../../core/models/music_models.dart';
import '../../core/storage/local_library_store.dart';
import '../theme/kikizik_theme.dart';
import 'artwork_image.dart';
import 'audio_output_button.dart';
import 'kiki_ui.dart';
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
    return ListenableBuilder(
      listenable: Listenable.merge([player, library]),
      builder: (context, _) => _buildBar(context),
    );
  }

  Widget _buildBar(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final k = context.kiki;
    final width = MediaQuery.sizeOf(context).width;
    final compact = width < 760;

    final error = player.errorMessage == null
        ? null
        : Container(
            width: double.infinity,
            color: scheme.errorContainer,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            child: Row(
              children: [
                Icon(
                  Icons.error_outline_rounded,
                  size: 16,
                  color: scheme.onErrorContainer,
                ),
                const SizedBox(width: 10),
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
                  style: TextButton.styleFrom(
                    foregroundColor: scheme.onErrorContainer,
                  ),
                  child: const Text('Réessayer'),
                ),
                IconButton(
                  icon: Icon(
                    Icons.close_rounded,
                    size: 16,
                    color: scheme.onErrorContainer,
                  ),
                  visualDensity: VisualDensity.compact,
                  tooltip: 'Masquer le message',
                  onPressed: player.dismissError,
                ),
              ],
            ),
          );

    if (compact) {
      return Column(
        mainAxisSize: MainAxisSize.min,
        children: [?error, _buildCompactBar(context, k)],
      );
    }

    return Container(
      decoration: BoxDecoration(
        color: k.raised,
        border: Border(top: BorderSide(color: k.line)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [?error, _buildDesktopBar(context, theme, k)],
      ),
    );
  }

  String? _primaryArtistId(Track track) {
    return track.artists
        .where((a) => a.id != null && a.id!.isNotEmpty)
        .map((a) => a.id!)
        .firstOrNull;
  }

  Widget _buildDesktopBar(
    BuildContext context,
    ThemeData theme,
    KikiPalette k,
  ) {
    final currentTrack = player.currentTrack;
    final liked = currentTrack != null && library.isLiked(currentTrack.id);
    final width = MediaQuery.sizeOf(context).width;
    final sideWidth = width < 980 ? 220.0 : 300.0;

    return SizedBox(
      height: 92,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 18),
        child: Row(
          children: [
            // Gauche : titre en cours
            SizedBox(
              width: sideWidth,
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 300),
                child: currentTrack == null
                    ? Row(
                        key: const ValueKey('empty'),
                        children: [
                          const ArtworkImage(url: null, size: 56),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Text(
                              'Le silence est d’or…',
                              style: KikiText.serif(18, color: k.textSoft),
                            ),
                          ),
                        ],
                      )
                    : Row(
                        key: ValueKey(currentTrack.id),
                        children: [
                          ArtworkImage(
                            url: currentTrack.thumbnailUrl,
                            size: 56,
                            borderRadius: 6,
                            shadow: true,
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Flexible(
                                      child: Text(
                                        currentTrack.title,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: theme.textTheme.bodyMedium
                                            ?.copyWith(
                                              fontWeight: FontWeight.w700,
                                            ),
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    EqualizerBars(
                                      playing: player.isPlaying,
                                      size: 12,
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 3),
                                _ArtistLink(
                                  text: currentTrack.artistText,
                                  onTap: switch (_primaryArtistId(
                                    currentTrack,
                                  )) {
                                    final id? when onOpenArtist != null =>
                                      () => onOpenArtist!(id),
                                    _ => null,
                                  },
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
                              color: liked ? k.accent : k.textSoft,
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
            ),

            // Centre : contrôles + progression
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  _controls(k),
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 560),
                    child: _seekBar(),
                  ),
                ],
              ),
            ),

            // Droite : qualité, volume, file
            SizedBox(
              width: sideWidth,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  if (player.currentStream != null)
                    Flexible(
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: k.elevated,
                          borderRadius: BorderRadius.circular(5),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              width: 5,
                              height: 5,
                              decoration: BoxDecoration(
                                color: k.gold,
                                shape: BoxShape.circle,
                              ),
                            ),
                            const SizedBox(width: 6),
                            Flexible(
                              child: Text(
                                player.currentStream!.qualityBadge
                                    .toUpperCase(),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: KikiText.eyebrow(
                                  color: k.textSoft,
                                  size: 9.5,
                                ),
                              ),
                            ),
                          ],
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
                      size: 20,
                      color: k.textSoft,
                    ),
                    visualDensity: VisualDensity.compact,
                    tooltip: player.isMuted
                        ? 'Rétablir le son'
                        : 'Couper le son',
                    onPressed: player.toggleMute,
                  ),
                  SizedBox(
                    width: width < 980 ? 72 : 96,
                    child: _RevealSlider(
                      semanticFormatterCallback: (v) =>
                          'Volume : ${(100 * v).round()} %',
                      value: player.isMuted ? 0 : player.volume,
                      onChanged: player.setVolume,
                    ),
                  ),
                  AudioOutputButton(player: player),
                  _ToggleIcon(
                    icon: Icons.queue_music_rounded,
                    active: isQueueOpen,
                    tooltip: 'File d\'attente',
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

  Widget _controls(KikiPalette k) {
    final currentTrack = player.currentTrack;
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      mainAxisSize: MainAxisSize.min,
      children: [
        _ToggleIcon(
          icon: Icons.shuffle_rounded,
          active: player.shuffleEnabled,
          tooltip: 'Aléatoire',
          onPressed: player.toggleShuffle,
        ),
        const SizedBox(width: 6),
        IconButton(
          icon: Icon(Icons.skip_previous_rounded, size: 26, color: k.text),
          tooltip: 'Précédent',
          onPressed: currentTrack == null ? null : player.skipPrevious,
        ),
        const SizedBox(width: 8),
        GoldPlayButton(
          size: 44,
          isPlaying: player.isPlaying,
          isBuffering: player.isBuffering,
          onPressed: currentTrack == null ? null : player.togglePlayPause,
        ),
        const SizedBox(width: 8),
        IconButton(
          icon: Icon(Icons.skip_next_rounded, size: 26, color: k.text),
          tooltip: 'Suivant',
          onPressed: currentTrack == null ? null : player.skipNext,
        ),
        const SizedBox(width: 6),
        _ToggleIcon(
          icon: player.repeatMode == KikiZikRepeatMode.one
              ? Icons.repeat_one_rounded
              : Icons.repeat_rounded,
          active: player.repeatMode != KikiZikRepeatMode.off,
          tooltip: 'Répéter',
          onPressed: player.cycleRepeatMode,
        ),
      ],
    );
  }

  Widget _seekBar() => ListenableBuilder(
    listenable: Listenable.merge([
      player.positionNotifier,
      player.bufferedNotifier,
    ]),
    builder: (_, _) => _SeekBar(
      key: ValueKey(player.currentTrack?.id),
      position: player.position,
      buffered: player.buffered,
      duration: player.duration,
      formatDuration: _fmtDuration,
      onSeek: player.seek,
    ),
  );

  Future<void> _showNowPlaying(BuildContext context) {
    return showModalBottomSheet<void>(
      context: context,
      useSafeArea: true,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (context) => SafeArea(
        top: false,
        child: ListenableBuilder(
          listenable: Listenable.merge([player, library]),
          builder: (context, _) {
            final k = context.kiki;
            final track = player.currentTrack;
            if (track == null) {
              return const Padding(
                padding: EdgeInsets.all(24),
                child: Text('Aucun titre en cours'),
              );
            }
            final liked = library.isLiked(track.id);
            return SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Eyebrow('Lecture en cours', color: k.accent),
                      ),
                      IconButton(
                        tooltip: 'Réduire',
                        icon: const Icon(Icons.keyboard_arrow_down_rounded),
                        onPressed: () => Navigator.pop(context),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  ArtworkImage(
                    url: track.thumbnailUrl,
                    size: (MediaQuery.sizeOf(context).shortestSide * 0.7).clamp(
                      120,
                      320,
                    ),
                    shadow: true,
                  ),
                  const SizedBox(height: 24),
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              track.title,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: Theme.of(context).textTheme.titleLarge,
                            ),
                            Text(
                              track.artistText,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(color: k.textSoft),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        tooltip: liked
                            ? 'Retirer des favoris'
                            : 'Ajouter aux favoris',
                        onPressed: () => library.toggleLike(track),
                        icon: Icon(
                          liked
                              ? Icons.favorite_rounded
                              : Icons.favorite_border_rounded,
                          color: k.accent,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  _seekBar(),
                  const SizedBox(height: 12),
                  FittedBox(fit: BoxFit.scaleDown, child: _controls(k)),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildCompactBar(BuildContext context, KikiPalette k) {
    final theme = Theme.of(context);
    final currentTrack = player.currentTrack;
    final totalMs = player.duration.inMilliseconds;
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 4, 8, 6),
      child: Material(
        color: k.elevated,
        borderRadius: BorderRadius.circular(14),
        clipBehavior: Clip.antiAlias,
        elevation: 10,
        shadowColor: Colors.black.withValues(alpha: 0.5),
        child: InkWell(
          onTap: currentTrack == null
              ? onToggleQueue
              : () => _showNowPlaying(context),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(8, 8, 4, 8),
                child: Row(
                  children: [
                    ArtworkImage(
                      url: currentTrack?.thumbnailUrl,
                      size: 44,
                      borderRadius: 8,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (currentTrack == null)
                            Text(
                              'Le silence est d’or…',
                              style: KikiText.serif(17, color: k.textSoft),
                            )
                          else ...[
                            Text(
                              currentTrack.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.bodyMedium?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            Text(
                              currentTrack.artistText,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.bodySmall,
                            ),
                          ],
                        ],
                      ),
                    ),
                    IconButton(
                      tooltip: 'Titre suivant',
                      icon: Icon(Icons.skip_next_rounded, color: k.text),
                      onPressed: currentTrack == null ? null : player.skipNext,
                    ),
                    GoldPlayButton(
                      size: 40,
                      elevated: false,
                      isPlaying: player.isPlaying,
                      isBuffering: player.isBuffering,
                      onPressed: currentTrack == null
                          ? null
                          : player.togglePlayPause,
                    ),
                    AudioOutputButton(player: player),
                    IconButton(
                      tooltip: 'Ouvrir la file d’attente',
                      icon: const Icon(Icons.queue_music_rounded),
                      onPressed: onToggleQueue,
                    ),
                  ],
                ),
              ),
              ValueListenableBuilder<Duration>(
                valueListenable: player.positionNotifier,
                builder: (_, position, _) => LinearProgressIndicator(
                  value: currentTrack == null || totalMs <= 0
                      ? 0
                      : (position.inMilliseconds / totalMs).clamp(0.0, 1.0),
                  minHeight: 3,
                  color: k.gold,
                  backgroundColor: k.text.withValues(alpha: 0.1),
                ),
              ),
            ],
          ),
        ),
      ),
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

/// Lien artiste souligné au survol lorsqu'un profil artiste est disponible.
class _ArtistLink extends StatelessWidget {
  const _ArtistLink({required this.text, required this.onTap});

  final String text;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final k = context.kiki;
    if (onTap == null) {
      return Text(
        text,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: Theme.of(context).textTheme.bodySmall
            ?.copyWith(color: k.textSoft),
      );
    }
    return Hoverable(
      cursor: SystemMouseCursors.click,
      builder: (context, hovered) => GestureDetector(
        onTap: onTap,
        child: Text(
          text,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
            color: hovered ? k.accent : k.textSoft,
            decoration: hovered ? TextDecoration.underline : null,
            decorationColor: k.accent,
          ),
        ),
      ),
    );
  }
}

class _SeekBar extends StatefulWidget {
  const _SeekBar({
    super.key,
    required this.buffered,
    required this.position,
    required this.duration,
    required this.formatDuration,
    required this.onSeek,
  });

  final Duration buffered;
  final Duration position;
  final Duration duration;
  final String Function(Duration) formatDuration;
  final ValueChanged<Duration> onSeek;

  @override
  State<_SeekBar> createState() => _SeekBarState();
}

class _SeekBarState extends State<_SeekBar> {
  double? _dragFraction;

  @override
  void didUpdateWidget(covariant _SeekBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.duration <= Duration.zero && _dragFraction != null) {
      _dragFraction = null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final k = context.kiki;
    final totalMs = widget.duration.inMilliseconds;
    final posMs = widget.position.inMilliseconds.clamp(
      0,
      totalMs > 0 ? totalMs : 1,
    );
    final fraction = _dragFraction ?? (totalMs > 0 ? posMs / totalMs : 0.0);
    final displayedPosition = _dragFraction != null && totalMs > 0
        ? Duration(milliseconds: (_dragFraction! * totalMs).round())
        : widget.position;

    return Row(
      children: [
        SizedBox(
          width: 44,
          child: Text(
            widget.formatDuration(displayedPosition),
            textAlign: TextAlign.right,
            style: KikiText.mono(color: k.textSoft, size: 11),
          ),
        ),
        Expanded(
          child: _RevealSlider(
            semanticFormatterCallback: (v) =>
                'Position : ${widget.formatDuration(Duration(milliseconds: (v * totalMs).round()))}',
            value: fraction,
            secondary: totalMs > 0
                ? (widget.buffered.inMilliseconds / totalMs).clamp(0.0, 1.0)
                : null,
            onChangeStart: totalMs > 0
                ? (v) => setState(() => _dragFraction = v)
                : null,
            onChanged: totalMs > 0
                ? (v) => setState(() => _dragFraction = v)
                : null,
            onChangeEnd: totalMs > 0
                ? (v) {
                    setState(() => _dragFraction = null);
                    widget.onSeek(
                      Duration(milliseconds: (v * totalMs).round()),
                    );
                  }
                : null,
          ),
        ),
        SizedBox(
          width: 44,
          child: Text(
            widget.formatDuration(widget.duration),
            style: KikiText.mono(color: k.textSoft, size: 11),
          ),
        ),
      ],
    );
  }
}

/// Icône à bascule : dorée avec un petit point quand elle est active.
class _ToggleIcon extends StatelessWidget {
  const _ToggleIcon({
    required this.icon,
    required this.active,
    required this.tooltip,
    required this.onPressed,
  });

  final IconData icon;
  final bool active;
  final String tooltip;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final k = context.kiki;
    return Stack(
      alignment: Alignment.bottomCenter,
      children: [
        IconButton(
          icon: Icon(icon, size: 19, color: active ? k.accent : k.textSoft),
          tooltip: tooltip,
          visualDensity: VisualDensity.compact,
          onPressed: onPressed,
        ),
        Positioned(
          bottom: 3,
          child: IgnorePointer(
            child: AnimatedScale(
              scale: active ? 1 : 0,
              duration: const Duration(milliseconds: 200),
              curve: Curves.easeOutBack,
              child: Container(
                width: 4,
                height: 4,
                decoration: BoxDecoration(
                  color: k.accent,
                  shape: BoxShape.circle,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// Curseur fin dont la poignée n'apparaît qu'au survol.
class _RevealSlider extends StatelessWidget {
  const _RevealSlider({
    required this.value,
    required this.onChanged,
    required this.semanticFormatterCallback,
    this.secondary,
    this.onChangeStart,
    this.onChangeEnd,
  });

  final double value;
  final double? secondary;
  final ValueChanged<double>? onChanged;
  final ValueChanged<double>? onChangeStart;
  final ValueChanged<double>? onChangeEnd;
  final String Function(double) semanticFormatterCallback;

  @override
  Widget build(BuildContext context) {
    final k = context.kiki;
    return Hoverable(
      cursor: onChanged == null
          ? SystemMouseCursors.basic
          : SystemMouseCursors.click,
      builder: (context, hovered) => SliderTheme(
        data: SliderTheme.of(context).copyWith(
          trackHeight: hovered ? 5 : 4,
          activeTrackColor: hovered ? KikiZikColors.goldBright : k.gold,
          thumbShape: RoundSliderThumbShape(
            enabledThumbRadius: hovered ? 6.5 : 0,
            disabledThumbRadius: 0,
            elevation: 2,
          ),
        ),
        child: Slider(
          secondaryTrackValue: secondary,
          value: value.clamp(0.0, 1.0),
          onChangeStart: onChangeStart,
          onChanged: onChanged,
          onChangeEnd: onChangeEnd,
          semanticFormatterCallback: semanticFormatterCallback,
        ),
      ),
    );
  }
}

class QueuePanel extends StatelessWidget {
  const QueuePanel({super.key, required this.player, required this.onClose});

  final KikiZikPlayerController player;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final k = context.kiki;

    return Container(
      width: 350,
      decoration: BoxDecoration(
        color: k.raised,
        border: Border(left: BorderSide(color: k.line)),
      ),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 18, 10, 12),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Eyebrow('${player.queue.length} titres'),
                      const SizedBox(height: 6),
                      Text(
                        'FILE D’ATTENTE',
                        style: KikiText.display(28, color: k.text),
                      ),
                    ],
                  ),
                ),
                if (player.queue.isNotEmpty)
                  TextButton(
                    onPressed: player.clearQueue,
                    child: const Text('Vider'),
                  ),
                IconButton(
                  icon: const Icon(Icons.close_rounded, size: 19),
                  tooltip: 'Fermer la file',
                  onPressed: onClose,
                ),
              ],
            ),
          ),
          Divider(height: 1, color: k.line),
          Expanded(
            child: player.queue.isEmpty
                ? const ListeningState(
                    icon: Icons.queue_music_rounded,
                    title: 'La file est vide',
                    description:
                        'Ajoute un titre depuis son menu ou lance une lecture.',
                  )
                : ListView.builder(
                    padding: const EdgeInsets.fromLTRB(10, 10, 10, 16),
                    itemCount: player.queue.length,
                    itemBuilder: (context, index) {
                      final track = player.queue[index];
                      final isCurrent = index == player.currentIndex;
                      final isNextHeader =
                          index == player.currentIndex + 1 &&
                          player.currentIndex >= 0;
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (isNextHeader)
                            Padding(
                              padding: const EdgeInsets.fromLTRB(10, 14, 10, 6),
                              child: Eyebrow('À suivre', color: k.textSoft),
                            ),
                          _QueueRow(
                            track: track,
                            isCurrent: isCurrent,
                            isPlaying: player.isPlaying,
                            isPast: index < player.currentIndex,
                            theme: theme,
                            onTap: () => player.jumpToQueueIndex(index),
                            onRemove: () => player.removeFromQueue(index),
                          ),
                        ],
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}

class _QueueRow extends StatelessWidget {
  const _QueueRow({
    required this.track,
    required this.isCurrent,
    required this.isPlaying,
    required this.isPast,
    required this.theme,
    required this.onTap,
    required this.onRemove,
  });

  final Track track;
  final bool isCurrent;
  final bool isPlaying;
  final bool isPast;
  final ThemeData theme;
  final VoidCallback onTap;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final k = context.kiki;
    return Hoverable(
      cursor: SystemMouseCursors.click,
      builder: (context, hovered) => Opacity(
        opacity: isPast && !hovered ? 0.55 : 1,
        child: Material(
          color: isCurrent
              ? k.gold.withValues(alpha: k.isDark ? 0.10 : 0.18)
              : hovered
              ? k.text.withValues(alpha: 0.05)
              : Colors.transparent,
          borderRadius: BorderRadius.circular(10),
          child: InkWell(
            borderRadius: BorderRadius.circular(10),
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(8, 6, 2, 6),
              child: Row(
                children: [
                  Stack(
                    alignment: Alignment.center,
                    children: [
                      ArtworkImage(
                        url: track.thumbnailUrl,
                        size: 42,
                        borderRadius: 5,
                      ),
                      if (isCurrent)
                        Container(
                          width: 42,
                          height: 42,
                          decoration: BoxDecoration(
                            color: Colors.black.withValues(alpha: 0.5),
                            borderRadius: BorderRadius.circular(5),
                          ),
                          alignment: Alignment.center,
                          child: EqualizerBars(
                            playing: isPlaying,
                            size: 16,
                            color: KikiZikColors.gold,
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          track.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w600,
                            color: isCurrent ? k.accent : k.text,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          track.artistText,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodySmall?.copyWith(
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                  AnimatedOpacity(
                    opacity: hovered ? 1 : 0.4,
                    duration: const Duration(milliseconds: 160),
                    child: IconButton(
                      icon: const Icon(Icons.close_rounded, size: 16),
                      visualDensity: VisualDensity.compact,
                      tooltip: 'Retirer ${track.title} de la file',
                      onPressed: onRemove,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
