import 'dart:convert';
import 'package:http/http.dart' as http;

class InnerTubeClientProfile {
  const InnerTubeClientProfile({
    required this.clientName,
    required this.clientVersion,
    required this.clientId,
    required this.userAgent,
    required this.baseHost,
    this.osName,
    this.osVersion,
    this.deviceMake,
    this.deviceModel,
    this.platform,
    this.androidSdkVersion,
    this.referer,
    this.origin,
  });

  final String clientName;
  final String clientVersion;
  final String clientId;
  final String userAgent;
  final String baseHost;
  final String? osName;
  final String? osVersion;
  final String? deviceMake;
  final String? deviceModel;
  final String? platform;
  final int? androidSdkVersion;
  final String? referer;
  final String? origin;

  Map<String, dynamic> buildClientContext({
    required String hl,
    required String gl,
    String? visitorData,
  }) {
    return <String, dynamic>{
      'clientName': clientName,
      'clientVersion': clientVersion,
      'hl': hl,
      'gl': gl,
      if (visitorData != null && visitorData.isNotEmpty)
        'visitorData': visitorData,
      if (osName != null) 'osName': osName,
      if (osVersion != null) 'osVersion': osVersion,
      if (deviceMake != null) 'deviceMake': deviceMake,
      if (deviceModel != null) 'deviceModel': deviceModel,
      if (platform != null) 'platform': platform,
      if (androidSdkVersion != null) 'androidSdkVersion': androidSdkVersion,
      'utcOffsetMinutes': DateTime.now().timeZoneOffset.inMinutes,
    };
  }

  Map<String, String> buildHeaders({String? visitorData}) {
    return <String, String>{
      'Content-Type': 'application/json',
      'Accept': '*/*',
      'Accept-Language': 'fr-FR,fr;q=0.9,en-US;q=0.8,en;q=0.7',
      'User-Agent': userAgent,
      'X-YouTube-Client-Name': clientId,
      'X-YouTube-Client-Version': clientVersion,
      'Origin': ?origin,
      'Referer': ?referer,
      if (visitorData != null && visitorData.isNotEmpty)
        'X-Goog-Visitor-Id': visitorData,
    };
  }
}

class InnerTubeProfiles {
  static const webRemix = InnerTubeClientProfile(
    clientName: 'WEB_REMIX',
    clientVersion: '1.20261116.01.00',
    clientId: '67',
    userAgent:
        'Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/131.0.0.0 Safari/537.36',
    baseHost: 'https://music.youtube.com',
    platform: 'DESKTOP',
    origin: 'https://music.youtube.com',
    referer: 'https://music.youtube.com/',
  );

  static const visionOs = InnerTubeClientProfile(
    clientName: 'VISIONOS',
    clientVersion: '1.02',
    clientId: '101',
    userAgent:
        'Mozilla/5.0 (Macintosh; Intel Mac OS X 15_7_3) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/26.0 Safari/605.1.15',
    baseHost: 'https://www.youtube.com',
    deviceMake: 'Apple',
    deviceModel: 'RealityDevice17,1',
    osName: 'visionOS',
    osVersion: '26.5.23O471',
  );

  static const androidVr = InnerTubeClientProfile(
    clientName: 'ANDROID_VR',
    clientVersion: '1.65.10',
    clientId: '28',
    userAgent:
        'com.google.android.apps.youtube.vr.oculus/1.65.10 (Linux; U; Android 12L; eureka-user Build/SQ3A.220605.009.A1) gzip',
    baseHost: 'https://www.youtube.com',
    deviceMake: 'Oculus',
    deviceModel: 'Quest 3',
    osName: 'Android',
    osVersion: '12L',
    androidSdkVersion: 32,
  );

  static const ios = InnerTubeClientProfile(
    clientName: 'IOS',
    clientVersion: '20.11.6',
    clientId: '5',
    userAgent:
        'com.google.ios.youtube/20.11.6 (iPhone16,2; U; CPU iOS 18_3_1 like Mac OS X;)',
    baseHost: 'https://www.youtube.com',
    deviceMake: 'Apple',
    deviceModel: 'iPhone16,2',
    osName: 'iOS',
    osVersion: '18.3.1.22D72',
  );

