import '../models/music_models.dart';

/// Defensive JSON parsing utilities for YouTube Music InnerTube payloads.
class YtMusicParsers {
  static final _yearPattern = RegExp(r'^\d{4}$');
  static final _durationPattern = RegExp(r'^(\d+):(\d{2})(?::(\d{2}))?$');
  static dynamic getPath(dynamic root, List<Object> path) {
    dynamic current = root;
    for (final segment in path) {
      if (current is Map<String, dynamic> && segment is String) {
        current = current[segment];
      } else if (current is List && segment is int) {
        if (segment < 0 || segment >= current.length) return null;
        current = current[segment];
      } else {
        return null;
      }
      if (current == null) return null;
    }
    return current;
  }

  static List<Map<String, dynamic>> asMapList(dynamic value) {
    if (value is! List) return const [];
    return value.whereType<Map<String, dynamic>>().toList();
  }

  static String runsText(dynamic node) {
    if (node is String) return node.trim();
    if (node is! Map<String, dynamic>) return '';
    final simple = node['simpleText'];
    if (simple is String) return simple.trim();
    final runs = node['runs'];
    if (runs is List) {
      return runs
          .whereType<Map<String, dynamic>>()
          .map((r) => (r['text'] as String?) ?? '')
          .join()
          .trim();
    }
    return '';
  }

  static String? bestThumbnailUrl(
    dynamic thumbnailContainer, {
    int targetSize = 544,
  }) {
    final thumbnails = asMapList(
      getPath(thumbnailContainer, [
            'musicThumbnailRenderer',
            'thumbnail',
            'thumbnails',
          ]) ??
          getPath(thumbnailContainer, [
            'croppedSquareThumbnailRenderer',
            'thumbnail',
            'thumbnails',
          ]) ??
          getPath(thumbnailContainer, ['thumbnail', 'thumbnails']) ??
          getPath(thumbnailContainer, ['thumbnails']),
    );
    if (thumbnails.isEmpty) return null;
    final rawUrl = thumbnails.last['url'] as String?;
    if (rawUrl == null || rawUrl.isEmpty) return null;
    return upgradeArtworkUrl(rawUrl, targetSize: targetSize);
  }

  static String upgradeArtworkUrl(String url, {int targetSize = 544}) {
    var normalized = url.startsWith('//') ? 'https:$url' : url;
    if (normalized.contains('lh3.googleusercontent.com') ||
        normalized.contains('yt3.googleusercontent.com') ||
        normalized.contains('yt3.ggpht.com')) {
      final eqIndex = normalized.lastIndexOf('=');
      if (eqIndex != -1) {
        normalized =
            '${normalized.substring(0, eqIndex)}=w$targetSize-h$targetSize-l90-rj';
      }
    }
    return normalized;
  }

  static int? parseDurationSeconds(String? text) {
    if (text == null) return null;
    final trimmed = text.trim();
    final match = _durationPattern.firstMatch(trimmed);
    if (match == null) return null;
    if (match.group(3) != null) {
      final h = int.tryParse(match.group(1)!) ?? 0;
      final m = int.tryParse(match.group(2)!) ?? 0;
      final s = int.tryParse(match.group(3)!) ?? 0;
      return h * 3600 + m * 60 + s;
    }
    final m = int.tryParse(match.group(1)!) ?? 0;
    final s = int.tryParse(match.group(2)!) ?? 0;
    return m * 60 + s;
  }

  static bool _isExplicit(Map<String, dynamic> renderer) {
    final badges = asMapList(renderer['badges']);
    for (final badge in badges) {
      final iconType = getPath(badge, [
        'musicInlineBadgeRenderer',
        'icon',
        'iconType',
      ]) as String?;
      if (iconType == 'MUSIC_EXPLICIT_BADGE') return true;
    }
    return false;
  }

