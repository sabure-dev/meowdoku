import 'dart:io';

import 'package:flutter/services.dart';

const MethodChannel _updaterChannel = MethodChannel('meowdoku/updater');

/// Downloads an APK from an HTTPS URL directly into the app's Android
/// `cacheDir/updates` folder (streaming progress!) and triggers the native
/// package installer via [FileProvider] — zero browser redirects!
Future<String> downloadAndInstallApk({
  required String url,
  required void Function(int received, int total) onProgress,
}) async {
  final uri = Uri.tryParse(url);
  if (uri == null || uri.scheme != 'https') return 'error';

  final String? dirPath;
  try {
    dirPath = await _updaterChannel.invokeMethod<String>('getUpdateCacheDir');
  } catch (_) {
    return 'error';
  }
  if (dirPath == null || dirPath.isEmpty) return 'error';

  final file = File('$dirPath/meowdoku_update.apk');
  final client = HttpClient();
  IOSink? sink;
  try {
    final request = await client.getUrl(uri);
    final response = await request.close();
    if (response.statusCode < 200 || response.statusCode >= 300) {
      return 'error';
    }
    final total = response.contentLength;
    var received = 0;

    if (await file.exists()) {
      await file.delete();
    }
    sink = file.openWrite();
    await for (final chunk in response) {
      sink.add(chunk);
      received += chunk.length;
      onProgress(received, total);
    }
    await sink.flush();
    await sink.close();
    sink = null;

    final status = await _updaterChannel.invokeMethod<String>(
      'installApk',
      <String, dynamic>{'path': file.path},
    );
    return status ?? 'error';
  } catch (_) {
    return 'error';
  } finally {
    try {
      await sink?.close();
    } catch (_) {}
    client.close(force: true);
  }
}
