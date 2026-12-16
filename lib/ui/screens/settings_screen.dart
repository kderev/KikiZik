import 'package:material_ui/material_ui.dart';

import '../../core/models/music_models.dart';
import '../../core/storage/local_library_store.dart';
import '../theme/kikizik_theme.dart';
import '../widgets/kiki_ui.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key, required this.library});

  final LocalLibraryStore library;

  @override
  Widget build(BuildContext context) {
    final k = context.kiki;

    return ListView(
      padding: const EdgeInsets.only(bottom: 48),
      children: [
        const ScreenHeader(
          eyebrow: 'Préférences / Système',
          title: 'Réglages',
          tagline: 'Ajuste le son et l’ambiance à ta convenance.',
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 28),
          child: Align(
            alignment: Alignment.topLeft,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 720),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _sectionCard(
                    context,
                    eyebrow: '01 / Lecture audio',
                    title: 'Qualité de streaming',
                    subtitle: 'La qualité haute privilégie le meilleur débit audio disponible (Opus / AAC).',
                    child: SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: SegmentedButton<AudioQualityPreference>(
                        segments: AudioQualityPreference.values
                            .map(
                              (q) =>
                                  ButtonSegment(value: q, label: Text(q.label)),
                            )
                            .toList(),
                        selected: {library.audioQuality},
                        onSelectionChanged: (s) =>
                            library.setAudioQuality(s.first),
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),
                  _sectionCard(
                    context,
                    eyebrow: '02 / Apparence',
                    title: 'Ambiance visuelle',
                    subtitle: 'Choisis entre la salle obscure encre & or ou le papier crème lumineux.',
                    child: Row(
                      children: [
                        Expanded(
                          child: _ThemeOptionCard(
                            label: 'Salle obscure',
                            subtitle: 'Encre & or',
                            selected: library.darkMode,
                            bg: KikiZikColors.ink,
                            surface: KikiZikColors.inkSurface,
                            accent: KikiZikColors.gold,
                            text: KikiZikColors.cream,
                            onTap: () => library.setDarkMode(true),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _ThemeOptionCard(
                            label: 'Papier crème',
                            subtitle: 'Clair & doux',
                            selected: !library.darkMode,
                            bg: KikiZikColors.paper,
                            surface: KikiZikColors.paperSurface,
                            accent: KikiZikColors.paperGold,
                            text: KikiZikColors.paperInk,
                            onTap: () => library.setDarkMode(false),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),
                  _sectionCard(
                    context,
                    eyebrow: '03 / Confidentialité',
                    title: 'Historique d’écoute',
                    subtitle: 'Efface les écoutes récentes et les statistiques de cet appareil.',
                    child: OutlinedButton.icon(
                      icon: const Icon(Icons.delete_outline_rounded),
                      label: const Text('Effacer l’historique'),
                      onPressed: () async {
                        final confirmed = await showDialog<bool>(
                          context: context,
                          builder: (ctx) => AlertDialog(
                            title: const Text('Effacer l’historique ?'),
                            content: const Text(
                              'Les écoutes récentes et les statistiques seront supprimées définitivement. Tes favoris et playlists seront conservés.',
                            ),
                            actions: [
                              TextButton(
                                onPressed: () => Navigator.pop(ctx, false),
                                child: const Text('Annuler'),
                              ),
                              FilledButton(
                                onPressed: () => Navigator.pop(ctx, true),
                                child: const Text('Effacer'),
                              ),
                            ],
                          ),
                        );
                        if (confirmed == true) {
                          final cleared = await library.clearListeningHistory();
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  cleared ? 'Historique effacé' : 'La suppression de l’historique sur cet appareil a échoué.',
                                ),
                              ),
                            );
                          }
                        }
                      },
                    ),
                  ),
                  const SizedBox(height: 18),
                  _sectionCard(
                    context,
                    eyebrow: '04 / À propos',
                    title: 'KikiZik',
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const KikiBrand(size: 22),
                        const SizedBox(height: 12),
                        Text(
                          'Lecteur de musique cross-platform construit en Flutter. '
                          'Moteur YouTube Music InnerTube maison (WEB_REMIX + VISIONOS / SABR / ANDROID_VR / iOS) '
                          'et lecture native via media_kit (libmpv).',
                          style: TextStyle(
                            color: k.textSoft,
                            fontSize: 13.5,
                            height: 1.55,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _sectionCard(
    BuildContext context, {
    required String eyebrow,
    required String title,
    String? subtitle,
    required Widget child,
  }) {
    final k = context.kiki;
    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: k.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: k.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Eyebrow(eyebrow),
          const SizedBox(height: 10),
          Text(title.toUpperCase(), style: KikiText.display(26, color: k.text)),
          if (subtitle != null) ...[
            const SizedBox(height: 6),
            Text(
              subtitle,
              style: TextStyle(color: k.textSoft, fontSize: 13.5, height: 1.45),
            ),
          ],
          const SizedBox(height: 16),
          child,
        ],
      ),
    );
  }
}

class _ThemeOptionCard extends StatelessWidget {
  const _ThemeOptionCard({
    required this.label,
    required this.subtitle,
    required this.selected,
    required this.bg,
    required this.surface,
    required this.accent,
    required this.text,
    required this.onTap,
  });

  final String label;
  final String subtitle;
  final bool selected;
  final Color bg;
  final Color surface;
  final Color accent;
  final Color text;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final k = context.kiki;
    return Hoverable(
      cursor: SystemMouseCursors.click,
      builder: (context, hovered) => Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(12),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: selected ? k.elevated : k.raised,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: selected
                    ? k.gold
                    : hovered
                    ? k.lineStrong
                    : k.line,
                width: selected ? 1.8 : 1,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Mini aperçu de la palette
                Container(
                  height: 44,
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: bg,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: k.line),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 24,
                        height: 24,
                        decoration: BoxDecoration(
                          color: accent,
                          borderRadius: BorderRadius.circular(5),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              height: 6,
                              width: 56,
                              decoration: BoxDecoration(
                                color: text,
                                borderRadius: BorderRadius.circular(3),
                              ),
                            ),
                            const SizedBox(height: 5),
                            Container(
                              height: 5,
                              width: 36,
                              decoration: BoxDecoration(
                                color: surface,
                                borderRadius: BorderRadius.circular(3),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            label,
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 14,
                              color: k.text,
                            ),
                          ),
                          Text(
                            subtitle,
                            style: KikiText.serif(15, color: k.textSoft),
                          ),
                        ],
                      ),
                    ),
                    if (selected)
                      Icon(
                        Icons.check_circle_rounded,
                        size: 20,
                        color: k.accent,
                      ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