  static List<HomeShelf> parseHomeShelves(Map<String, dynamic> json) {
    final sectionList = asMapList(
      getPath(json, [
        'contents',
        'singleColumnBrowseResultsRenderer',
        'tabs',
        0,
        'tabRenderer',
        'content',
        'sectionListRenderer',
        'contents',
      ]),
    );

    final shelves = <HomeShelf>[];
    for (final section in sectionList) {
      final carousel =
          section['musicCarouselShelfRenderer'] as Map<String, dynamic>?;
      if (carousel != null) {
        final title = runsText(
          getPath(carousel, [
            'header',
            'musicCarouselShelfBasicHeaderRenderer',
            'title',
          ]),
        );
        final items = <MediaEntry>[];
        for (final rawItem in asMapList(carousel['contents'])) {
          final parsed = parseMediaEntry(rawItem);
          if (parsed != null) items.add(parsed);
        }
        if (items.isNotEmpty) {
          shelves.add(
            HomeShelf(
              title: title.isEmpty ? 'Recommandations' : title,
              items: items,
            ),
          );
        }
        continue;
      }

      final shelf = section['musicShelfRenderer'] as Map<String, dynamic>?;
      if (shelf != null) {
        final title = runsText(shelf['title']);
        final items = <MediaEntry>[];
        for (final rawItem in asMapList(shelf['contents'])) {
          final parsed = parseMediaEntry(rawItem);
          if (parsed != null) items.add(parsed);
        }
        if (items.isNotEmpty) {
          shelves.add(
            HomeShelf(title: title.isEmpty ? 'Selection' : title, items: items),
          );
        }
      }
    }
    return shelves;
  }

  static List<String> parseSearchSuggestions(Map<String, dynamic> json) {
    final contents = asMapList(json['contents']);
    final suggestions = <String>[];
    for (final section in contents) {
      final list = asMapList(
        getPath(section, ['searchSuggestionsSectionRenderer', 'contents']),
      );
      for (final item in list) {
        final query = getPath(item, [
          'searchSuggestionRenderer',
          'navigationEndpoint',
          'searchEndpoint',
          'query',
        ]);
        if (query is String && query.trim().isNotEmpty) {
          suggestions.add(query.trim());
        } else {
          final text = runsText(
            getPath(item, ['searchSuggestionRenderer', 'suggestion']),
          );
          if (text.isNotEmpty) suggestions.add(text);
        }
      }
    }
    return suggestions.toSet().toList();
  }

  static SearchResults parseSearchResults(Map<String, dynamic> json) {
    final tracks = <Track>[];
    final albums = <AlbumSummary>[];
    final artists = <ArtistSummary>[];
    final playlists = <PlaylistSummary>[];
    final seenTrackIds = <String>{};
    final seenAlbumIds = <String>{};
    final seenArtistIds = <String>{};
    final seenPlaylistIds = <String>{};

    final sectionList = asMapList(
      getPath(json, [
        'contents',
        'tabbedSearchResultsRenderer',
        'tabs',
        0,
        'tabRenderer',
        'content',
        'sectionListRenderer',
        'contents',
      ]),
    );

    void collectEntry(MediaEntry? entry) {
      if (entry == null) return;
      switch (entry) {
        case TrackEntry(:final track):
          if (seenTrackIds.add(track.id)) tracks.add(track);
        case AlbumEntry(:final album):
          if (seenAlbumIds.add(album.id)) albums.add(album);
        case ArtistEntry(:final artist):
          if (seenArtistIds.add(artist.id)) artists.add(artist);
        case PlaylistEntry(:final playlist):
          if (seenPlaylistIds.add(playlist.id)) playlists.add(playlist);
      }
    }

    for (final section in sectionList) {
      // Top result card shelf
      final cardShelf =
          section['musicCardShelfRenderer'] as Map<String, dynamic>?;
      if (cardShelf != null) {
        collectEntry(_parseCardShelfTopResult(cardShelf));
        for (final item in asMapList(cardShelf['contents'])) {
          collectEntry(parseMediaEntry(item));
        }
      }

      // Standard search result shelf
      final shelf = section['musicShelfRenderer'] as Map<String, dynamic>?;
      if (shelf != null) {
        for (final item in asMapList(shelf['contents'])) {
          collectEntry(parseMediaEntry(item));
        }
      }

      // Item section wrapper (used heavily in YouTube Music Search All responses)
      final itemSection =
          section['itemSectionRenderer'] as Map<String, dynamic>?;
      if (itemSection != null) {
        for (final item in asMapList(itemSection['contents'])) {
          collectEntry(parseMediaEntry(item));
          final nestedShelf =
              item['musicShelfRenderer'] as Map<String, dynamic>?;
          if (nestedShelf != null) {
            for (final sub in asMapList(nestedShelf['contents'])) {
              collectEntry(parseMediaEntry(sub));
            }
          }
        }
      }
    }

    return SearchResults(
      tracks: tracks,
      albums: albums,
      artists: artists,
      playlists: playlists,
    );
  }

