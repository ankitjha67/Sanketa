/// Amazon Fire TV proprietary remote protocol (HTTPS port 8080 + PIN).
///
/// Some Fire TV devices don't expose ATVRS (Android TV Remote Service) on port
/// 6466. Instead they use Amazon's own protocol: an HTTPS REST API on port 8080
/// with a PIN-based pairing flow.
///
/// Protocol:
///   1. Wake via DIAL: POST http://<ip>:8009/apps/FireTVRemote
///   2. Display PIN: POST https://<ip>:8080/v1/FireTV/pin/display
///   3. Verify PIN: POST https://<ip>:8080/v1/FireTV/pin/verify → token
///   4. Navigate: POST https://<ip>:8080/v1/FireTV?action=<action>
///   5. Media: POST https://<ip>:8080/v1/media?action=<action>
///   6. Text: POST https://<ip>:8080/v1/FireTV/keyboard
///   7. App: POST https://<ip>:8080/v1/FireTV/app/<package>
///
/// Every authenticated request carries two headers:
///   X-Api-Key: 0987654321 (static, same as official Fire TV app)
///   X-Client-Token: <token> (per-device, from PIN verify response)
library;

import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

class FireTvRemoteProtocol {
  FireTvRemoteProtocol({
    required this.host,
    this.port = 8080,
    this.clientName = 'Sanketa',
    String? clientToken,
  }) : _clientToken = clientToken;

  final String host;
  final int port;
  final String clientName;
  String? _clientToken;

  static const String _apiKey = '0987654321';

  String? get clientToken => _clientToken;
  bool get isPaired => _clientToken != null;

  String get _base => 'https://$host:$port';

  http.Client? _client;

  http.Client get _httpClient {
    if (_client != null) return _client!;
    final ctx = SecurityContext(withTrustedRoots: false);
    final inner = HttpClient(context: ctx)
      ..badCertificateCallback = (_, __, ___) => true;
    _client = _IOClientAdapter(inner);
    return _client!;
  }

  Map<String, String> get _authHeaders => {
        'Content-Type': 'application/json; charset=utf-8',
        'X-Api-Key': _apiKey,
        if (_clientToken != null) 'X-Client-Token': _clientToken!,
      };

  // ---------------------------------------------------------------------------
  // Discovery
  // ---------------------------------------------------------------------------

  /// Check if the Fire TV proprietary protocol is reachable (port 8080).
  Future<bool> isReachable() async {
    try {
      final socket = await Socket.connect(host, port,
          timeout: const Duration(milliseconds: 800));
      socket.destroy();
      return true;
    } on Object {
      return false;
    }
  }

  /// Wake the Fire TV via DIAL (HTTP port 8009). Optional but helps if the
  /// device is in sleep mode.
  Future<void> wake() async {
    try {
      final client = http.Client();
      try {
        await client.post(Uri.parse('http://$host:8009/apps/FireTVRemote'));
      } finally {
        client.close();
      }
    } on Object { /* best-effort */ }
  }

  // ---------------------------------------------------------------------------
  // Pairing
  // ---------------------------------------------------------------------------

  /// Ask the TV to display a 4-digit PIN.
  Future<bool> startPairing() async {
    try {
      await wake();
      final res = await _httpClient.post(
        Uri.parse('$_base/v1/FireTV/pin/display'),
        headers: {
          'Content-Type': 'application/json; charset=utf-8',
          'X-Api-Key': _apiKey,
        },
        body: jsonEncode({'friendlyName': clientName}),
      );
      return res.statusCode >= 200 && res.statusCode < 300;
    } on Object {
      return false;
    }
  }

  /// Submit the PIN shown on the TV. On success, stores the client token
  /// internally and returns it.
  Future<String?> confirmPin(String pin) async {
    try {
      final res = await _httpClient.post(
        Uri.parse('$_base/v1/FireTV/pin/verify'),
        headers: {
          'Content-Type': 'application/json; charset=utf-8',
          'X-Api-Key': _apiKey,
        },
        body: jsonEncode({'pin': pin}),
      );
      if (res.statusCode >= 200 && res.statusCode < 300) {
        final body = _tryDecode(res.body);
        final token = body?['description'] as String?;
        if (token != null && token.isNotEmpty) {
          _clientToken = token;
          return token;
        }
        return null;
      }
      return null;
    } on Object {
      return null;
    }
  }

  // ---------------------------------------------------------------------------
  // Navigation keys
  // ---------------------------------------------------------------------------

