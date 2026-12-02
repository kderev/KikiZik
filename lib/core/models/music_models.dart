enum SearchFilter {
  all,
  songs,
  albums,
  artists,
  playlists;

  String get label => switch (this) {
    SearchFilter.all => 'Tout',
    SearchFilter.songs => 'Titres',
    SearchFilter.albums => 'Albums',
    SearchFilter.artists => 'Artistes',
    SearchFilter.playlists => 'Playlists',
  };

  /// Official InnerTube music search filter parameters.
  String? get innertubeParams => switch (this) {
    SearchFilter.all => null,
    SearchFilter.songs => 'EgWKAQIIAWoKEAkQBRAKEAMQBA%3D%3D',
    SearchFilter.albums => 'EgWKAQIYAWoKEAkQBRAKEAMQBA%3D%3D',
    SearchFilter.artists => 'EgWKAQIgAWoKEAkQBRAKEAMQBA%3D%3D',
    SearchFilter.playlists => 'Eg-KAQwIABAAGAAgACgBMABqChAEEAMQCRAFEAo%3D',
  };
}

enum AudioQualityPreference {
  high,
  normal;

  String get label => switch (this) {
    AudioQualityPreference.high => 'Haute',
    AudioQualityPreference.normal => 'Standard',
  };
}

class ArtistRef {
  const ArtistRef({this.id, required this.name});

  final String? id;
  final String name;

  Map<String, dynamic> toJson() => {'id': id, 'name': name};

  factory ArtistRef.fromJson(Map<String, dynamic> json) => ArtistRef(
    id: json['id'] as String?,
    name: (json['name'] as String?) ?? 'Artiste inconnu',
  );
}

class AlbumRef {
  const AlbumRef({this.id, required this.name});

  final String? id;
  final String name;

  Map<String, dynamic> toJson() => {'id': id, 'name': name};

  factory AlbumRef.fromJson(Map<String, dynamic> json) => AlbumRef(
    id: json['id'] as String?,
    name: (json['name'] as String?) ?? '',
  );
}

class Track {
  const Track({
    required this.id,
    required this.title,
    required this.artists,
    this.album,
    this.durationSeconds,
    this.thumbnailUrl,
    this.isExplicit = false,
  });

  final String id;
  final String title;
  final List<ArtistRef> artists;
  final AlbumRef? album;
  final int? durationSeconds;
  final String? thumbnailUrl;
  final bool isExplicit;

  String get artistText => artists.isEmpty
      ? 'Artiste inconnu'
      : artists.map((a) => a.name).join(', ');

  String get formattedDuration {
    final total = durationSeconds;
    if (total == null || total <= 0) return '--:--';
    final hours = total ~/ 3600;
    final minutes = (total % 3600) ~/ 60;
    final seconds = total % 60;
    if (hours > 0) {
      return '$hours:${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')}';
    }
    return '$minutes:${seconds.toString().padLeft(2, '0')}';
  }

  Track copyWith({
    String? title,
    List<ArtistRef>? artists,
    AlbumRef? album,
    int? durationSeconds,
    String? thumbnailUrl,
    bool? isExplicit,
  }) => Track(
    id: id,
    title: title ?? this.title,
    artists: artists ?? this.artists,
    album: album ?? this.album,
    durationSeconds: durationSeconds ?? this.durationSeconds,
    thumbnailUrl: thumbnailUrl ?? this.thumbnailUrl,
    isExplicit: isExplicit ?? this.isExplicit,
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'artists': artists.map((a) => a.toJson()).toList(),
    'album': album?.toJson(),
    'durationSeconds': durationSeconds,
    'thumbnailUrl': thumbnailUrl,
    'isExplicit': isExplicit,
  };

  factory Track.fromJson(Map<String, dynamic> json) => Track(
    id: json['id'] as String,
    title: (json['title'] as String?) ?? 'Sans titre',
    artists: (json['artists'] as List<dynamic>? ?? const [])
        .whereType<Map<String, dynamic>>()
        .map(ArtistRef.fromJson)
        .toList(),
    album: json['album'] is Map<String, dynamic>
        ? AlbumRef.fromJson(json['album'] as Map<String, dynamic>)
        : null,
    durationSeconds: json['durationSeconds'] as int?,
    thumbnailUrl: json['thumbnailUrl'] as String?,
    isExplicit: (json['isExplicit'] as bool?) ?? false,
  );

  @override
  bool operator ==(Object other) =>
      identical(this, other) || (other is Track && other.id == id);

  @override
  int get hashCode => id.hashCode;
}

class AlbumSummary {
  const AlbumSummary({
    required this.id,
    required this.title,
    this.subtitle,
    this.year,
    this.thumbnailUrl,
    this.playlistId,
  });