  static MediaEntry? _parseCardShelfTopResult(Map<String, dynamic> cardShelf) {
    final title = runsText(cardShelf['title']);
    if (title.isEmpty) return null;

    final subtitle = runsText(cardShelf['subtitle']);
    final thumb = bestThumbnailUrl(cardShelf['thumbnail']);
    final onTap = cardShelf['onTap'] as Map<String, dynamic>?;
    final watchVideoId =
        getPath(onTap, ['watchEndpoint', 'videoId']) as String? ??
        getPath(cardShelf, [
          'title',
          'runs',
          0,
          'navigationEndpoint',
          'watchEndpoint',
          'videoId',
        ]) as String?;

    if (watchVideoId != null && watchVideoId.isNotEmpty) {
      final runs = asMapList(getPath(cardShelf, ['subtitle', 'runs']));
      final extracted = _extractMetadataFromRuns(runs);
      return TrackEntry(
        Track(
          id: watchVideoId,
          title: title,
          artists: extracted.artists.isNotEmpty
              ? extracted.artists
              : [
                  ArtistRef(
                    name: subtitle.isNotEmpty ? subtitle : 'YouTube Music',
                  ),
                ],
          album: extracted.album,
          durationSeconds: extracted.durationSeconds,
          thumbnailUrl: thumb,
        ),
      );
    }

    final browseEndpoint =
        getPath(onTap, ['browseEndpoint']) as Map<String, dynamic>? ??
        getPath(cardShelf, [
          'title',
          'runs',
          0,
          'navigationEndpoint',
          'browseEndpoint',
        ]) as Map<String, dynamic>?;
    final browseId = browseEndpoint?['browseId'] as String?;
    final pageType = getPath(browseEndpoint, [
      'browseEndpointContextSupportedConfigs',
      'browseEndpointContextMusicConfig',
      'pageType',
    ]) as String?;

    if (browseId == null || browseId.isEmpty) return null;
    if (pageType == 'MUSIC_PAGE_TYPE_ARTIST' || browseId.startsWith('UC')) {
      return ArtistEntry(
        ArtistSummary(
          id: browseId,
          name: title,
          subtitle: subtitle,
          thumbnailUrl: thumb,
        ),
      );
    }
    if (pageType == 'MUSIC_PAGE_TYPE_ALBUM' || browseId.startsWith('MPRE')) {
      return AlbumEntry(
        AlbumSummary(
          id: browseId,
          title: title,
          subtitle: subtitle,
          thumbnailUrl: thumb,
        ),
      );
    }
    return PlaylistEntry(
      PlaylistSummary(
        id: browseId,
        title: title,
        author: subtitle,
        thumbnailUrl: thumb,
      ),
    );
  }

  static MediaEntry? parseMediaEntry(
    Map<String, dynamic> container, {
    AlbumRef? fallbackAlbum,
    List<ArtistRef>? fallbackArtists,
    String? fallbackThumbnail,
  }) {
    final listItem =
        container['musicResponsiveListItemRenderer'] as Map<String, dynamic>?;
    if (listItem != null) {
      return _parseResponsiveListItem(
        listItem,
        fallbackAlbum: fallbackAlbum,
        fallbackArtists: fallbackArtists,
        fallbackThumbnail: fallbackThumbnail,
      );
    }

    final twoRow =
        container['musicTwoRowItemRenderer'] as Map<String, dynamic>?;
    if (twoRow != null) {
      return _parseTwoRowItem(twoRow);
    }

    return null;
  }

