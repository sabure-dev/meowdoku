import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:url_launcher/url_launcher.dart';

import 'app_update_downloader_stub.dart'
    if (dart.library.io) 'app_update_downloader_io.dart';

/// Current compiled app version — keep in sync with `pubspec.yaml` (`version:`).
class AppVersion {
  const AppVersion._();

  static const String name = '1.4.1';
  static const int buildNumber = 20;
}

/// Metadata describing an active remote release from Supabase `app_releases`.
class AppReleaseInfo {
  const AppReleaseInfo({
    required this.versionName,
    required this.buildNumber,
    required this.downloadUrl,
    required this.changelog,
    required this.forceUpdate,
  });

  final String versionName;
  final int buildNumber;
  final String downloadUrl;
  final String changelog;
  final bool forceUpdate;

  bool get hasValidHttpsUrl => downloadUrl.startsWith('https://');

  static AppReleaseInfo? fromJson(Map<String, dynamic> row) {
    final versionName = row['version_name'] as String?;
    final buildNumber = (row['build_number'] as num?)?.toInt();
    final downloadUrl = (row['download_url'] as String? ?? '').trim();
    if (versionName == null || buildNumber == null) return null;
    return AppReleaseInfo(
      versionName: versionName,
      buildNumber: buildNumber,
      downloadUrl: downloadUrl,
      changelog: (row['changelog'] as String? ?? '').trim(),
      forceUpdate: row['force_update'] as bool? ?? false,
    );
  }
}

/// Checks Supabase `public.app_releases` for newer Android builds, downloads
/// them right inside the app with live progress, and launches the native
/// Android installer without opening a browser!
class AppUpdateService {
  const AppUpdateService._();

  static bool _checkedThisSession = false;

  /// Returns a newer release when available with a valid `https://` APK link,
  /// otherwise `null`. Safe to call when offline or without Supabase config.
  static Future<AppReleaseInfo?> checkForUpdate({
    bool respectSessionOnce = false,
  }) async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) {
      return null;
    }
    if (respectSessionOnce && _checkedThisSession) return null;
    _checkedThisSession = true;

    try {
      final client = Supabase.instance.client;
      final rows = await client
          .from('app_releases')
          .select(
            'version_name, build_number, download_url, changelog, force_update',
          )
          .eq('platform', 'android')
          .eq('is_active', true)
          .order('build_number', ascending: false)
          .limit(1);

      if (rows.isEmpty) return null;
      final release = AppReleaseInfo.fromJson(rows.first);
      if (release == null || !release.hasValidHttpsUrl) return null;
      if (release.buildNumber <= AppVersion.buildNumber) return null;
      return release;
    } catch (_) {
      return null;
    }
  }

  /// Streams the APK directly into the app cache and triggers the native
  /// Android installer. Returns `'ok'`, `'needs_permission'`, or `'error'`.
  static Future<String> downloadAndInstall({
    required String url,
    required void Function(int received, int total) onProgress,
  }) {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) {
      return Future<String>.value('unsupported');
    }
    return downloadAndInstallApk(url: url, onProgress: onProgress);
  }

  /// Fallback: opens the release download URL in the system browser.
  static Future<bool> openDownload(String url) async {
    final uri = Uri.tryParse(url);
    if (uri == null || uri.scheme != 'https') return false;
    try {
      return await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (_) {
      return false;
    }
  }
}
