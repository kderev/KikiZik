import 'package:flutter_test/flutter_test.dart';
import 'package:kikizik/core/models/music_models.dart';
import 'package:kikizik/core/storage/listening_history.dart';
import 'package:kikizik/ui/screens/statistics_screen.dart';
import 'package:kikizik/ui/theme/kikizik_theme.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets(
    'light statistics merge artist names and maintain text contrast',
    (tester) async {
      final history = ListeningHistory();
      addTearDown(history.dispose);
      final now = DateTime.now();
      for (var i = 0; i < 2; i++) {
        await history.save(
          ListeningEntry(
            track: Track(
              id: '$i',
              title: 'Title $i',
              artists: [
                i == 0
                    ? const ArtistRef(id: 'UC1', name: 'Artist')
                    : const ArtistRef(name: ' artist '),
              ],
            ),
            startedAt: now.subtract(Duration(seconds: i)),
            listened: const Duration(seconds: 15),
          ),
        );
      }
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(1000, 1200);
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MaterialApp(
          theme: KikiZikTheme.light(),
          home: Scaffold(
            body: StatisticsScreen(history: history, onPlay: (_) {}),
          ),
        ),
      );
      expect(find.text('1'), findsOneWidget);
      final totals = tester.widgetList<Text>(find.text('30 s'));
      expect(totals, hasLength(2));
      for (final text in totals) {
        final color = text.style!.color!;
        expect(color, KikiPalette.light.accent);
        expect(
          (KikiPalette.light.elevated.computeLuminance() + 0.05) /
              (color.computeLuminance() + 0.05),
          greaterThanOrEqualTo(4.5),
        );
      }
    },
  );
}