  static MediaEntry? _parseResponsiveListItem(
    Map<String, dynamic> item, {
    AlbumRef? fallbackAlbum,
    List<ArtistRef>? fallbackArtists,
    String? fallbackThumbnail,
  }) {
    final flexColumns = asMapList(item['flexColumns']);
    if (flexColumns.isEmpty) return null;

    final titleRuns = asMapList(
      getPath(flexColumns[0], [
        'musicResponsiveListItemFlexColumnRenderer',
        'text',
        'runs',
      ]),
    );
    final title = titleRuns
        .map((r) => (r['text'] as String?) ?? '')
        .join()
        .trim();
    if (title.isEmpty) return null;

    final secondaryRuns = flexColumns.length > 1
        ? asMapList(
            getPath(flexColumns[1], [
              'musicResponsiveListItemFlexColumnRenderer',
              'text',
              'runs',
            ]),
          )
        : const <Map<String, dynamic>>[];

    final thirdRuns = flexColumns.length > 2
        ? asMapList(
            getPath(flexColumns[2], [
              'musicResponsiveListItemFlexColumnRenderer',
              'text',
              'runs',
            ]),
          )
        : const <Map<String, dynamic>>[];

    final fixedColumns = asMapList(item['fixedColumns']);
    final fixedText = fixedColumns.isNotEmpty
        ? runsText(
            getPath(fixedColumns[0], [
              'musicResponsiveListItemFixedColumnRenderer',
              'text',
            ]),
          )
        : null;

    final thumb = bestThumbnailUrl(item['thumbnail']) ?? fallbackThumbnail;

    final videoId =
        getPath(item, ['playlistItemData', 'videoId']) as String? ??
        getPath(item, [
          'overlay',
          'musicItemThumbnailOverlayRenderer',
          'content',
          'musicPlayButtonRenderer',
          'playNavigationEndpoint',
          'watchEndpoint',
          'videoId',
        ]) as String? ??
        (titleRuns.isNotEmpty
            ? getPath(titleRuns[0], [
                'navigationEndpoint',
                'watchEndpoint',
                'videoId',
              ]) as String?
            : null);

    if (videoId != null && videoId.isNotEmpty) {
      final meta = _extractMetadataFromRuns([...secondaryRuns, ...thirdRuns]);
      final duration = parseDurationSeconds(fixedText) ?? meta.durationSeconds;
      final artists = meta.artists.isNotEmpty
          ? meta.artists
          : (fallbackArtists ?? const <ArtistRef>[]);
      return TrackEntry(
        Track(
          id: videoId,
          title: title,
          artists: artists,
          album: meta.album ?? fallbackAlbum,
          durationSeconds: duration,
          thumbnailUrl: thumb,
          isExplicit: _isExplicit(item),
        ),
      );
    }

    final navEndpoint = getPath(item, [
      'navigationEndpoint',
      'browseEndpoint',
    ]) as Map<String, dynamic>?;
    final browseId = navEndpoint?['browseId'] as String?;
    final pageType = getPath(navEndpoint, [
      'browseEndpointContextSupportedConfigs',
      'browseEndpointContextMusicConfig',
      'pageType',
    ]) as String?;
    final subtitle = secondaryRuns
        .map((r) => (r['text'] as String?) ?? '')
        .join()
        .trim();

    if (browseId == null || browseId.isEmpty) return null;

    if (pageType == 'MUSIC_PAGE_TYPE_ARTIST' || browseId.startsWith('UC')) {
      return ArtistEntry(
        ArtistSummary(
          id: browseId,
          name: title,
          subtitle: subtitle,
          thumbnailUrl: thumb,
        ),
      );
    }
    if (pageType == 'MUSIC_PAGE_TYPE_ALBUM' || browseId.startsWith('MPRE')) {
      return AlbumEntry(
        AlbumSummary(
          id: browseId,
          title: title,
          subtitle: subtitle,
          thumbnailUrl: thumb,
        ),
      );
    }
    if (pageType == 'MUSIC_PAGE_TYPE_PLAYLIST' ||
        browseId.startsWith('VL') ||
        browseId.startsWith('PL') ||
        browseId.startsWith('RDCLAK')) {
      return PlaylistEntry(
        PlaylistSummary(
          id: browseId,
          title: title,
          author: subtitle,
          thumbnailUrl: thumb,
        ),
      );
    }
    return null;
  }

