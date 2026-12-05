import 'package:material_ui/material_ui.dart';

import '../theme/kikizik_theme.dart';
import 'artwork_image.dart';
import 'kiki_ui.dart';

class MediaCard extends StatelessWidget {
  const MediaCard({
    super.key,
    required this.title,
    this.subtitle,
    required this.thumbnailUrl,
    required this.onTap,
    this.isCircular = false,
    this.width = 168,
    this.fallbackIcon = Icons.album_rounded,
    this.showPlayHint = true,
  });

  final String title;
  final String? subtitle;
  final String? thumbnailUrl;
  final VoidCallback onTap;
  final bool isCircular;
  final double width;
  final IconData fallbackIcon;
  final bool showPlayHint;

  /// Hauteur totale occupée par une carte (pochette + textes).
  static double heightFor(BuildContext context, {double width = 168}) =>
      width + MediaQuery.textScalerOf(context).scale(52);

  @override
  Widget build(BuildContext context) {
    final k = context.kiki;
    final theme = Theme.of(context);
    final art = width - 12;

    return SizedBox(
      width: width,
      child: Hoverable(
        cursor: SystemMouseCursors.click,
        builder: (context, hovered) => Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(12),
            hoverColor: Colors.transparent,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 220),
              curve: Curves.easeOut,
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: hovered ? k.surface : Colors.transparent,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                crossAxisAlignment: isCircular
                    ? CrossAxisAlignment.center
                    : CrossAxisAlignment.start,
                children: [
                  Stack(
                    clipBehavior: Clip.none,
                    children: [
                      AnimatedScale(
                        scale: hovered ? 1.025 : 1,
                        duration: const Duration(milliseconds: 380),
                        curve: Curves.easeOutCubic,
                        child: ArtworkImage(
                          url: thumbnailUrl,
                          size: art,
                          borderRadius: 6,
                          isCircular: isCircular,
                          fallbackIcon: fallbackIcon,
                          shadow: true,
                        ),
                      ),
                      if (showPlayHint)
                        Positioned(
                          right: isCircular ? art * 0.06 : 8,
                          bottom: isCircular ? art * 0.06 : 8,
                          child: IgnorePointer(
                            child: AnimatedSlide(
                              offset: hovered
                                  ? Offset.zero
                                  : const Offset(0, 0.35),
                              duration: const Duration(milliseconds: 240),
                              curve: Curves.easeOutCubic,
                              child: AnimatedOpacity(
                                opacity: hovered ? 1 : 0,
                                duration: const Duration(milliseconds: 200),
                                child: Container(
                                  width: 40,
                                  height: 40,
                                  decoration: BoxDecoration(
                                    color: k.gold,
                                    shape: BoxShape.circle,
                                    boxShadow: [
                                      BoxShadow(
                                        color: Colors.black.withValues(
                                          alpha: 0.4,
                                        ),
                                        blurRadius: 12,
                                        offset: const Offset(0, 4),
                                      ),
                                    ],
                                  ),
                                  child: Icon(
                                    isCircular
                                        ? Icons.arrow_forward_rounded
                                        : Icons.play_arrow_rounded,
                                    color: KikiZikColors.onGold,
                                    size: 24,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  AnimatedDefaultTextStyle(
                    duration: const Duration(milliseconds: 180),
                    style: theme.textTheme.bodyMedium!.copyWith(
                      fontWeight: FontWeight.w600,
                      color: hovered ? k.accent : k.text,
                    ),
                    child: Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textAlign: isCircular
                          ? TextAlign.center
                          : TextAlign.start,
                    ),
                  ),
                  if (subtitle != null && subtitle!.isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text(
                      subtitle!,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textAlign: isCircular
                          ? TextAlign.center
                          : TextAlign.start,
                      style: theme.textTheme.bodySmall,
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Étagère horizontale de cartes, avec flèches de défilement sur desktop.
class MediaShelf extends StatefulWidget {
  const MediaShelf({
    super.key,
    required this.itemCount,
    required this.itemBuilder,
    this.cardWidth = 168,
  });

  final int itemCount;
  final Widget Function(BuildContext context, int index) itemBuilder;
  final double cardWidth;

  @override
  State<MediaShelf> createState() => _MediaShelfState();
}

class _MediaShelfState extends State<MediaShelf> {
  final ScrollController _controller = ScrollController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _scrollBy(double delta) {
    if (!_controller.hasClients) return;
    final target = (_controller.offset + delta).clamp(
      0.0,
      _controller.position.maxScrollExtent,
    );
    _controller.animateTo(
      target,
      duration: const Duration(milliseconds: 420),
      curve: Curves.easeOutCubic,
    );
  }

  @override
  Widget build(BuildContext context) {
    final height = MediaCard.heightFor(context, width: widget.cardWidth);
    final showArrows = MediaQuery.sizeOf(context).width >= 760;

    return Hoverable(
      builder: (context, hovered) => SizedBox(
        height: height,
        child: Stack(
          children: [
            ListView.separated(
              controller: _controller,
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 22),
              itemCount: widget.itemCount,
              separatorBuilder: (_, _) => const SizedBox(width: 4),
              itemBuilder: widget.itemBuilder,
            ),
            if (showArrows) ...[
              _arrow(hovered, left: true, height: height),
              _arrow(hovered, left: false, height: height),
            ],
          ],
        ),
      ),
    );
  }

  Widget _arrow(bool visible, {required bool left, required double height}) {
    final k = context.kiki;
    return Positioned(
      left: left ? 10 : null,
      right: left ? null : 10,
      top: (widget.cardWidth - 40) / 2,
      child: AnimatedOpacity(
        opacity: visible ? 1 : 0,
        duration: const Duration(milliseconds: 200),
        child: IgnorePointer(
          ignoring: !visible,
          child: Material(
            color: k.elevated.withValues(alpha: 0.94),
            shape: const CircleBorder(),
            elevation: 6,
            shadowColor: Colors.black54,
            child: IconButton(
              tooltip: left ? 'Défiler à gauche' : 'Défiler à droite',
              icon: Icon(
                left ? Icons.chevron_left_rounded : Icons.chevron_right_rounded,
                color: k.text,
              ),
              onPressed: () => _scrollBy(
                (left ? -1 : 1) * widget.cardWidth * 3,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
