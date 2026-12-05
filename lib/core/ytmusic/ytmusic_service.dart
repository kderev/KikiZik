import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/music_models.dart';
import 'innertube_client.dart';
import 'sabr_audio_proxy.dart';
import 'ytmusic_parsers.dart';

/// Main YouTube Music domain service for KikiZik.
/// Uses our clean-room InnerTube transport + VISIONOS direct/SABR/HLS audio resolver.
class YtMusicService {
  YtMusicService({
    InnerTubeClient? client,
    SabrAudioProxy? sabrProxy,
    http.Client? probeClient,
  }) : _client = client ?? InnerTubeClient(),
       _sabrProxy = sabrProxy ?? SabrAudioProxy(),
       _probeHttp = probeClient ?? http.Client();

  final InnerTubeClient _client;
  final SabrAudioProxy _sabrProxy;
  final http.Client _probeHttp;
  final Map<String, AudioStreamInfo> _streamCache = <String, AudioStreamInfo>{};

  Future<List<HomeShelf>> fetchHome() async {
    await _client.ensureVisitorData();
    final json = await _client.post(
      'browse',
      profile: InnerTubeProfiles.webRemix,
      body: const <String, dynamic>{'browseId': 'FEmusic_home'},
    );
    return YtMusicParsers.parseHomeShelves(json);
  }

  Future<List<String>> fetchSuggestions(String query) async {
    final trimmed = query.trim();
    if (trimmed.isEmpty) return const [];
    final json = await _client.post(
      'music/get_search_suggestions',
      profile: InnerTubeProfiles.webRemix,
      body: <String, dynamic>{'input': trimmed},
    );
    return YtMusicParsers.parseSearchSuggestions(json);
  }

  Future<SearchResults> search(
    String query, {
    SearchFilter filter = SearchFilter.all,
  }) async {
    final trimmed = query.trim();
    if (trimmed.isEmpty) return const SearchResults();
    await _client.ensureVisitorData();
    final params = filter.innertubeParams;
    final json = await _client.post(
      'search',
      profile: InnerTubeProfiles.webRemix,
      body: <String, dynamic>{
        'query': trimmed,
        'params': ?params,
      },
    );
    return YtMusicParsers.parseSearchResults(json);
  }

  Future<CollectionDetail> fetchCollection(String browseId) async {
    await _client.ensureVisitorData();
    final normalizedId =
        (!browseId.startsWith('MPRE') &&
            !browseId.startsWith('VL') &&
            (browseId.startsWith('PL') ||
                browseId.startsWith('OLAK') ||
                browseId.startsWith('RDCLAK')))
        ? 'VL$browseId'
        : browseId;
    final json = await _client.post(
      'browse',
      profile: InnerTubeProfiles.webRemix,
      body: <String, dynamic>{'browseId': normalizedId},
    );
    return YtMusicParsers.parseCollectionDetail(normalizedId, json);
  }

  Future<ArtistDetail> fetchArtist(String browseId) async {
    await _client.ensureVisitorData();
    final json = await _client.post(
      'browse',
      profile: InnerTubeProfiles.webRemix,
      body: <String, dynamic>{'browseId': browseId},
    );
    return YtMusicParsers.parseArtistDetail(browseId, json);
  }

  Future<List<Track>> fetchRadio(String videoId, {String? playlistId}) async {
    await _client.ensureVisitorData();
    final json = await _client.post(
      'next',
      profile: InnerTubeProfiles.webRemix,
      body: <String, dynamic>{
        'videoId': videoId,
        'playlistId': playlistId ?? 'RDAMVM$videoId',
        'isAudioOnly': true,
      },
    );
    return YtMusicParsers.parseRadioQueue(json);
  }