  static MediaEntry? _parseTwoRowItem(Map<String, dynamic> item) {
    final title = runsText(item['title']);
    if (title.isEmpty) return null;
    final subtitleRuns = asMapList(getPath(item, ['subtitle', 'runs']));
    final subtitle = subtitleRuns
        .map((r) => (r['text'] as String?) ?? '')
        .join()
        .trim();
    final thumb = bestThumbnailUrl(item['thumbnailRenderer']);

    final nav = item['navigationEndpoint'] as Map<String, dynamic>?;
    final videoId = getPath(nav, ['watchEndpoint', 'videoId']) as String?;
    if (videoId != null && videoId.isNotEmpty) {
      final meta = _extractMetadataFromRuns(subtitleRuns);
      return TrackEntry(
        Track(
          id: videoId,
          title: title,
          artists: meta.artists.isNotEmpty
              ? meta.artists
              : [
                  ArtistRef(
                    name: subtitle.isNotEmpty ? subtitle : 'YouTube Music',
                  ),
                ],
          album: meta.album,
          durationSeconds: meta.durationSeconds,
          thumbnailUrl: thumb,
        ),
      );
    }

    final browseEndpoint =
        getPath(nav, ['browseEndpoint']) as Map<String, dynamic>?;
    final browseId = browseEndpoint?['browseId'] as String?;
    final pageType = getPath(browseEndpoint, [
      'browseEndpointContextSupportedConfigs',
      'browseEndpointContextMusicConfig',
      'pageType',
    ]) as String?;

    if (browseId == null || browseId.isEmpty) return null;

    if (pageType == 'MUSIC_PAGE_TYPE_ARTIST' || browseId.startsWith('UC')) {
      return ArtistEntry(
        ArtistSummary(
          id: browseId,
          name: title,
          subtitle: subtitle,
          thumbnailUrl: thumb,
        ),
      );
    }
    if (pageType == 'MUSIC_PAGE_TYPE_ALBUM' || browseId.startsWith('MPRE')) {
      return AlbumEntry(
        AlbumSummary(
          id: browseId,
          title: title,
          subtitle: subtitle,
          thumbnailUrl: thumb,
          playlistId: getPath(item, [
            'thumbnailOverlay',
            'musicItemThumbnailOverlayRenderer',
            'content',
            'musicPlayButtonRenderer',
            'playNavigationEndpoint',
            'watchPlaylistEndpoint',
            'playlistId',
          ]) as String?,
        ),
      );
    }
    return PlaylistEntry(
      PlaylistSummary(
        id: browseId,
        title: title,
        author: subtitle,
        thumbnailUrl: thumb,
      ),
    );
  }

  static Iterable<Map<String, dynamic>> collectionShelves(
    Map<String, dynamic> json,
  ) sync* {
    final twoCol = getPath(json, [
      'contents',
      'twoColumnBrowseResultsRenderer',
    ]);
    final secondaryContents = asMapList(
      getPath(twoCol, [
            'secondaryContents',
            'sectionListRenderer',
            'contents',
          ]) ??
          getPath(json, [
            'contents',
            'singleColumnBrowseResultsRenderer',
            'tabs',
            0,
            'tabRenderer',
            'content',
            'sectionListRenderer',
            'contents',
          ]),
    );

    for (final section in secondaryContents) {
      final shelf =
          section['musicShelfRenderer'] as Map<String, dynamic>? ??
          section['musicPlaylistShelfRenderer'] as Map<String, dynamic>?;
      if (shelf == null) continue;
      yield shelf;
    }
  }

