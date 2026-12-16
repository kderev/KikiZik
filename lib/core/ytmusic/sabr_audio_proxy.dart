import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:http/http.dart' as http;

import 'innertube_client.dart';

class SabrStreamDescriptor {
  const SabrStreamDescriptor({
    required this.serverAbrStreamingUrl,
    required this.ustreamerConfig,
    required this.itag,
    required this.lastModified,
    required this.mimeType,
    required this.profile,
    this.xtags,
    this.contentLength,
  });

  final String serverAbrStreamingUrl;
  final Uint8List ustreamerConfig;
  final int itag;
  final int lastModified;
  final String mimeType;
  final InnerTubeClientProfile profile;
  final String? xtags;
  final int? contentLength;
}

/// Clean-room local HTTP loopback proxy that streams YouTube SABR/UMP audio
/// segments sequentially to media_kit whenever direct googlevideo URLs are unavailable.
class SabrAudioProxy {
  SabrAudioProxy({http.Client? httpClient})
    : _http = httpClient ?? http.Client();

  static const _maxDescriptors = 100;

  final http.Client _http;
  final _sockets = <Socket>{};
  HttpServer? _server;
  Future<HttpServer>? _serverFuture;
  final Map<String, SabrStreamDescriptor> _descriptors = {};
  final _random = Random.secure();
  static const _maxRedirects = 5;
  static const _maxTurns = 100000;

  static Uri? validatedUrl(String value) {
    final uri = Uri.tryParse(value);
    if (uri == null ||
        uri.scheme != 'https' ||
        uri.userInfo.isNotEmpty ||
        uri.port != 443 ||
        uri.hasFragment) {
      return null;
    }
    final host = uri.host;
    return [
          'googlevideo.com',
          'youtube.com',
        ].any((domain) => host == domain || host.endsWith('.$domain'))
        ? uri
        : null;
  }

  bool _disposed = false;

  bool hasStream(String url) {
    final uri = Uri.tryParse(url);
    return uri != null &&
        uri.scheme == 'http' &&
        uri.host == '127.0.0.1' &&
        uri.port == _server?.port &&
        _descriptors.containsKey(uri.path);
  }

  Future<String> registerStream(SabrStreamDescriptor descriptor) async {
    if (validatedUrl(descriptor.serverAbrStreamingUrl) == null) {
      throw const FormatException('Invalid SABR endpoint');
    }
    final server = await _ensureServer();
    final id = base64Url.encode(List.generate(24, (_) => _random.nextInt(256)));
    final ext = descriptor.mimeType.contains('webm') ? 'webm' : 'm4a';
    final path = '/$id.$ext';
    _descriptors[path] = descriptor;
    while (_descriptors.length > _maxDescriptors) {
      _descriptors.remove(_descriptors.keys.first);
    }
    return 'http://127.0.0.1:${server.port}$path';
  }

  Future<HttpServer> _ensureServer() async {
    if (_disposed) {
      throw StateError('SabrAudioProxy has been disposed');
    }
    if (_server != null) return _server!;
    final pending = _serverFuture;
    if (pending != null) return pending;

    final future = HttpServer.bind(InternetAddress.loopbackIPv4, 0).then((
      server,
    ) {
      if (_disposed) {
        unawaited(server.close(force: true));
        throw StateError('SabrAudioProxy has been disposed');
      }
      _server = server;
      server.listen(_handleRequest);
      return server;
    });
    _serverFuture = future;
    try {
      return await future;
    } catch (_) {
      if (identical(_serverFuture, future)) {
        _serverFuture = null;
      }
      rethrow;
    }
  }