  /// Resolves a playable full-track audio stream using a clean 3-tier chain:
  /// 1. VISIONOS direct adaptive audio (Opus itag 251 / AAC itag 140) verified HTTP 200
  /// 2. VISIONOS clean-room SABR/UMP local loopback proxy (handles SABR-only / 403 tracks)
  /// 3. VISIONOS HLS manifest / ANDROID_VR / IOS fallbacks
  Future<AudioStreamInfo> resolveAudioStream(
    String videoId, {
    AudioQualityPreference quality = AudioQualityPreference.high,
    bool forceRefresh = false,
  }) async {
    final cacheKey = '${videoId}_${quality.name}';
    if (!forceRefresh) {
      final cached = _streamCache[cacheKey];
      if (cached != null && !cached.isExpired) {
        return cached;
      }
    }

    await _client.ensureVisitorData();

    final profiles = <InnerTubeClientProfile>[
      InnerTubeProfiles.visionOs,
      InnerTubeProfiles.androidVr,
      InnerTubeProfiles.ios,
    ];

    final errors = <String>[];
    for (final profile in profiles) {
      try {
        final response = await _client.post(
          'player',
          profile: profile,
          body: <String, dynamic>{
            'videoId': videoId,
            'contentCheckOk': true,
            'racyCheckOk': true,
          },
        );

        final status =
            YtMusicParsers.getPath(response, ['playabilityStatus', 'status'])
                as String?;
        if (status != 'OK') {
          final reason =
              YtMusicParsers.getPath(response, ['playabilityStatus', 'reason'])
                  as String? ??
              status ??
              'Inconnu';
          errors.add('${profile.clientName}: $reason');
          continue;
        }

        final stream = await _selectBestAudioStream(
          response,
          profile: profile,
          quality: quality,
        );
        if (stream != null) {
          _cacheStream(cacheKey, stream);
          return stream;
        }
        errors.add('${profile.clientName}: aucun flux audio lisible');
      } catch (e) {
        errors.add('${profile.clientName}: $e');
      }
    }

    throw InnerTubeException(
      'Impossible de resoudre le flux audio pour $videoId (${errors.join(" | ")})',
    );
  }

  Future<AudioStreamInfo?> _selectBestAudioStream(
    Map<String, dynamic> playerJson, {
    required InnerTubeClientProfile profile,
    required AudioQualityPreference quality,
  }) async {
    final streamingData =
        playerJson['streamingData'] as Map<String, dynamic>?;
    if (streamingData == null) return null;

    final expiresInSec =
        int.tryParse('${streamingData['expiresInSeconds'] ?? ''}') ?? 21600;
    final expiresAt = DateTime.now().add(Duration(seconds: expiresInSec));

    final adaptive = YtMusicParsers.asMapList(streamingData['adaptiveFormats']);
    final audioFormats = <Map<String, dynamic>>[];

    for (final fmt in adaptive) {
      final mime = (fmt['mimeType'] as String?) ?? '';
      if (!mime.startsWith('audio/')) continue;
      audioFormats.add(fmt);
    }

    audioFormats.sort((a, b) {
      final scoreA = _formatScore(a, quality);
      final scoreB = _formatScore(b, quality);
      return scoreB.compareTo(scoreA);
    });

    // Tier 1: Direct audio URL verified playable (HTTP 200 on plain GET)
    for (final chosen in audioFormats.take(2)) {
      final url = chosen['url'] as String?;
      if (url == null || url.isEmpty) continue;
      final headers = <String, String>{'User-Agent': profile.userAgent};
      final playable = await _isDirectUrlPlayable(url, headers);
      if (playable) {
        final mime = (chosen['mimeType'] as String?) ?? 'audio/webm';
        final bitrate =
            (chosen['averageBitrate'] as int?) ?? (chosen['bitrate'] as int?) ?? 0;
        final itag = (chosen['itag'] as int?) ?? 0;
        final contentLength = int.tryParse('${chosen['contentLength'] ?? ''}');
        final durationMs = int.tryParse('${chosen['approxDurationMs'] ?? ''}');
        return AudioStreamInfo(
          url: url,
          mimeType: mime,
          codec: _extractCodecLabel(mime),
          bitrate: bitrate,
          itag: itag,
          expiresAt: expiresAt,
          headers: headers,
          sourceClient: profile.clientName,
          contentLength: contentLength,
          durationMs: durationMs,
        );
      }
    }

    // Tier 2: Clean-room SABR/UMP streaming via local loopback proxy
    final sabrUrl = streamingData['serverAbrStreamingUrl'] as String?;
    final ustreamerB64 =
        YtMusicParsers.getPath(playerJson, [
              'playerConfig',
              'mediaCommonConfig',
              'mediaUstreamerRequestConfig',
              'videoPlaybackUstreamerConfig',
            ])
            as String?;
    if (sabrUrl != null &&
        sabrUrl.isNotEmpty &&
        ustreamerB64 != null &&
        ustreamerB64.isNotEmpty &&
        audioFormats.isNotEmpty) {
      final chosen = audioFormats.first;
      final itag = chosen['itag'] as int?;
      final lmt = int.tryParse('${chosen['lastModified'] ?? ''}');
      if (itag != null && lmt != null) {
        final mime = (chosen['mimeType'] as String?) ?? 'audio/webm';
        final bitrate =
            (chosen['averageBitrate'] as int?) ?? (chosen['bitrate'] as int?) ?? 0;
        final contentLength = int.tryParse('${chosen['contentLength'] ?? ''}');
        final durationMs = int.tryParse('${chosen['approxDurationMs'] ?? ''}');
        final localUrl = await _sabrProxy.registerStream(
          SabrStreamDescriptor(
            serverAbrStreamingUrl: sabrUrl,
            ustreamerConfig: base64Decode(ustreamerB64),
            itag: itag,
            lastModified: lmt,
            mimeType: mime,
            profile: profile,
            xtags: chosen['xtags'] as String?,
            contentLength: contentLength,
          ),
        );
        return AudioStreamInfo(
          url: localUrl,
          mimeType: mime,
          codec: '${_extractCodecLabel(mime)} SABR',
          bitrate: bitrate,
          itag: itag,
          expiresAt: expiresAt,
          headers: const <String, String>{},
          sourceClient: '${profile.clientName}_SABR',
          contentLength: contentLength,
          durationMs: durationMs,
        );
      }
    }

    // Tier 3: HLS manifest fallback
    final hlsUrl = streamingData['hlsManifestUrl'] as String?;
    if (hlsUrl != null && hlsUrl.isNotEmpty) {
      final headers = <String, String>{'User-Agent': profile.userAgent};
      if (await _isDirectUrlPlayable(hlsUrl, headers)) {
        return AudioStreamInfo(
          url: hlsUrl,
          mimeType: 'application/x-mpegURL',
          codec: 'HLS',
          bitrate: 128000,
          itag: 0,
          expiresAt: expiresAt,
          headers: headers,
          sourceClient: '${profile.clientName}_HLS',
        );
      }
    }

    return null;
  }

