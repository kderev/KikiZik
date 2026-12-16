import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:kikizik/core/models/music_models.dart';
import 'package:kikizik/core/ytmusic/innertube_client.dart';
import 'package:kikizik/core/ytmusic/ytmusic_parsers.dart';
import 'package:kikizik/core/ytmusic/ytmusic_service.dart';

Map<String, dynamic> item(
  String id, {
  List<Map<String, dynamic>> metadata = const [],
}) => {
  'musicResponsiveListItemRenderer': {
    'playlistItemData': {'videoId': id},
    'flexColumns': [
      for (final runs in [
        [
          {'text': id},
        ],
        metadata,
      ])
        {
          'musicResponsiveListItemFlexColumnRenderer': {
            'text': {'runs': runs},
          },
        },
    ],
  },
};

http.Response jsonResponse(Map<String, dynamic> body) => http.Response(
  jsonEncode(body),
  200,
  headers: {'content-type': 'application/json'},
);

void main() {
  test('linked 1975 and 1989 are metadata, plain years are ignored', () {
    final parsed = YtMusicParsers.parseMediaEntry(
      item(
        'song',
        metadata: [
          {
            'text': '1975',
            'navigationEndpoint': {
              'browseEndpoint': {'browseId': 'UC1975'},
            },
          },
          {
            'text': '1989',
            'navigationEndpoint': {
              'browseEndpoint': {'browseId': 'MPRE1989'},
            },
          },
          {'text': '2026'},
        ],
      ),
    ) as TrackEntry;
    expect(parsed.track.artists.single.name, '1975');
    expect(parsed.track.album?.name, '1989');
    final plain = YtMusicParsers.parseMediaEntry(
      item(
        'song',
        metadata: [
          {'text': '2026'},
        ],
      ),
    ) as TrackEntry;
    expect(plain.track.artists, isEmpty);
  });

  for (final status in [403, 429]) {
    test('invalidates visitor on $status, refreshes on next request', () async {
      var visits = 0;
      final client = InnerTubeClient(
        httpClient: MockClient((request) async {
          if (request.url.path.endsWith('visitor_id')) {
            visits++;
            return jsonResponse({
              'responseContext': {'visitorData': 'visitor-$visits'},
            });
          }
          expect(request.headers['X-Goog-Visitor-Id'], 'visitor-1');
          return http.Response('', status);
        }),
      );
      addTearDown(client.dispose);
      expect(await client.ensureVisitorData(), 'visitor-1');
      await expectLater(
        client.post('browse', profile: InnerTubeProfiles.webRemix, body: {}),
        throwsA(isA<InnerTubeException>()),
      );
      expect(client.visitorData, isNull);
      expect(await client.ensureVisitorData(), 'visitor-2');
    });
  }

  test(
    'collection pagination handles both formats, duplicates and token cycles',
    () async {
      final tokens = <String?>[];
      final client = InnerTubeClient(
        httpClient: MockClient((request) async {
          if (request.url.path.endsWith('visitor_id')) return jsonResponse({});
          final body = jsonDecode(request.body) as Map<String, dynamic>;
          final token = body['continuation'] as String?;
          tokens.add(token);
          if (token == 'a') {
            return jsonResponse({
              'continuationContents': {
                'musicPlaylistShelfContinuation': {
                  'contents': [item('first'), item('second')],
                  'continuations': [
                    {
                      'nextContinuationData': {'continuation': 'b'},
                    },
                  ],
                },
              },
            });
          }
          final continuation = {
            'continuationItemRenderer': {
              'continuationEndpoint': {
                'continuationCommand': {'token': 'a'},
              },
            },
          };
          if (token == 'b') {
            return jsonResponse({
              'onResponseReceivedActions': [
                {
                  'appendContinuationItemsAction': {
                    'continuationItems': [item('third'), continuation],
                  },
                },
              ],
            });
          }
          return jsonResponse({
            'contents': {
              'twoColumnBrowseResultsRenderer': {
                'secondaryContents': {
                  'sectionListRenderer': {
                    'contents': [
                      {
                        'musicPlaylistShelfRenderer': {
                          'contents': [item('first'), continuation],
                        },
                      },
                    ],
                  },
                },
              },
            },
          });
        }),
      );
      final service = YtMusicService(client: client);
      addTearDown(service.dispose);
      final detail = await service.fetchCollection('PLmix');
      expect(detail.tracks.map((t) => t.id), ['first', 'second', 'third']);
      expect(tokens, [null, 'a', 'b']);
    },
  );

  for (final valid in [true, false]) {
    test(
      'SABR URL-safe base64 valid=$valid, HLS fallback uses a one-byte probe',
      () async {
        final client = InnerTubeClient(
          httpClient: MockClient((request) async {
            if (request.url.path.endsWith('visitor_id')) {
              return jsonResponse({});
            }
            return jsonResponse({
              'playabilityStatus': {'status': 'OK'},
              'streamingData': {
                'adaptiveFormats': [
                  {
                    'mimeType': 'audio/webm',
                    'itag': 251,
                    'lastModified': '123',
                  },
                ],
                'serverAbrStreamingUrl': 'https://video.googlevideo.com/audio',
                'hlsManifestUrl': 'https://video.googlevideo.com/hls',
              },
              'playerConfig': {
                'mediaCommonConfig': {
                  'mediaUstreamerRequestConfig': {
                    'videoPlaybackUstreamerConfig': valid ? '-_8' : '!!',
                  },
                },
              },
            });
          }),
        );
        var probes = 0;
        final service = YtMusicService(
          client: client,
          probeClient: MockClient((request) async {
            probes++;
            expect(request.headers['Range'], 'bytes=0-0');
            return http.Response('x', 206);
          }),
        );
        addTearDown(service.dispose);
        final result = await service.resolveAudioStream('song');
        expect(result.sourceClient, valid ? 'VISIONOS_SABR' : 'VISIONOS_HLS');
        expect(probes, valid ? 0 : 1);
        expect(result.headers.containsKey('Range'), isFalse);
      },
    );
  }
}