  static String? continuation(Map<String, dynamic> shelf) {
    final items = asMapList(shelf['contents']);
    final value =
        getPath(shelf, [
          'continuations',
          0,
          'nextContinuationData',
          'continuation',
        ]) ??
        getPath(items.lastOrNull, [
          'continuationItemRenderer',
          'continuationEndpoint',
          'continuationCommand',
          'token',
        ]);
    return value is String && value.isNotEmpty ? value : null;
  }

  static Map<String, dynamic>? continuationShelf(Map<String, dynamic> json) {
    for (final key in [
      'musicPlaylistShelfContinuation',
      'musicShelfContinuation',
    ]) {
      final shelf = getPath(json, ['continuationContents', key]);
      if (shelf is Map<String, dynamic>) return shelf;
    }
    for (final action in asMapList(json['onResponseReceivedActions'])) {
      final items = getPath(action, [
        'appendContinuationItemsAction',
        'continuationItems',
      ]);
      if (items is List) return {'contents': items};
    }
    return null;
  }

  static CollectionDetail parseCollectionDetail(
    String browseId,
    Map<String, dynamic> json,
  ) {
    final isAlbum = browseId.startsWith('MPRE');
    String title = isAlbum ? 'Album' : 'Playlist';
    String? subtitle;
    String? description;
    String? thumbnailUrl;
    final headerArtists = <ArtistRef>[];

    // Two-column layout (standard WEB_REMIX since 2024+)
    final twoCol = getPath(json, [
      'contents',
      'twoColumnBrowseResultsRenderer',
    ]) as Map<String, dynamic>?;
    if (twoCol != null) {
      final headerSection = asMapList(
        getPath(twoCol, [
          'tabs',
          0,
          'tabRenderer',
          'content',
          'sectionListRenderer',
          'contents',
        ]),
      );
      for (final item in headerSection) {
        final respHeader =
            item['musicResponsiveHeaderRenderer'] as Map<String, dynamic>?;
        final editableHeader = getPath(item, [
          'musicEditablePlaylistDetailHeaderRenderer',
          'header',
          'musicResponsiveHeaderRenderer',
        ]) as Map<String, dynamic>?;
        final h = respHeader ?? editableHeader;
        if (h != null) {
          final parsedTitle = runsText(h['title']);
          if (parsedTitle.isNotEmpty) title = parsedTitle;
          final primarySub = runsText(h['subtitle']);
          final secondSub = runsText(h['secondSubtitle']);
          final combinedSub = secondSub.isNotEmpty
              ? (primarySub.isEmpty ? secondSub : '$primarySub • $secondSub')
              : primarySub;
          if (combinedSub.isNotEmpty) subtitle = combinedSub;
          final descText = runsText(
            getPath(h, [
              'description',
              'musicDescriptionShelfRenderer',
              'description',
            ]),
          );
          if (descText.isNotEmpty) description = descText;
          thumbnailUrl = bestThumbnailUrl(h['thumbnail']);

          final straplineRuns = asMapList(
            getPath(h, ['straplineTextOne', 'runs']),
          );
          for (final run in straplineRuns) {
            final name = (run['text'] as String?)?.trim() ?? '';
            if (name.isEmpty || name == '•' || name == ',' || name == '&') {
              continue;
            }
            final artistId = getPath(run, [
              'navigationEndpoint',
              'browseEndpoint',
              'browseId',
            ]) as String?;
            headerArtists.add(ArtistRef(id: artistId, name: name));
          }
        }
      }
    }

    // Fallback single-column header
    final detailHeader = getPath(json, [
      'header',
      'musicDetailHeaderRenderer',
    ]) as Map<String, dynamic>?;
    if (detailHeader != null) {
      final parsedTitle = runsText(detailHeader['title']);
      if (parsedTitle.isNotEmpty) title = parsedTitle;
      final detailSubtitle = runsText(detailHeader['subtitle']);
      if (detailSubtitle.isNotEmpty) subtitle ??= detailSubtitle;
      final detailDescription = runsText(detailHeader['description']);
      if (detailDescription.isNotEmpty) description ??= detailDescription;
      thumbnailUrl ??= bestThumbnailUrl(detailHeader['thumbnail']);
    }

    final fallbackAlbum = isAlbum ? AlbumRef(id: browseId, name: title) : null;
    final tracks = <Track>[];
    final seenIds = <String>{};

    for (final shelf in collectionShelves(json)) {
      for (final rawItem in asMapList(shelf['contents'])) {
        final entry = parseMediaEntry(
          rawItem,
          fallbackAlbum: fallbackAlbum,
          fallbackArtists: headerArtists.isNotEmpty ? headerArtists : null,
          fallbackThumbnail: thumbnailUrl,
        );
        if (entry is TrackEntry && seenIds.add(entry.track.id)) {
          tracks.add(entry.track);
        }
      }
    }

    return CollectionDetail(
      id: browseId,
      title: title,
      subtitle: subtitle,
      description: description,
      thumbnailUrl: thumbnailUrl,
      tracks: tracks,
      isAlbum: isAlbum,
    );
  }

