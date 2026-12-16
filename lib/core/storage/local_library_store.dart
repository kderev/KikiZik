import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/music_models.dart';
import 'listening_history.dart';

/// Lightweight local storage for KikiZik (favorites, recent plays, local playlists, preferences).
class LocalLibraryStore extends ChangeNotifier {
  static const _kLikedKey = 'kikizik_liked_tracks_v1';
  static const _kRecentKey = 'kikizik_recent_tracks_v1';
  static const _kPlaylistsKey = 'kikizik_playlists_v1';
  static const _kSearchHistoryKey = 'kikizik_search_history_v1';
  static const _kAudioQualityKey = 'kikizik_audio_quality_v1';
  static const _kDarkModeKey = 'kikizik_dark_mode_v1';

  static const _volumeKey = 'kikizik_volume_v1';
  static const _repeatKey = 'kikizik_repeat_v1';
  Future<void> _writes = Future.value();
  double _volume = 0.85;
  String _repeatMode = 'off';
  double get volume => _volume;
  String get repeatMode => _repeatMode;
  final darkModeNotifier = ValueNotifier(true);

  final listeningHistory = ListeningHistory();
  SharedPreferences? _prefs;

  List<Track> _likedTracks = <Track>[];
  List<Track> _recentTracks = <Track>[];
  List<LocalPlaylist> _playlists = <LocalPlaylist>[];
  List<String> _searchHistory = <String>[];
  AudioQualityPreference _audioQuality = AudioQualityPreference.high;

  List<Track> get likedTracks => List.unmodifiable(_likedTracks);
  List<Track> get recentTracks => List.unmodifiable(_recentTracks);
  List<LocalPlaylist> get playlists => List.unmodifiable(_playlists);
  List<String> get searchHistory => List.unmodifiable(_searchHistory);
  AudioQualityPreference get audioQuality => _audioQuality;
  bool get darkMode => darkModeNotifier.value;

  Future<void> init() async {
    try {
      final preferences = await SharedPreferences.getInstance();
      _prefs = preferences;
      listeningHistory.load(preferences);
      _likedTracks = _decodeTrackList(_prefs?.getString(_kLikedKey));
      _recentTracks = _decodeTrackList(_prefs?.getString(_kRecentKey));
      _playlists = _decodePlaylists(_prefs?.getString(_kPlaylistsKey));
      _searchHistory = List<String>.from(
        _prefs?.getStringList(_kSearchHistoryKey) ?? const <String>[],
      );
      final qualityName = _prefs?.getString(_kAudioQualityKey);
      _audioQuality = AudioQualityPreference.values.firstWhere(
        (q) => q.name == qualityName,
        orElse: () => AudioQualityPreference.high,
      );
      _volume = (preferences.getDouble(_volumeKey) ?? 0.85).clamp(0.0, 1.0);
      _repeatMode = preferences.getString(_repeatKey) ?? 'off';
      darkModeNotifier.value = _prefs?.getBool(_kDarkModeKey) ?? true;
    } catch (error, stackTrace) {
      debugPrint('LocalLibraryStore.init failed, using defaults: $error');
      debugPrintStack(stackTrace: stackTrace);
      _prefs = null;
    }
    notifyListeners();
  }

  @override
  void dispose() {
    darkModeNotifier.dispose();
    listeningHistory.dispose();
    super.dispose();
  }

  bool isLiked(String trackId) => _likedTracks.any((t) => t.id == trackId);

  Future<void> toggleLike(Track track) async {
    final existingIdx = _likedTracks.indexWhere((t) => t.id == track.id);
    if (existingIdx != -1) {
      _likedTracks.removeAt(existingIdx);
    } else {
      _likedTracks.insert(0, track);
    }
    notifyListeners();
    await _saveTrackList(_kLikedKey, _likedTracks);
  }

  Future<void> recordPlay(Track track) async {
    _recentTracks.removeWhere((t) => t.id == track.id);
    _recentTracks.insert(0, track);
    if (_recentTracks.length > 50) {
      _recentTracks = _recentTracks.sublist(0, 50);
    }
    notifyListeners();
    await _saveTrackList(_kRecentKey, _recentTracks);
  }

  Future<LocalPlaylist> createPlaylist(String name) async {
    final trimmed = name.trim();
    final playlist = LocalPlaylist(
      id: 'local_${DateTime.now().microsecondsSinceEpoch}',
      name: trimmed.isEmpty ? 'Ma playlist' : trimmed,
      tracks: const [],
      createdAt: DateTime.now(),
    );
    _playlists.insert(0, playlist);
    notifyListeners();
    await _savePlaylists();
    return playlist;
  }

  Future<void> deletePlaylist(String playlistId) async {
    _playlists.removeWhere((p) => p.id == playlistId);
    notifyListeners();
    await _savePlaylists();
  }

