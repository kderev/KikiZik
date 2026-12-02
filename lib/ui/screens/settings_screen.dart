import 'package:material_ui/material_ui.dart';
import '../../core/models/music_models.dart';
import '../../core/storage/local_library_store.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key, required this.library});

  final LocalLibraryStore library;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return ListView(
      padding: const EdgeInsets.all(24),
      children: [
        Text(
          'Reglages',
          style: theme.textTheme.headlineSmall?.copyWith(
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 20),
        _sectionCard(
          context,
          title: 'Lecture audio',
          children: [
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Qualite de streaming'),
              subtitle: const Text(
                'Haute privilégie Opus ~160 kbps / meilleur bitrate disponible.',
              ),
              trailing: SegmentedButton<AudioQualityPreference>(
                segments: AudioQualityPreference.values
                    .map((q) => ButtonSegment(value: q, label: Text(q.label)))
                    .toList(),
                selected: {library.audioQuality},
                onSelectionChanged: (s) => library.setAudioQuality(s.first),
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        _sectionCard(
          context,
          title: 'Apparence',
          children: [
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Mode sombre'),
              subtitle: const Text('Interface sobre sombre par defaut'),
              value: library.darkMode,
              onChanged: library.setDarkMode,
            ),
          ],
        ),
        const SizedBox(height: 14),
        _sectionCard(
          context,
          title: 'A propos de KikiZik',
          children: [
            Text(
              'KikiZik v1.0.0 — Base Flutter cross-platform originale.\n'
              'Moteur YouTube Music InnerTube maison (WEB_REMIX + ANDROID_VR / iOS / TV fallback) '
              'et lecture native via media_kit (libmpv).',
              style: theme.textTheme.bodySmall?.copyWith(
                color: scheme.onSurfaceVariant,
                height: 1.5,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _sectionCard(
    BuildContext context, {
    required String title,
    required List<Widget> children,
  }) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: scheme.surfaceContainer,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: scheme.outline),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: theme.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 10),
          ...children,
        ],
      ),
    );
  }
}
