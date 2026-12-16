import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:kikizik/core/ytmusic/innertube_client.dart';
import 'package:kikizik/core/ytmusic/sabr_audio_proxy.dart';

final descriptor = SabrStreamDescriptor(
  serverAbrStreamingUrl: 'https://video.googlevideo.com/audio',
  ustreamerConfig: Uint8List(1),
  itag: 251,
  lastModified: 123,
  mimeType: 'audio/webm',
  profile: InnerTubeProfiles.visionOs,
);

http.Response redirect(List<int> url) =>
    http.Response.bytes([43, url.length + 2, 10, url.length, ...url], 200);

void main() {
  late SabrAudioProxy proxy;
  late Uri uri;
  final requests = <http.Request>[];
  late http.Response Function(int) respond;
  setUp(() async {
    requests.clear();
    respond = (_) => http.Response('', 403);
    proxy = SabrAudioProxy(
      httpClient: MockClient((request) async {
        requests.add(request);
        return respond(requests.length);
      }),
    );
    uri = Uri.parse(await proxy.registerStream(descriptor));
  });
  tearDown(() => proxy.dispose());

  test(
    'unique capability, exact path, HEAD, sequential range response',
    () async {
      expect(uri.path, matches(RegExp(r'^/[a-zA-Z0-9_-]{32}\.webm$')));
      expect(await proxy.registerStream(descriptor), isNot(uri.toString()));
      expect(proxy.hasStream(uri.toString()), isTrue);
      expect(
        proxy.hasStream(uri.replace(host: 'example.com').toString()),
        isFalse,
      );
      for (final path in [
        '/bad.webm',
        '${uri.path}/more',
        uri.path.replaceAll('webm', 'm4a'),
      ]) {
        expect((await http.get(uri.replace(path: path))).statusCode, 404);
      }
      final head = await http.head(uri);
      expect(head.headers['accept-ranges'], 'none');
      expect(requests, isEmpty);
      respond = (_) => http.Response.bytes([
        42,
        2,
        32,
        1,
        20,
        4,
        8,
        1,
        72,
        1,
        21,
        3,
        1,
        65,
        66,
        22,
        1,
        1,
      ], 200);
      final response = await http.get(uri, headers: {'Range': 'bytes=1-'});
      expect(response.statusCode, 200);
      expect(response.headers['accept-ranges'], 'none');
      expect(response.body, 'AB');
      expect(requests.single.followRedirects, isFalse);
    },
  );

  test(
    'rejects invalid UTF-8, insecure or unrelated UMP destinations',
    () async {
      for (final url in [
        [0xff],
        for (final text in [
          'http://youtube.com',
          'https://127.0.0.1',
          'https://googlevideo.com.evil.test',
          'https://evilyoutube.com',
          'https://youtube.com@evil.test',
          'https://evil@youtube.com',
          'https://youtube.com:8080',
          'https://[',
        ])
          utf8.encode(text),
      ]) {
        requests.clear();
        respond = (_) => redirect(url);
        await http.get(uri);
        expect(requests, hasLength(1));
      }
    },
  );

  test(
    'known content length is preserved for HEAD and streaming GET',
    () async {
      final path = Uri.parse(
        await proxy.registerStream(
          SabrStreamDescriptor(
            serverAbrStreamingUrl: descriptor.serverAbrStreamingUrl,
            ustreamerConfig: descriptor.ustreamerConfig,
            itag: descriptor.itag,
            lastModified: descriptor.lastModified,
            mimeType: descriptor.mimeType,
            profile: descriptor.profile,
            contentLength: 2,
          ),
        ),
      );
      respond = (_) => http.Response.bytes([
        42,
        2,
        32,
        1,
        20,
        4,
        8,
        1,
        72,
        1,
        21,
        3,
        1,
        65,
        66,
        22,
        1,
        1,
      ], 200);
      expect((await http.head(path)).headers['content-length'], '2');
      final response = await http.get(path);
      expect(response.headers['content-length'], '2');
      expect(response.body, 'AB');
    },
  );

  test('allows HTTPS video redirects and bounds redirect loops', () async {
    respond = (n) => redirect(
      utf8.encode(
        n.isEven
            ? 'https://googlevideo.com'
            : 'https://music.youtube.com/audio',
      ),
    );
    await http.get(uri);
    expect(requests, hasLength(6));
    expect(requests[1].url.host, 'music.youtube.com');
    expect(requests[2].url.host, 'googlevideo.com');
  });

  test('disconnect cancels the outstanding upstream request', () async {
    final waiting = Completer<void>();
    final cancelled = Completer<void>();
    var calls = 0;
    final streaming = SabrAudioProxy(
      httpClient: MockClient.streaming((request, body) async {
        await body.drain<void>();
        calls++;
        if (calls == 1) {
          return http.StreamedResponse(
            Stream.value([20, 4, 8, 1, 72, 1, 21, 2, 1, 42, 22, 1, 1]),
            200,
          );
        }
        waiting.complete();
        await (request as http.AbortableRequest).abortTrigger;
        cancelled.complete();
        throw http.RequestAbortedException(request.url);
      }),
    );
    addTearDown(streaming.dispose);
    final endpoint = Uri.parse(await streaming.registerStream(descriptor));
    final socket = await Socket.connect(endpoint.host, endpoint.port);
    addTearDown(socket.destroy);
    socket.write(
      'GET ${endpoint.path} HTTP/1.1\r\nHost: ${endpoint.authority}\r\n\r\n',
    );
    await socket.flush();
    await waiting.future.timeout(const Duration(seconds: 3));
    socket.destroy();
    await cancelled.future.timeout(const Duration(seconds: 3));
    expect(calls, 2);
  });

  test('plays beyond 120 turns without truncation', () async {
    respond = (n) => http.Response.bytes([
      42,
      2,
      32,
      125,
      20,
      4,
      8,
      1,
      72,
      n,
      21,
      2,
      1,
      n,
      22,
      1,
      1,
    ], 200);
    final response = await http.get(uri);
    expect(response.bodyBytes, List.generate(125, (i) => i + 1));
    expect(requests, hasLength(125));
  });
}