  Future<bool> addTrackToPlaylist(String playlistId, Track track) async {
    final idx = _playlists.indexWhere((p) => p.id == playlistId);
    if (idx == -1) return false;
    final current = _playlists[idx];
    if (current.tracks.any((t) => t.id == track.id)) return false;
    _playlists[idx] = current.copyWith(tracks: [...current.tracks, track]);
    notifyListeners();
    await _savePlaylists();
    return true;
  }

  Future<void> removeTrackFromPlaylist(
    String playlistId,
    String trackId,
  ) async {
    final idx = _playlists.indexWhere((p) => p.id == playlistId);
    if (idx == -1) return;
    final current = _playlists[idx];
    _playlists[idx] = current.copyWith(
      tracks: current.tracks.where((t) => t.id != trackId).toList(),
    );
    notifyListeners();
    await _savePlaylists();
  }

  Future<void> recordSearch(String query) async {
    final trimmed = query.trim();
    if (trimmed.isEmpty) return;
    _searchHistory.removeWhere((q) => q.toLowerCase() == trimmed.toLowerCase());
    _searchHistory.insert(0, trimmed);
    if (_searchHistory.length > 12) {
      _searchHistory = _searchHistory.sublist(0, 12);
    }
    notifyListeners();
    final snapshot = List<String>.of(_searchHistory);
    await _writePref(
      _kSearchHistoryKey,
      (prefs) => prefs.setStringList(_kSearchHistoryKey, snapshot),
    );
  }

  Future<void> removeSearch(String query) async {
    _searchHistory.remove(query);
    notifyListeners();
    final snapshot = List<String>.of(_searchHistory);
    await _writePref(
      _kSearchHistoryKey,
      (prefs) => prefs.setStringList(_kSearchHistoryKey, snapshot),
    );
  }

  Future<void> setAudioQuality(AudioQualityPreference quality) async {
    if (_audioQuality == quality) return;
    _audioQuality = quality;
    notifyListeners();
    await _writePref(
      _kAudioQualityKey,
      (prefs) => prefs.setString(_kAudioQualityKey, quality.name),
    );
  }

  Future<void> setDarkMode(bool value) async {
    if (darkMode == value) return;
    darkModeNotifier.value = value;
    notifyListeners();
    await _writePref(
      _kDarkModeKey,
      (prefs) => prefs.setBool(_kDarkModeKey, value),
    );
  }

  Future<void> setVolume(double value) {
    _volume = value;
    return _writePref(
      _volumeKey,
      (prefs) => prefs.setDouble(_volumeKey, value),
    );
  }

  Future<void> setRepeatMode(String mode) {
    _repeatMode = mode;
    return _writePref(_repeatKey, (prefs) => prefs.setString(_repeatKey, mode));
  }

  Future<bool> clearListeningHistory() async {
    _recentTracks.clear();
    final clearing = listeningHistory.clear();
    notifyListeners();
    final results = await Future.wait([
      clearing,
      _writePref(_kRecentKey, (prefs) => prefs.remove(_kRecentKey)),
    ]);
    return results.every((ok) => ok);
  }

  List<Track> _decodeTrackList(String? raw) {
    if (raw == null || raw.isEmpty) return <Track>[];
    try {
      final list = jsonDecode(raw) as List<dynamic>;
      final tracks = <Track>[];
      for (final item in list) {
        if (item is! Map<String, dynamic>) continue;
        try {
          tracks.add(Track.fromJson(item));
        } catch (_) {
          // Skip malformed track entries while preserving intact ones.
        }
      }
      return tracks;
    } catch (_) {
      return <Track>[];
    }
  }

  List<LocalPlaylist> _decodePlaylists(String? raw) {
    if (raw == null || raw.isEmpty) return <LocalPlaylist>[];
    try {
      final list = jsonDecode(raw) as List<dynamic>;
      final playlists = <LocalPlaylist>[];
      for (final item in list) {
        if (item is! Map<String, dynamic>) continue;
        try {
          playlists.add(LocalPlaylist.fromJson(item));
        } catch (_) {
          // Skip malformed playlist entries while preserving intact ones.
        }
      }
      return playlists;
    } catch (_) {
      return <LocalPlaylist>[];
    }
  }

  Future<void> _saveTrackList(String key, List<Track> tracks) async {
    final encoded = jsonEncode(tracks.map((t) => t.toJson()).toList());
    await _writePref(key, (prefs) => prefs.setString(key, encoded));
  }

  Future<void> _savePlaylists() async {
    final encoded = jsonEncode(_playlists.map((p) => p.toJson()).toList());
    await _writePref(
      _kPlaylistsKey,
      (prefs) => prefs.setString(_kPlaylistsKey, encoded),
    );
  }

  Future<bool> _writePref(
    String key,
    Future<bool> Function(SharedPreferences prefs) write,
  ) async {
    final prefs = _prefs;
    if (prefs == null) return false;
    var success = false;
    _writes = _writes.then((_) async {
      try {
        success = await write(prefs);
        if (!success) {
          debugPrint('LocalLibraryStore failed to persist "$key".');
        }
      } catch (error) {
        debugPrint('LocalLibraryStore failed to persist "$key": $error');
      }
    });
    await _writes;
    return success;
  }
}
