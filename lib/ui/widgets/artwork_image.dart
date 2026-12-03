import 'package:material_ui/material_ui.dart';

class ArtworkImage extends StatelessWidget {
  const ArtworkImage({
    super.key,
    required this.url,
    required this.size,
    this.borderRadius = 8,
    this.isCircular = false,
    this.fallbackIcon = Icons.music_note_rounded,
  });

  final String? url;
  final double size;
  final double borderRadius;
  final bool isCircular;
  final IconData fallbackIcon;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final placeholder = Container(
      width: size,
      height: size,
      color: scheme.surfaceContainerHigh,
      alignment: Alignment.center,
      child: Icon(
        fallbackIcon,
        size: (size * 0.42).clamp(16, 48),
        color: scheme.onSurfaceVariant,
      ),
    );

    final image = (url == null || url!.isEmpty)
        ? placeholder
        : Image.network(
            url!,
            width: size,
            height: size,
            fit: BoxFit.cover,
            excludeFromSemantics: true,
            errorBuilder: (_, _, _) => placeholder,
            loadingBuilder: (context, child, progress) {
              if (progress == null) return child;
              return placeholder;
            },
          );

    if (isCircular) {
      return ClipOval(child: image);
    }
    return ClipRRect(
      borderRadius: BorderRadius.circular(borderRadius),
      child: image,
    );
  }
}
