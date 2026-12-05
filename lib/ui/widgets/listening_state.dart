import 'package:material_ui/material_ui.dart';

import '../theme/kikizik_theme.dart';
import 'kiki_ui.dart';

class ListeningState extends StatelessWidget {
  const ListeningState({
    super.key,
    required this.title,
    this.icon,
    this.description,
    this.action,
  });

  final String title;
  final IconData? icon;
  final String? description;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final k = context.kiki;
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(28),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 380),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon == null)
                EqualizerBars(playing: true, size: 34, bars: 5, color: k.gold)
              else
                Container(
                  width: 64,
                  height: 64,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(
                      colors: [
                        k.gold.withValues(alpha: 0.24),
                        k.gold.withValues(alpha: 0.06),
                      ],
                    ),
                  ),
                  child: Icon(icon, size: 28, color: k.accent),
                ),
              const SizedBox(height: 18),
              Semantics(
                liveRegion: true,
                child: Text(
                  title,
                  textAlign: TextAlign.center,
                  style: KikiText.serif(24, color: k.text),
                ),
              ),
              if (description != null) ...[
                const SizedBox(height: 8),
                Text(
                  description!,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: k.textSoft,
                  ),
                ),
              ],
              if (action != null) ...[const SizedBox(height: 20), action!],
            ],
          ),
        ),
      ),
    );
  }
}