  Future<void> _handleRequest(HttpRequest request) async {
    final desc = _descriptors[request.uri.path];
    if (desc == null) {
      request.response
        ..statusCode = HttpStatus.notFound
        ..write('Not found');
      await request.response.close();
      return;
    }

    final baseMime = desc.mimeType.split(';').first.trim();
    // A sequential SABR stream cannot serve byte ranges. Ignore Range and
    // return the full representation (200), including on initial mpv probes.
    request.response.statusCode = HttpStatus.ok;
    request.response.headers.set(HttpHeaders.acceptRangesHeader, 'none');
    request.response.headers.set(HttpHeaders.contentTypeHeader, baseMime);
    if (desc.contentLength != null && desc.contentLength! > 0) {
      request.response.headers.set(
        HttpHeaders.contentLengthHeader,
        desc.contentLength!.toString(),
      );
    }

    if (request.method.toUpperCase() == 'HEAD') {
      await request.response.close();
      return;
    }

    // HttpServer pauses incoming reads until the response ends. Detach this
    // single-response connection to observe EOF even during a slow upstream POST.
    request.response.persistentConnection = false;
    request.response.headers.chunkedTransferEncoding = false;
    Socket? socket;
    try {
      socket = await request.response.detachSocket();
      if (_disposed) return;
      _sockets.add(socket);
      await _pumpSabrStream(desc, socket);
      await socket.close();
    } catch (_) {
      // Client disconnected or aborted stream.
    } finally {
      _sockets.remove(socket);
      socket?.destroy();
    }
  }