  final String id;
  final String title;
  final String? subtitle;
  final String? year;
  final String? thumbnailUrl;
  final String? playlistId;
}

class ArtistSummary {
  const ArtistSummary({
    required this.id,
    required this.name,
    this.subtitle,
    this.thumbnailUrl,
  });

  final String id;
  final String name;
  final String? subtitle;
  final String? thumbnailUrl;
}

class PlaylistSummary {
  const PlaylistSummary({
    required this.id,
    required this.title,
    this.author,
    this.itemCount,
    this.thumbnailUrl,
  });

  final String id;
  final String title;
  final String? author;
  final String? itemCount;
  final String? thumbnailUrl;
}

sealed class MediaEntry {
  const MediaEntry();
}

class TrackEntry extends MediaEntry {
  const TrackEntry(this.track);
  final Track track;
}

class AlbumEntry extends MediaEntry {
  const AlbumEntry(this.album);
  final AlbumSummary album;
}

class ArtistEntry extends MediaEntry {
  const ArtistEntry(this.artist);
  final ArtistSummary artist;
}

class PlaylistEntry extends MediaEntry {
  const PlaylistEntry(this.playlist);
  final PlaylistSummary playlist;
}

class HomeShelf {
  const HomeShelf({required this.title, required this.items});

  final String title;
  final List<MediaEntry> items;
}

class SearchResults {
  const SearchResults({
    this.tracks = const [],
    this.albums = const [],
    this.artists = const [],
    this.playlists = const [],
  });

  final List<Track> tracks;
  final List<AlbumSummary> albums;
  final List<ArtistSummary> artists;
  final List<PlaylistSummary> playlists;

  bool get isEmpty =>
      tracks.isEmpty && albums.isEmpty && artists.isEmpty && playlists.isEmpty;
}

class CollectionDetail {
  const CollectionDetail({
    required this.id,
    required this.title,
    this.subtitle,
    this.description,
    this.thumbnailUrl,
    required this.tracks,
    required this.isAlbum,
  });

  final String id;
  final String title;
  final String? subtitle;
  final String? description;
  final String? thumbnailUrl;
  final List<Track> tracks;
  final bool isAlbum;
}

class ArtistDetail {
  const ArtistDetail({
    required this.id,
    required this.name,
    this.description,
    this.subscribers,
    this.thumbnailUrl,
    this.topSongs = const [],
    this.albums = const [],
    this.singles = const [],
  });

  final String id;
  final String name;
  final String? description;
  final String? subscribers;
  final String? thumbnailUrl;
  final List<Track> topSongs;
  final List<AlbumSummary> albums;
  final List<AlbumSummary> singles;
}

class AudioStreamInfo {
  const AudioStreamInfo({
    required this.url,
    required this.mimeType,
    required this.codec,
    required this.bitrate,
    required this.itag,
    required this.expiresAt,
    required this.headers,
    required this.sourceClient,
    this.contentLength,
    this.durationMs,
  });

  final String url;
  final String mimeType;
  final String codec;
  final int bitrate;
  final int itag;
  final DateTime expiresAt;
  final Map<String, String> headers;
  final String sourceClient;
  final int? contentLength;
  final int? durationMs;

  bool get isExpired =>
      DateTime.now().isAfter(expiresAt.subtract(const Duration(minutes: 15)));

  String get qualityBadge {
    final kbps = (bitrate / 1000).round();
    final shortCodec = codec.toUpperCase();
    if (kbps > 0) {
      return '$shortCodec $kbps kbps';
    }
    return shortCodec;
  }
}

class LocalPlaylist {
  const LocalPlaylist({
    required this.id,
    required this.name,
    required this.tracks,
    required this.createdAt,
  });

  final String id;
  final String name;
  final List<Track> tracks;
  final DateTime createdAt;

  LocalPlaylist copyWith({String? name, List<Track>? tracks}) => LocalPlaylist(
    id: id,
    name: name ?? this.name,
    tracks: tracks ?? this.tracks,
    createdAt: createdAt,
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'tracks': tracks.map((t) => t.toJson()).toList(),
    'createdAt': createdAt.toIso8601String(),
  };

  factory LocalPlaylist.fromJson(Map<String, dynamic> json) => LocalPlaylist(
    id: json['id'] as String,
    name: (json['name'] as String?) ?? 'Playlist',
    tracks: (json['tracks'] as List<dynamic>? ?? const [])
        .whereType<Map<String, dynamic>>()
        .map(Track.fromJson)
        .toList(),
    createdAt:
        DateTime.tryParse((json['createdAt'] as String?) ?? '') ??
        DateTime.now(),
  );
}