  Future<bool> _isDirectUrlPlayable(
    String url,
    Map<String, String> headers,
  ) async {
    try {
      final req = http.Request('GET', Uri.parse(url))..headers.addAll(headers);
      final resp = await _probeHttp
          .send(req)
          .timeout(const Duration(seconds: 6));
      final ok = resp.statusCode == 200 || resp.statusCode == 206;
      // Close immediately without downloading the body.
      final sub = resp.stream.listen((_) {});
      await sub.cancel();
      return ok;
    } catch (_) {
      return false;
    }
  }

  int _formatScore(
    Map<String, dynamic> format,
    AudioQualityPreference quality,
  ) {
    final mime = ((format['mimeType'] as String?) ?? '').toLowerCase();
    final bitrate =
        (format['averageBitrate'] as int?) ?? (format['bitrate'] as int?) ?? 0;
    final isOpus = mime.contains('opus');
    final isM4a = mime.contains('mp4a');
    final isDrc = format['isDrc'] == true;

    final audioTrack = format['audioTrack'] as Map<String, dynamic>?;
    final isDefaultTrack =
        audioTrack == null || (audioTrack['audioIsDefault'] as bool?) == true;
    final trackBonus = (isDefaultTrack ? 500000 : 0) - (isDrc ? 100000 : 0);

    if (quality == AudioQualityPreference.normal) {
      final distance = (bitrate - 128000).abs();
      return trackBonus + (isOpus ? 25000 : (isM4a ? 15000 : 0)) - distance;
    }

    final codecBonus = isOpus ? 40000 : (isM4a ? 20000 : 0);
    return trackBonus + bitrate + codecBonus;
  }

  String _extractCodecLabel(String mimeType) {
    final lower = mimeType.toLowerCase();
    if (lower.contains('opus')) return 'OPUS';
    if (lower.contains('mp4a')) return 'AAC';
    if (lower.contains('flac')) return 'FLAC';
    if (lower.contains('webm')) return 'WEBM';
    return 'AUDIO';
  }

  static const _maxStreamCacheEntries = 100;

  void _cacheStream(String key, AudioStreamInfo stream) {
    _streamCache.removeWhere((_, value) => value.isExpired);
    _streamCache.remove(key);
    _streamCache[key] = stream;
    while (_streamCache.length > _maxStreamCacheEntries) {
      _streamCache.remove(_streamCache.keys.first);
    }
  }

  void dispose() {
    _sabrProxy.dispose();
    _probeHttp.close();
    _client.dispose();
  }
}