  Future<void> _pumpSabrStream(SabrStreamDescriptor desc, Socket sink) async {
    var sabrUrl = validatedUrl(desc.serverAbrStreamingUrl)!;
    var redirects = 0;
    var abort = Completer<void>();
    void cancel() {
      if (!abort.isCompleted) abort.complete();
    }

    unawaited(
      sink.drain<void>().then((_) => cancel(), onError: (_) => cancel()),
    );
    unawaited(sink.done.then<void>((_) => cancel(), onError: (_) => cancel()));
    final fmtPb = _PbWriter()
      ..writeIntField(1, desc.itag)
      ..writeIntField(2, desc.lastModified);
    if (desc.xtags != null && desc.xtags!.isNotEmpty) {
      fmtPb.writeStringField(3, desc.xtags!);
    }
    final fmtBytes = fmtPb.toBytes();

    final clientInfo = _PbWriter()
      ..writeStringField(12, desc.profile.deviceMake ?? 'Apple')
      ..writeStringField(13, desc.profile.deviceModel ?? 'RealityDevice17,1')
      ..writeIntField(16, int.tryParse(desc.profile.clientId) ?? 101)
      ..writeStringField(17, desc.profile.clientVersion)
      ..writeStringField(18, desc.profile.osName ?? 'visionOS')
      ..writeStringField(19, desc.profile.osVersion ?? '26.5.23O471');

    Uint8List? cookie;
    var haveInit = false;
    var endSegIdx = 0;
    var bufferedTicks = 0;
    var timescale = 1000;
    var bufferedDurMs = 0;
    var totalSegments = 0;
    var emptyTurns = 0;

    for (
      var turn = 0;
      turn < _maxTurns && !abort.isCompleted && !_disposed;
      turn++
    ) {
      if (totalSegments > 0 && turn >= totalSegments * 2 + _maxRedirects + 4) {
        break;
      }
      final previousEnd = endSegIdx;
      final previousInit = haveInit;
      final abrState = _PbWriter()
        ..writeIntField(23, 20000000)
        ..writeIntField(28, bufferedDurMs)
        ..writeIntField(40, 1);

      final ctx = _PbWriter()..writeBytesField(1, clientInfo.toBytes());
      if (cookie != null) ctx.writeBytesField(3, cookie);

      final reqPb = _PbWriter()
        ..writeBytesField(1, abrState.toBytes())
        ..writeBytesField(5, desc.ustreamerConfig)
        ..writeBytesField(16, fmtBytes)
        ..writeBytesField(19, ctx.toBytes());

      if (haveInit) reqPb.writeBytesField(2, fmtBytes);
      if (endSegIdx > 0) {
        final tr = _PbWriter()
          ..writeIntField(1, 0)
          ..writeIntField(2, bufferedTicks)
          ..writeIntField(3, timescale);
        final br = _PbWriter()
          ..writeBytesField(1, fmtBytes)
          ..writeIntField(2, 0)
          ..writeIntField(3, bufferedDurMs)
          ..writeIntField(4, 1)
          ..writeIntField(5, endSegIdx)
          ..writeBytesField(6, tr.toBytes());
        reqPb.writeBytesField(3, br.toBytes());
      }

      // Release the previous HTTP client's cancellation callback each turn.
      abort = Completer<void>();
      final request =
          http.AbortableRequest('POST', sabrUrl, abortTrigger: abort.future)
            ..followRedirects = false
            ..headers.addAll({
              'Content-Type': 'application/x-protobuf',
              'Accept': 'application/vnd.yt-ump',
              'User-Agent': desc.profile.userAgent,
            })
            ..bodyBytes = reqPb.toBytes();
      final resp = await _http
          .send(request)
          .then(http.Response.fromStream)
          .timeout(
            const Duration(seconds: 20),
            onTimeout: () {
              cancel();
              throw TimeoutException('SABR');
            },
          );
      if (abort.isCompleted || resp.statusCode != 200) break;

      final bytes = resp.bodyBytes;
      var pos = 0;
      final hdrs = <int, Map<int, List<dynamic>>>{};
      final segBufs = <int, BytesBuilder>{};
      var hadRedirect = false;

      while (!abort.isCompleted && pos < bytes.length) {
        final t = _readUmpVarint(bytes, pos);
        if (t == null) break;
        pos = t.$2;
        final s = _readUmpVarint(bytes, pos);
        if (s == null) break;
        pos = s.$2;
        if (pos + s.$1 > bytes.length) break;
        final payload = bytes.sublist(pos, pos + s.$1);
        pos += s.$1;

        if (t.$1 == 42) {
          final f = _decodePb(payload);
          totalSegments = (f[4]?.first as int?) ?? totalSegments;
        } else if (t.$1 == 20) {
          final f = _decodePb(payload);
          final hid = (f[1]?.first as int?) ?? -1;
          hdrs[hid] = f;
          segBufs[hid] = BytesBuilder(copy: false);
        } else if (t.$1 == 21 && payload.isNotEmpty) {
          final hid = _readUmpVarint(payload, 0);
          if (hid != null && hid.$2 <= payload.length) {
            final chunk = payload.sublist(hid.$2);
            segBufs[hid.$1]?.add(chunk);
          }
        } else if (t.$1 == 22 && payload.isNotEmpty) {
          final hid = _readUmpVarint(payload, 0);
          if (hid == null) continue;
          final h = hdrs[hid.$1];
          final segData = segBufs.remove(hid.$1)?.toBytes();
          if (h != null && segData != null) {
            final isInit = ((h[8]?.first as int?) ?? 0) == 1;
            final seq = (h[9]?.first as int?) ?? 0;
            if (isInit) {
              if (!haveInit) {
                haveInit = true;
                sink.add(segData);
                await sink.flush();
              }
            } else if (seq > endSegIdx) {
              endSegIdx = seq;
              sink.add(segData);
              await sink.flush();
              final trb = h[15]?.first as Uint8List?;
              if (trb != null) {
                final tr = _decodePb(trb);
                final rawScale = (tr[3]?.first as int?) ?? 1000;
                if (rawScale > 0) timescale = rawScale;
                bufferedTicks =
                    ((tr[1]?.first as int?) ?? 0) +
                    ((tr[2]?.first as int?) ?? 0);
                bufferedDurMs = (bufferedTicks * 1000) ~/ timescale;
              }
            }
          }
        } else if (t.$1 == 35) {
          final f = _decodePb(payload);
          cookie = (f[7]?.first as Uint8List?) ?? cookie;
        } else if (t.$1 == 43) {
          final f = _decodePb(payload);
          final u = f[1]?.first;
          if (u is! Uint8List || ++redirects > _maxRedirects) return;
          try {
            final target = validatedUrl(utf8.decode(u));
            if (target == null) return;
            sabrUrl = target;
            hadRedirect = true;
          } on FormatException {
            return;
          }
        }
      }

      if (totalSegments > 0 && endSegIdx >= totalSegments) break;
      if (endSegIdx == previousEnd &&
          haveInit == previousInit &&
          !hadRedirect) {
        emptyTurns++;
        if (emptyTurns >= 2) break;
      } else {
        emptyTurns = 0;
      }
    }
  }

