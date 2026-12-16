import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../core/models/music_models.dart';
import '../../core/storage/listening_history.dart';
import '../theme/kikizik_theme.dart';
import '../widgets/artwork_image.dart';

class StatisticsScreen extends StatefulWidget {
  const StatisticsScreen({
    super.key,
    required this.history,
    required this.onPlay,
  });

  final ListeningHistory history;
  final ValueChanged<Track> onPlay;

  @override
  State<StatisticsScreen> createState() => _StatisticsScreenState();
}

enum _Period {
  today('Aujourd’hui', 1),
  week('7 jours', 7),
  month('30 jours', 30),
  quarter('90 jours', 90),
  all('Tout', null);

  const _Period(this.label, this.days);
  final String label;
  final int? days;
}

class _StatisticsScreenState extends State<StatisticsScreen> {
  final TextEditingController _queryController = TextEditingController();
  _Period _period = _Period.month;
  String _query = '';
  List<ListeningEntry>? _source;
  String? _day;
  _Period? _summarizedPeriod;
  late _Summary _summary;

  @override
  void dispose() {
    _queryController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.history,
      builder: (context, _) {
        final source = widget.history.entries;
        final today = DateTime.now();
        final day = listeningDay(today);
        if (!identical(source, _source) ||
            _summarizedPeriod != _period ||
            day != _day) {
          _source = source;
          _day = day;
          _summarizedPeriod = _period;
          _summary = _Summary(source, today, _period.days);
        }
        return _buildContent(context);
      },
    );
  }

  Widget _buildContent(BuildContext context) {
    final k = context.kiki;
    final summary = _summary;
    final rows = _query.isEmpty
        ? summary.entries
        : summary.entries.where((entry) {
            final track = entry.track;
            return '${track.title} ${track.artistText} ${track.album?.name ?? ''}'
                .toLowerCase()
                .contains(_query);
          }).toList();

    return CustomScrollView(
      key: const PageStorageKey('listening-statistics'),
      slivers: [
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(24, 24, 24, 12),
          sliver: SliverList.list(
            children: [
              Text('Statistiques', style: KikiText.display(42, color: k.text)),
              const SizedBox(height: 8),
              Text(
                'Ton historique d’écoute sur cet appareil.',
                style: TextStyle(color: k.textSoft),
              ),
              const SizedBox(height: 18),
              Wrap(
                spacing: 8,
                runSpacing: 4,
                children: [
                  for (final period in _Period.values)
                    ChoiceChip(
                      label: Text(period.label),
                      selected: _period == period,
                      onSelected: (_) => setState(() => _period = period),
                    ),
                ],
              ),
              const SizedBox(height: 18),
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  _metric(context, 'Temps écouté', _duration(summary.total)),
                  _metric(context, 'Écoutes', '${summary.entries.length}'),
                  _metric(
                    context,
                    'Titres différents',
                    '${summary.tracks.length}',
                  ),
                  _metric(
                    context,
                    'Artistes différents',
                    '${summary.artists.length}',
                  ),
                ],
              ),
              if (summary.entries.isNotEmpty) ...[
                const SizedBox(height: 24),
                _heading(context, 'Activité d’écoute'),
                const SizedBox(height: 10),
                _ActivityChart(buckets: summary.buckets),
                const SizedBox(height: 22),
                LayoutBuilder(
                  builder: (context, constraints) {
                    final width = constraints.maxWidth;
                    final columns = width >= 820
                        ? 3
                        : width >= 545
                        ? 2
                        : 1;
                    final panelWidth = (width - (columns - 1) * 12) / columns;
                    return Wrap(
                      spacing: 12,
                      runSpacing: 12,
                      children: [
                        _ranking(
                          context,
                          'Titres les plus écoutés',
                          summary.tracks,
                          panelWidth,
                        ),
                        _ranking(
                          context,
                          'Artistes les plus écoutés',
                          summary.artists,
                          panelWidth,
                        ),
                        if (summary.albums.isNotEmpty)
                          _ranking(
                            context,
                            'Albums les plus écoutés',
                            summary.albums,
                            panelWidth,
                          ),
                      ],
                    );
                  },
                ),
              ],
              const SizedBox(height: 24),
              _heading(context, 'Historique détaillé'),
              if (summary.entries.isNotEmpty) ...[
                const SizedBox(height: 12),
                TextField(
                  controller: _queryController,
                  decoration: InputDecoration(
                    prefixIcon: const Icon(Icons.search_rounded),
                    hintText: 'Filtrer par titre, artiste ou album',
                    suffixIcon: _query.isNotEmpty
                        ? IconButton(
                            tooltip: 'Effacer le filtre',
                            icon: const Icon(Icons.close_rounded, size: 18),
                            onPressed: () {
                              _queryController.clear();
                              setState(() => _query = '');
                            },
                          )
                        : null,
                  ),
                  onChanged: (value) =>
                      setState(() => _query = value.trim().toLowerCase()),
                ),
              ],
              if (rows.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 18),
                  child: Text(
                    _source!.isEmpty
                        ? 'Lance un titre pour commencer ton historique détaillé.'
                        : summary.entries.isEmpty
                        ? 'Aucune écoute sur cette période.'
                        : 'Aucune écoute ne correspond à ta recherche.',
                    style: TextStyle(color: k.textSoft),
                  ),
                ),
            ],
          ),
        ),
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
          sliver: SliverList.builder(
            itemCount: rows.length,
            itemBuilder: (context, index) {
              final entry = rows[index];
              final track = entry.track;
              final date = entry.startedAt.toLocal();
              return Material(
                type: MaterialType.transparency,
                child: ListTile(
                  leading: ArtworkImage(url: track.thumbnailUrl, size: 40),
                  title: Text(
                    track.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  subtitle: Text(
                    '${track.artistText}\n${_date(date)} à ${_two(date.hour)}:${_two(date.minute)}:${_two(date.second)}',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  isThreeLine: true,
                  trailing: Text(_duration(entry.listened)),
                  onTap: () => widget.onPlay(track),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _metric(BuildContext context, String label, String value) {
    final k = context.kiki;
    return Container(
      constraints: const BoxConstraints(minWidth: 140),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: k.elevated,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: TextStyle(color: k.textSoft)),
          Text(value, style: KikiText.display(27, color: k.accent)),
        ],
      ),
    );
  }

  Widget _heading(BuildContext context, String value) =>
      Text(value, style: Theme.of(context).textTheme.titleLarge);

  Widget _ranking(
    BuildContext context,
    String title,
    Map<String, _Rank> ranks,
    double width,
  ) {
    final k = context.kiki;
    final ordered = ranks.values.toList()
      ..sort((a, b) {
        final byTime = b.duration.compareTo(a.duration);
        return byTime == 0 ? a.title.compareTo(b.title) : byTime;
      });
    return SizedBox(
      width: width,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: k.elevated,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: Theme.of(context).textTheme.titleSmall),
              for (final rank in ordered.take(5))
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          rank.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        _duration(rank.duration),
                        style: TextStyle(color: k.accent),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Summary {
  _Summary(List<ListeningEntry> source, DateTime today, int? days) {
    final end = DateTime.utc(today.year, today.month, today.day);
    final earliest = source.isEmpty ? today : source.last.startedAt.toLocal();
    final rawStart = days == null
        ? DateTime.utc(earliest.year, earliest.month, earliest.day)
        : end.subtract(Duration(days: days - 1));
    final start = rawStart.isAfter(end) ? end : rawStart;
    final dayCount = math.max(1, end.difference(start).inDays + 1);
    final width = (dayCount / 14).ceil();

    buckets = [
      for (var offset = 0; offset < dayCount; offset += width)
        _Bucket(
          start.add(Duration(days: offset)),
          start.add(Duration(days: math.min(offset + width, dayCount) - 1)),
        ),
    ];
    for (final entry in source) {
      final local = entry.startedAt.toLocal();
      final date = DateTime.utc(local.year, local.month, local.day);
      final offset = date.difference(start).inDays;
      if (offset < 0 || offset >= dayCount) continue;
      entries.add(entry);
      total += entry.listened;
      buckets[offset ~/ width].duration += entry.listened;
      final track = entry.track;
      _add(
        tracks,
        track.id,
        '${track.title} · ${track.artistText}',
        entry.listened,
      );
      final credited = <String>{};
      for (final artist in track.artists) {
        final id = artist.name.trim().toLowerCase();
        if (credited.add(id)) _add(artists, id, artist.name, entry.listened);
      }
      final album = track.album;
      if (album != null && album.name.isNotEmpty) {
        _add(
          albums,
          album.id ?? '${album.name} · ${track.artistText}',
          album.name,
          entry.listened,
        );
      }
    }
  }

  final entries = <ListeningEntry>[];
  final tracks = <String, _Rank>{};
  final artists = <String, _Rank>{};
  final albums = <String, _Rank>{};
  late final List<_Bucket> buckets;
  Duration total = Duration.zero;

  void _add(
    Map<String, _Rank> ranks,
    String id,
    String title,
    Duration duration,
  ) {
    ranks.putIfAbsent(id, () => _Rank(title)).duration += duration;
  }
}

class _Rank {
  _Rank(this.title);
  final String title;
  Duration duration = Duration.zero;
}

class _Bucket {
  _Bucket(this.start, this.end);
  final DateTime start;
  final DateTime end;
  Duration duration = Duration.zero;
}

class _ActivityChart extends StatelessWidget {
  const _ActivityChart({required this.buckets});
  final List<_Bucket> buckets;

  @override
  Widget build(BuildContext context) {
    final k = context.kiki;
    final maxMs = buckets
        .map((bucket) => bucket.duration.inMilliseconds)
        .fold(1, math.max);
    return Column(
      children: [
        SizedBox(
          height: 82,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              for (final bucket in buckets)
                Expanded(
                  child: Tooltip(
                    message:
                        '${_date(bucket.start)}'
                        '${bucket.start == bucket.end ? '' : ' au ${_date(bucket.end)}'}'
                        ' · ${_duration(bucket.duration)}',
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 2),
                      child: Align(
                        alignment: Alignment.bottomCenter,
                        child: Container(
                          width: 44,
                          height: math.max(
                            2.0,
                            82 * bucket.duration.inMilliseconds / maxMs,
                          ),
                          decoration: BoxDecoration(
                            color: bucket.duration == Duration.zero
                                ? k.elevated
                                : k.gold,
                            borderRadius: const BorderRadius.vertical(
                              top: Radius.circular(4),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 6),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              _date(buckets.first.start),
              style: TextStyle(color: k.textSoft),
            ),
            if (buckets.first.start != buckets.last.end)
              Text(
                _date(buckets.last.end),
                style: TextStyle(color: k.textSoft),
              ),
          ],
        ),
      ],
    );
  }
}

String _two(int value) => value.toString().padLeft(2, '0');

String _date(DateTime date) =>
    '${_two(date.day)}/${_two(date.month)}/${date.year}';

String _duration(Duration duration) {
  if (duration == Duration.zero) return '0 s';
  if (duration.inSeconds == 0) return '< 1 s';
  if (duration.inHours > 0) {
    return '${duration.inHours} h ${_two(duration.inMinutes % 60)} min';
  }
  if (duration.inMinutes > 0) {
    return '${duration.inMinutes} min ${_two(duration.inSeconds % 60)} s';
  }
  return '${duration.inSeconds} s';
}