  /// Send a navigation action. For hold: pass [keyDown] true for press,
  /// then false for release. Null = tap (no body).
  Future<bool> sendAction(String action, {bool? keyDown}) async {
    try {
      String? body;
      if (keyDown == true) {
        body = jsonEncode({'keyActionType': 'keyDown'});
      } else if (keyDown == false) {
        body = jsonEncode({'keyActionType': 'keyUp'});
      }
      final res = await _httpClient.post(
        Uri.parse('$_base/v1/FireTV?action=$action'),
        headers: _authHeaders,
        body: body,
      );
      return res.statusCode >= 200 && res.statusCode < 300;
    } on Object {
      return false;
    }
  }

  // ---------------------------------------------------------------------------
  // Media controls
  // ---------------------------------------------------------------------------

  /// Send a media action (play, pause, scan).
  Future<bool> sendMedia(String action, {String? direction}) async {
    try {
      String? body;
      if (direction != null) {
        body = jsonEncode({
          'direction': direction,
          'keyAction': {'keyActionType': 'keyDownUp'},
        });
      }
      final res = await _httpClient.post(
        Uri.parse('$_base/v1/media?action=$action'),
        headers: _authHeaders,
        body: body,
      );
      return res.statusCode >= 200 && res.statusCode < 300;
    } on Object {
      return false;
    }
  }

  // ---------------------------------------------------------------------------
  // Text input
  // ---------------------------------------------------------------------------

  Future<bool> sendText(String text) async {
    try {
      final res = await _httpClient.post(
        Uri.parse('$_base/v1/FireTV/keyboard'),
        headers: _authHeaders,
        body: jsonEncode({'text': text}),
      );
      return res.statusCode >= 200 && res.statusCode < 300;
    } on Object {
      return false;
    }
  }

  // ---------------------------------------------------------------------------
  // App launch
  // ---------------------------------------------------------------------------

  Future<bool> launchApp(String packageName) async {
    try {
      final res = await _httpClient.post(
        Uri.parse('$_base/v1/FireTV/app/$packageName'),
        headers: _authHeaders,
      );
      return res.statusCode >= 200 && res.statusCode < 300;
    } on Object {
      return false;
    }
  }

  // ---------------------------------------------------------------------------
  // Lifecycle
  // ---------------------------------------------------------------------------

  Future<bool> heartbeat() async {
    if (!isPaired) return false;
    try {
      // Use a lightweight action probe — there's no dedicated health endpoint.
      final res = await _httpClient.get(
        Uri.parse('$_base/v1/FireTV/appsV2'),
        headers: _authHeaders,
      );
      return res.statusCode >= 200 && res.statusCode < 300;
    } on Object {
      return false;
    }
  }

  void close() {
    _client?.close();
    _client = null;
  }

  static Map<String, dynamic>? _tryDecode(String s) {
    try {
      return jsonDecode(s) as Map<String, dynamic>?;
    } on Object {
      return null;
    }
  }
}

/// Navigation/media action names for the Fire TV proprietary protocol.
abstract final class FireTvActions {
  // D-pad
  static const String up = 'dpad_up';
  static const String down = 'dpad_down';
  static const String left = 'dpad_left';
  static const String right = 'dpad_right';
  static const String select = 'select';

  // System
  static const String home = 'home';
  static const String back = 'back';
  static const String menu = 'menu';
  static const String sleep = 'sleep';
  static const String power = 'power';

  // Volume
  static const String volumeUp = 'volume_up';
  static const String volumeDown = 'volume_down';
  static const String mute = 'mute';

  // Other
  static const String backspace = 'backspace';
  static const String epg = 'epg';

  // Media (used with /v1/media?action=)
  static const String play = 'play';
  static const String scanForward = 'scan'; // + direction=forward
  static const String scanBack = 'scan'; // + direction=back
}

/// [http.Client] backed by a Dart [HttpClient] that accepts self-signed certs.
class _IOClientAdapter extends http.BaseClient {
  _IOClientAdapter(this._inner);
  final HttpClient _inner;

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    final ioRequest = await _inner.openUrl(request.method, request.url);
    request.headers.forEach((k, v) => ioRequest.headers.set(k, v));
    if (request is http.Request && request.body.isNotEmpty) {
      ioRequest.add(utf8.encode(request.body));
    }
    final ioResponse = await ioRequest.close();
    return http.StreamedResponse(
      ioResponse,
      ioResponse.statusCode,
      headers: _flattenHeaders(ioResponse.headers),
      reasonPhrase: ioResponse.reasonPhrase,
      request: request,
    );
  }

  static Map<String, String> _flattenHeaders(HttpHeaders headers) {
    final map = <String, String>{};
    headers.forEach((name, values) => map[name] = values.join(', '));
    return map;
  }

  @override
  void close() => _inner.close();
}
