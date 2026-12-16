import 'package:material_ui/material_ui.dart';

import '../theme/kikizik_theme.dart';

class ArtworkImage extends StatelessWidget {
  const ArtworkImage({
    super.key,
    required this.url,
    required this.size,
    this.borderRadius = 8,
    this.isCircular = false,
    this.fallbackIcon = Icons.music_note_rounded,
    this.shadow = false,
  });

  final String? url;
  final double size;
  final double borderRadius;
  final bool isCircular;
  final IconData fallbackIcon;

  /// Ajoute une ombre portée douce sous la pochette.
  final bool shadow;

  @override
  Widget build(BuildContext context) {
    final k = context.kiki;
    final placeholder = Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [k.elevated, k.surface],
        ),
      ),
      alignment: Alignment.center,
      child: Icon(
        fallbackIcon,
        size: (size * 0.36).clamp(16, 56),
        color: k.accent.withValues(alpha: 0.7),
      ),
    );

    final pixels = size.isFinite && size > 0
        ? (size * MediaQuery.devicePixelRatioOf(context)).ceil()
        : null;
    final image = (url == null || url!.isEmpty)
        ? placeholder
        : Image.network(
            url!,
            width: size,
            height: size,
            cacheWidth: pixels,
            cacheHeight: pixels,
            fit: BoxFit.cover,
            excludeFromSemantics: true,
            errorBuilder: (_, _, _) => placeholder,
            frameBuilder: (context, child, frame, wasSync) {
              if (wasSync) return child;
              return Stack(
                children: [
                  placeholder,
                  AnimatedOpacity(
                    opacity: frame == null ? 0 : 1,
                    duration: const Duration(milliseconds: 320),
                    curve: Curves.easeOut,
                    child: child,
                  ),
                ],
              );
            },
          );

    final clipped = isCircular
        ? ClipOval(child: image)
        : ClipRRect(
            borderRadius: BorderRadius.circular(borderRadius),
            child: image,
          );

    if (!shadow) return clipped;
    return DecoratedBox(
      decoration: BoxDecoration(
        shape: isCircular ? BoxShape.circle : BoxShape.rectangle,
        borderRadius: isCircular ? null : BorderRadius.circular(borderRadius),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: k.isDark ? 0.5 : 0.22),
            blurRadius: size * 0.16,
            offset: Offset(0, size * 0.06),
          ),
        ],
      ),
      child: clipped,
    );
  }
}