  static const tvEmbedded = InnerTubeClientProfile(
    clientName: 'TVHTML5_SIMPLY_EMBEDDED_PLAYER',
    clientVersion: '2.0',
    clientId: '85',
    userAgent:
        'Mozilla/5.0 (PlayStation; PlayStation 5/2.26) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/13.0 Safari/605.1.15',
    baseHost: 'https://www.youtube.com',
    origin: 'https://www.youtube.com',
    referer: 'https://www.youtube.com/',
  );
}

class InnerTubeException implements Exception {
  const InnerTubeException(this.message, {this.statusCode});

  final String message;
  final int? statusCode;

  @override
  String toString() =>
      statusCode != null ? 'InnerTubeException($statusCode): $message' : 'InnerTubeException: $message';
}

/// Clean-room InnerTube v1 HTTP transport for KikiZik.
class InnerTubeClient {
  InnerTubeClient({
    http.Client? httpClient,
    this.hl = 'fr',
    this.gl = 'FR',
  }) : _http = httpClient ?? http.Client();

  final http.Client _http;
  final String hl;
  final String gl;

  String? _visitorData;
  Future<String?>? _visitorDataFuture;
  String? get visitorData => _visitorData;

  Future<String?> ensureVisitorData() async {
    if (_visitorData != null && _visitorData!.isNotEmpty) {
      return _visitorData;
    }
    final pending = _visitorDataFuture;
    if (pending != null) return pending;

    final future = () async {
      try {
        final response = await post(
          'visitor_id',
          profile: InnerTubeProfiles.webRemix,
          body: const <String, dynamic>{},
          attachVisitorData: false,
        );
        final extracted =
            (response['responseContext']
                    as Map<String, dynamic>?)?['visitorData']
                as String?;
        if (extracted != null && extracted.isNotEmpty) {
          _visitorData = extracted;
        }
      } catch (_) {
        // Non-fatal: visitorData is also captured opportunistically from other responses.
      }
      return _visitorData;
    }();

    _visitorDataFuture = future;
    try {
      return await future;
    } finally {
      if (identical(_visitorDataFuture, future)) {
        _visitorDataFuture = null;
      }
    }
  }

  Future<Map<String, dynamic>> post(
    String endpoint, {
    required InnerTubeClientProfile profile,
    required Map<String, dynamic> body,
    bool attachVisitorData = true,
    Map<String, dynamic>? extraContext,
  }) async {
    final uri = Uri.parse('${profile.baseHost}/youtubei/v1/$endpoint?prettyPrint=false');

    final contextMap = <String, dynamic>{
      'client': profile.buildClientContext(
        hl: hl,
        gl: gl,
        visitorData: attachVisitorData ? _visitorData : null,
      ),
      ...?extraContext,
    };

    final payload = <String, dynamic>{
      'context': contextMap,
      ...body,
    };

    final response = await _http
        .post(
          uri,
          headers: profile.buildHeaders(
            visitorData: attachVisitorData ? _visitorData : null,
          ),
          body: jsonEncode(payload),
        )
        .timeout(const Duration(seconds: 15));

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw InnerTubeException(
        'Echec de requete InnerTube sur $endpoint',
        statusCode: response.statusCode,
      );
    }

    final decoded = jsonDecode(response.body);
    if (decoded is! Map<String, dynamic>) {
      throw InnerTubeException('Reponse JSON inattendue depuis $endpoint');
    }

    final responseVisitor =
        (decoded['responseContext'] as Map<String, dynamic>?)?['visitorData']
            as String?;
    if (responseVisitor != null &&
        responseVisitor.isNotEmpty &&
        (_visitorData == null || _visitorData!.isEmpty)) {
      _visitorData = responseVisitor;
    }

    return decoded;
  }

  void dispose() {
    _http.close();
  }
}
