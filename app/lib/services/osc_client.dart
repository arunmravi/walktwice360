// Insta360 camera control over Wi-Fi using the open OSC (Open Spherical Camera) protocol.
// Join the camera's Wi-Fi hotspot first; the camera is then at 192.168.42.1.
// Docs: https://insta360develop.github.io/Insta360-Developer_Docs/en/x/osc/guide/
// Send one command at a time and wait for its reply before the next.

import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:path/path.dart' as p;

class OscException implements Exception {
  OscException(this.message);
  final String message;
  @override
  String toString() => 'OSC error: $message';
}

class OscFile {
  OscFile({required this.name, required this.url, this.size});
  final String name;
  final String url;
  final int? size;

  factory OscFile.fromJson(Map<String, dynamic> j) => OscFile(
        name: (j['name'] ?? p.basename(j['fileUrl'] as String)) as String,
        url: j['fileUrl'] as String,
        size: j['size'] as int?,
      );
}

class OscClient {
  OscClient({this.host = '192.168.42.1', http.Client? client})
      : _client = client ?? http.Client();

  final String host;
  final http.Client _client;

  static const _headers = {
    'Content-Type': 'application/json;charset=utf-8',
    'Accept': 'application/json',
    'X-XSRF-Protected': '1',
  };

  Uri _uri(String path) => Uri.http(host, path);

  void _check(http.Response r) {
    if (r.statusCode != 200) {
      throw OscException('HTTP ${r.statusCode}: ${r.body}');
    }
  }

  /// Camera model, firmware, API level. Fails fast if not on the camera's Wi-Fi.
  Future<Map<String, dynamic>> info() async {
    final r = await _client
        .get(_uri('/osc/info'), headers: _headers)
        .timeout(const Duration(seconds: 3));
    _check(r);
    return jsonDecode(r.body) as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> execute(String name,
      [Map<String, dynamic> parameters = const {}]) async {
    final r = await _client
        .post(_uri('/osc/commands/execute'),
            headers: _headers,
            body: jsonEncode({'name': name, 'parameters': parameters}))
        .timeout(const Duration(seconds: 15));
    _check(r);
    final body = jsonDecode(r.body) as Map<String, dynamic>;
    if (body['state'] == 'error') {
      throw OscException('$name: ${body['error']}');
    }
    return body;
  }

  Future<void> setVideoMode() =>
      execute('camera.setOptions', {
        'options': {'captureMode': 'video'}
      });

  Future<void> startRecording() async {
    await setVideoMode();
    await execute('camera.startCapture');
  }

  Future<void> stopRecording() => execute('camera.stopCapture');

  Future<List<OscFile>> listVideos({int count = 50}) async {
    final b = await execute('camera.listFiles',
        {'fileType': 'video', 'entryCount': count, 'maxThumbSize': 0});
    final results = b['results'] as Map<String, dynamic>? ?? const {};
    final entries = results['entries'] as List? ?? const [];
    return entries
        .map((e) => OscFile.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  /// Wi-Fi is slow for 8K files: prefer USB for bulk transfer.
  Future<File> download(OscFile f, String destDir,
      {void Function(int received, int? total)? onProgress}) async {
    final res = await _client.send(http.Request('GET', Uri.parse(f.url)));
    if (res.statusCode != 200) throw OscException('download HTTP ${res.statusCode}');
    final out = File(p.join(destDir, f.name));
    await out.parent.create(recursive: true);
    final sink = out.openWrite();
    var received = 0;
    await for (final chunk in res.stream) {
      sink.add(chunk);
      received += chunk.length;
      onProgress?.call(received, res.contentLength);
    }
    await sink.close();
    return out;
  }

  void close() => _client.close();
}
