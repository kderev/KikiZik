import 'package:material_ui/material_ui.dart';
import 'artwork_image.dart';

class MediaCard extends StatelessWidget {
  const MediaCard({
    super.key,
    required this.title,
    this.subtitle,
    required this.thumbnailUrl,
    required this.onTap,
    this.isCircular = false,
    this.width = 160,
    this.fallbackIcon = Icons.album_rounded,
  });

  final String title;
  final String? subtitle;
  final String? thumbnailUrl;
  final VoidCallback onTap;
  final bool isCircular;
  final double width;
  final IconData fallbackIcon;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return SizedBox(
      width: width,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: Padding(
          padding: const EdgeInsets.all(6),
          child: Column(
            crossAxisAlignment: isCircular
                ? CrossAxisAlignment.center
                : CrossAxisAlignment.start,
            children: [
              ArtworkImage(
                url: thumbnailUrl,
                size: width - 12,
                borderRadius: 8,
                isCircular: isCircular,
                fallbackIcon: fallbackIcon,
              ),
              const SizedBox(height: 8),
              Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: isCircular ? TextAlign.center : TextAlign.start,
                style: theme.textTheme.bodyMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
              if (subtitle != null && subtitle!.isNotEmpty) ...[
                const SizedBox(height: 2),
                Text(
                  subtitle!,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: isCircular ? TextAlign.center : TextAlign.start,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