  static ArtistDetail parseArtistDetail(
    String browseId,
    Map<String, dynamic> json,
  ) {
    final header =
        getPath(json, ['header', 'musicImmersiveHeaderRenderer'])
            as Map<String, dynamic>? ??
        getPath(json, ['header', 'musicVisualHeaderRenderer'])
            as Map<String, dynamic>?;

    final name = runsText(header?['title']).isNotEmpty
        ? runsText(header?['title'])
        : 'Artiste';
    final description = runsText(header?['description']);
    final subscribers = runsText(
      getPath(header, [
        'subscriptionButton',
        'subscribeButtonRenderer',
        'subscriberCountText',
      ]),
    );
    final thumbnailUrl = bestThumbnailUrl(
      header?['thumbnail'],
      targetSize: 720,
    );

    final topSongs = <Track>[];
    final albums = <AlbumSummary>[];
    final singles = <AlbumSummary>[];

    final sections = asMapList(
      getPath(json, [
        'contents',
        'singleColumnBrowseResultsRenderer',
        'tabs',
        0,
        'tabRenderer',
        'content',
        'sectionListRenderer',
        'contents',
      ]),
    );

    for (final section in sections) {
      final shelf = section['musicShelfRenderer'] as Map<String, dynamic>?;
      if (shelf != null) {
        for (final item in asMapList(shelf['contents'])) {
          final parsed = parseMediaEntry(
            item,
            fallbackArtists: [ArtistRef(id: browseId, name: name)],
          );
          if (parsed is TrackEntry) topSongs.add(parsed.track);
        }
      }

      final carousel =
          section['musicCarouselShelfRenderer'] as Map<String, dynamic>?;
      if (carousel != null) {
        final headerTitle = runsText(
          getPath(carousel, [
            'header',
            'musicCarouselShelfBasicHeaderRenderer',
            'title',
          ]),
        ).toLowerCase();
        final isSingleSection =
            headerTitle.contains('single') || headerTitle.contains('ep');
        for (final item in asMapList(carousel['contents'])) {
          final parsed = parseMediaEntry(item);
          if (parsed is AlbumEntry) {
            if (isSingleSection) {
              singles.add(parsed.album);
            } else {
              albums.add(parsed.album);
            }
          }
        }
      }
    }

    return ArtistDetail(
      id: browseId,
      name: name,
      description: description.isEmpty ? null : description,
      subscribers: subscribers.isEmpty ? null : subscribers,
      thumbnailUrl: thumbnailUrl,
      topSongs: topSongs,
      albums: albums,
      singles: singles,
    );
  }

