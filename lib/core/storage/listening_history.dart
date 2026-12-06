import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/music_models.dart';

class ListeningEntry {
  const ListeningEntry({
    required this.track,
    required this.startedAt,
    required this.listened,
  });

  final Track track;
  final DateTime startedAt;
  final Duration listened;

  Map<String, dynamic> toJson() => {
    'track': track.toJson(),
    'startedAt': startedAt.toUtc().toIso8601String(),
    'listenedMs': listened.inMilliseconds,
  };

  factory ListeningEntry.fromJson(Map<String, dynamic> json) => ListeningEntry(
    track: Track.fromJson(json['track'] as Map<String, dynamic>),
    startedAt: DateTime.parse(json['startedAt'] as String),
    listened: Duration(milliseconds: json['listenedMs'] as int),
  );
}

String listeningDay(DateTime date) =>
    '${date.year.toString().padLeft(4, '0')}-'
    '${date.month.toString().padLeft(2, '0')}-'
    '${date.day.toString().padLeft(2, '0')}';

class ListeningHistory extends ChangeNotifier {
  static const _prefix = 'kikizik_listening_day_v1_';
  final _days = <String, Map<DateTime, ListeningEntry>>{};
  SharedPreferences? _preferences;
  Future<void> _writes = Future.value();
  List<ListeningEntry>? _snapshot;

  List<ListeningEntry> get entries => _snapshot ??= List.unmodifiable(
    _days.values.expand((day) => day.values).toList()
      ..sort((a, b) => b.startedAt.compareTo(a.startedAt)),
  );

  void load(SharedPreferences preferences) {
    _preferences = preferences;
    for (final key in preferences.getKeys().where(
      (key) => key.startsWith(_prefix),
    )) {
      final day = <DateTime, ListeningEntry>{};
      try {
        final rows =
            jsonDecode(preferences.getString(key) ?? '[]') as List<dynamic>;
        for (final row in rows) {
          try {
            final entry = ListeningEntry.fromJson(row as Map<String, dynamic>);
            if (entry.listened > Duration.zero) day[entry.startedAt] = entry;
          } catch (_) {
            // Recover the intact entries from a partially invalid day.
          }
        }
      } catch (_) {
        continue;
      }
      _days[key.substring(_prefix.length)] = day;
    }
    _snapshot = null;
    notifyListeners();
  }

  Future<void> save(ListeningEntry entry) {
    final date = listeningDay(entry.startedAt.toLocal());
    final day = _days.putIfAbsent(date, () => {});
    if ((day[entry.startedAt]?.listened ?? Duration.zero) >= entry.listened) {
      return _writes;
    }
    day[entry.startedAt] = entry;
    _snapshot = null;
    notifyListeners();

    final preferences = _preferences;
    if (preferences != null) {
      final data = jsonEncode(
        day.values.map((entry) => entry.toJson()).toList(),
      );
      _writes = _writes.then((_) async {
        try {
          if (!await preferences.setString('$_prefix$date', data)) {
            debugPrint('Impossible d’enregistrer l’historique du $date.');
          }
        } catch (error) {
          debugPrint('Impossible d’enregistrer l’historique du $date : $error');
        }
      });
    }
    return _writes;
  }
}
