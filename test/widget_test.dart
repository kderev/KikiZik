import 'package:flutter_test/flutter_test.dart';
import 'package:kikizik/core/models/music_models.dart';
import 'package:kikizik/core/ytmusic/ytmusic_parsers.dart';

void main() {
  group('YtMusicParsers', () {
    test('parseDurationSeconds parses mm:ss and hh:mm:ss', () {
      expect(YtMusicParsers.parseDurationSeconds('3:45'), 225);
      expect(YtMusicParsers.parseDurationSeconds('1:02:03'), 3723);
      expect(YtMusicParsers.parseDurationSeconds('invalid'), isNull);
    });

    test(
      'upgradeArtworkUrl upgrades googleusercontent thumbnails to 544px',
      () {
        const raw = 'https://lh3.googleusercontent.com/abc123=w60-h60-l90-rj';
        expect(
          YtMusicParsers.upgradeArtworkUrl(raw),
          'https://lh3.googleusercontent.com/abc123=w544-h544-l90-rj',
        );
        const yt3 = 'https://yt3.googleusercontent.com/xyz789=w60-h60-l90-rj';
        expect(
          YtMusicParsers.upgradeArtworkUrl(yt3),
          'https://yt3.googleusercontent.com/xyz789=w544-h544-l90-rj',
        );
      },
    );

    test('parseSearchResults unwraps itemSectionRenderer entries', () {
      final sample = <String, dynamic>{
        'contents': {
          'tabbedSearchResultsRenderer': {
            'tabs': [
              {
                'tabRenderer': {
                  'content': {
                    'sectionListRenderer': {
                      'contents': [
                        {
                          'itemSectionRenderer': {
                            'contents': [
                              {
                                'musicResponsiveListItemRenderer': {
                                  'playlistItemData': {
                                    'videoId': 'abcDEF12345',
                                  },
                                  'thumbnail': {
                                    'musicThumbnailRenderer': {
                                      'thumbnail': {
                                        'thumbnails': [
                                          {
                                            'url': 'https://lh3.googleusercontent.com/img=w60-h60-l90-rj',
                                          },
                                        ],
                                      },
                                    },
                                  },
                                  'flexColumns': [
                                    {
                                      'musicResponsiveListItemFlexColumnRenderer':
                                          {
                                            'text': {
                                              'runs': [
                                                {'text': 'Test Song'},
                                              ],
                                            },
                                          },
                                    },
                                    {
                                      'musicResponsiveListItemFlexColumnRenderer':
                                          {
                                            'text': {
                                              'runs': [
                                                {
                                                  'text': 'Test Artist',
                                                  'navigationEndpoint': {
                                                    'browseEndpoint': {
                                                      'browseId': 'UC123456',
                                                    },
                                                  },
                                                },
                                                {'text': ' • '},
                                                {'text': '4:12'},
                                              ],
                                            },
                                          },
                                    },
                                  ],
                                },
                              },
                            ],
                          },
                        },
                      ],
                    },
                  },
                },
              },
            ],
          },
        },
      };

      final parsed = YtMusicParsers.parseSearchResults(sample);
      expect(parsed.tracks, hasLength(1));
      expect(parsed.tracks.first.id, 'abcDEF12345');
      expect(parsed.tracks.first.title, 'Test Song');
      expect(parsed.tracks.first.artistText, 'Test Artist');
      expect(parsed.tracks.first.durationSeconds, 252);
    });

    test('parseRadioQueue falls back cleanly when byline is empty', () {
      final sample = <String, dynamic>{
        'contents': {
          'singleColumnMusicWatchNextResultsRenderer': {
            'tabbedRenderer': {
              'watchNextTabbedResultsRenderer': {
                'tabs': [
                  {
                    'tabRenderer': {
                      'content': {
                        'musicQueueRenderer': {
                          'content': {
                            'playlistPanelRenderer': {
                              'contents': [
                                {
                                  'playlistPanelVideoRenderer': {
                                    'videoId': 'vid123',
                                    'title': {'simpleText': 'Mystery Track'},
                                  },
                                },
                              ],
                            },
                          },
                        },
                      },
                    },
                  },
                ],
              },
            },
          },
        },
      };

      final radio = YtMusicParsers.parseRadioQueue(sample);
      expect(radio, hasLength(1));
      expect(radio.first.artists, isEmpty);
      expect(radio.first.artistText, 'Artiste inconnu');
    });
  });

  group('Track serialization', () {
    test('round-trips JSON cleanly', () {
      const track = Track(
        id: 'khnokW3Mw24',
        title: 'Instant Crush',
        artists: [ArtistRef(id: 'UC123', name: 'Daft Punk')],
        album: AlbumRef(id: 'MPREb_123', name: 'Random Access Memories'),
        durationSeconds: 338,
        thumbnailUrl: 'https://example.com/art.jpg',
        isExplicit: false,
      );

      final restored = Track.fromJson(track.toJson());
      expect(restored.id, track.id);
      expect(restored.title, track.title);
      expect(restored.artistText, 'Daft Punk');
      expect(restored.album?.name, 'Random Access Memories');
      expect(restored.formattedDuration, '5:38');
    });
  });
}