  Future<void> dispose() async {
    _disposed = true;
    _serverFuture = null;
    _descriptors.clear();
    for (final socket in _sockets) {
      socket.destroy();
    }
    _sockets.clear();
    await _server?.close(force: true);
    _server = null;
    _http.close();
  }
}

class _PbWriter {
  final BytesBuilder _b = BytesBuilder();

  void writeVarint(int value) {
    var v = value;
    while (v >= 0x80 || v < 0) {
      _b.addByte((v & 0x7F) | 0x80);
      v = v >>> 7;
    }
    _b.addByte(v & 0x7F);
  }

  void writeTag(int field, int wireType) =>
      writeVarint((field << 3) | wireType);

  void writeIntField(int field, int value) {
    writeTag(field, 0);
    writeVarint(value);
  }

  void writeBytesField(int field, Uint8List bytes) {
    writeTag(field, 2);
    writeVarint(bytes.length);
    _b.add(bytes);
  }

  void writeStringField(int field, String value) {
    writeBytesField(field, Uint8List.fromList(utf8.encode(value)));
  }

  Uint8List toBytes() => _b.toBytes();
}

Map<int, List<dynamic>> _decodePb(Uint8List data) {
  final out = <int, List<dynamic>>{};
  var pos = 0;

  int readVarint() {
    var r = 0;
    var s = 0;
    while (pos < data.length && s < 64) {
      final b = data[pos++];
      r |= (b & 0x7F) << s;
      if ((b & 0x80) == 0) break;
      s += 7;
    }
    return r;
  }

  while (pos < data.length) {
    final tag = readVarint();
    final f = tag >> 3;
    final w = tag & 7;
    if (w == 0) {
      out.putIfAbsent(f, () => []).add(readVarint());
    } else if (w == 1) {
      if (pos + 8 > data.length) break;
      out.putIfAbsent(f, () => []).add(data.sublist(pos, pos + 8));
      pos += 8;
    } else if (w == 2) {
      final l = readVarint();
      if (l < 0 || pos + l > data.length) break;
      out.putIfAbsent(f, () => []).add(data.sublist(pos, pos + l));
      pos += l;
    } else if (w == 5) {
      if (pos + 4 > data.length) break;
      out.putIfAbsent(f, () => []).add(data.sublist(pos, pos + 4));
      pos += 4;
    } else {
      break;
    }
  }
  return out;
}

(int, int)? _readUmpVarint(Uint8List d, int p) {
  if (p >= d.length) return null;
  final b = d[p];
  if (b < 128) return (b, p + 1);
  if (b < 192) {
    return p + 2 > d.length ? null : ((b & 0x3F) | (d[p + 1] << 6), p + 2);
  }
  if (b < 224) {
    return p + 3 > d.length
        ? null
        : ((b & 0x1F) | (d[p + 1] << 5) | (d[p + 2] << 13), p + 3);
  }
  if (b < 240) {
    return p + 4 > d.length
        ? null
        : (
            (b & 0x0F) | (d[p + 1] << 4) | (d[p + 2] << 12) | (d[p + 3] << 20),
            p + 4,
          );
  }
  return p + 5 > d.length
      ? null
      : (
          d[p + 1] | (d[p + 2] << 8) | (d[p + 3] << 16) | (d[p + 4] << 24),
          p + 5,
        );
}