  static List<Track> parseRadioQueue(Map<String, dynamic> json) {
    final panelContents = asMapList(
      getPath(json, [
        'contents',
        'singleColumnMusicWatchNextResultsRenderer',
        'tabbedRenderer',
        'watchNextTabbedResultsRenderer',
        'tabs',
        0,
        'tabRenderer',
        'content',
        'musicQueueRenderer',
        'content',
        'playlistPanelRenderer',
        'contents',
      ]),
    );

    final tracks = <Track>[];
    final seen = <String>{};

    for (final item in panelContents) {
      final renderer =
          item['playlistPanelVideoRenderer'] as Map<String, dynamic>? ??
          getPath(item, [
            'playlistPanelVideoWrapperRenderer',
            'primaryRenderer',
            'playlistPanelVideoRenderer',
          ]) as Map<String, dynamic>?;
      if (renderer == null) continue;

      final videoId = renderer['videoId'] as String?;
      if (videoId == null || videoId.isEmpty || !seen.add(videoId)) continue;

      final title = runsText(renderer['title']);
      if (title.isEmpty) continue;

      final bylineRuns = asMapList(
        getPath(renderer, ['longBylineText', 'runs']) ??
            getPath(renderer, ['shortBylineText', 'runs']),
      );
      final meta = _extractMetadataFromRuns(bylineRuns);
      final duration = parseDurationSeconds(runsText(renderer['lengthText']));
      final thumb = bestThumbnailUrl(renderer['thumbnail']);

      final shortByline = runsText(renderer['shortBylineText']);
      tracks.add(
        Track(
          id: videoId,
          title: title,
          artists: meta.artists.isNotEmpty
              ? meta.artists
              : shortByline.isNotEmpty
              ? [ArtistRef(name: shortByline)]
              : const <ArtistRef>[],
          album: meta.album,
          durationSeconds: duration ?? meta.durationSeconds,
          thumbnailUrl: thumb,
          isExplicit: _isExplicit(renderer),
        ),
      );
    }

    return tracks;
  }

  static _ParsedRunMeta _extractMetadataFromRuns(
    List<Map<String, dynamic>> runs,
  ) {
    final artists = <ArtistRef>[];
    AlbumRef? album;
    int? durationSeconds;
    final plainCandidates = <String>[];

    const ignoredTokens = <String>{
      '•',
      '·',
      ',',
      '&',
      'Titre',
      'Song',
      'Vidéo',
      'Video',
      'Album',
      'EP',
      'Single',
      'Playlist',
      'Artiste',
      'Artist',
    };

    for (final run in runs) {
      final text = ((run['text'] as String?) ?? '').trim();
      if (text.isEmpty || ignoredTokens.contains(text)) continue;

      final maybeDur = parseDurationSeconds(text);
      if (maybeDur != null) {
        durationSeconds ??= maybeDur;
        continue;
      }

      if (run['navigationEndpoint'] == null && _yearPattern.hasMatch(text)) {
        continue;
      }
      if (text.toLowerCase().contains('vues') ||
          text.toLowerCase().contains('views') ||
          text.toLowerCase().contains('lectures') ||
          text.toLowerCase().contains('plays')) {
        continue;
      }

      final browseEndpoint = getPath(run, [
        'navigationEndpoint',
        'browseEndpoint',
      ]) as Map<String, dynamic>?;
      final browseId = browseEndpoint?['browseId'] as String?;
      final pageType = getPath(browseEndpoint, [
        'browseEndpointContextSupportedConfigs',
        'browseEndpointContextMusicConfig',
        'pageType',
      ]) as String?;

      if (pageType == 'MUSIC_PAGE_TYPE_ARTIST' ||
          pageType == 'MUSIC_PAGE_TYPE_USER_CHANNEL' ||
          (browseId != null && browseId.startsWith('UC'))) {
        artists.add(ArtistRef(id: browseId, name: text));
      } else if (pageType == 'MUSIC_PAGE_TYPE_ALBUM' ||
          (browseId != null && browseId.startsWith('MPRE'))) {
        album ??= AlbumRef(id: browseId, name: text);
      } else {
        plainCandidates.add(text);
      }
    }

    if (artists.isEmpty && plainCandidates.isNotEmpty) {
      artists.add(ArtistRef(name: plainCandidates.first));
    }

    return _ParsedRunMeta(
      artists: artists,
      album: album,
      durationSeconds: durationSeconds,
    );
  }
}

class _ParsedRunMeta {
  const _ParsedRunMeta({
    required this.artists,
    this.album,
    this.durationSeconds,
  });

  final List<ArtistRef> artists;
  final AlbumRef? album;
  final int? durationSeconds;
}
