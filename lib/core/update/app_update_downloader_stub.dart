/// Web stub for in-app APK downloading (not supported in browsers).
Future<String> downloadAndInstallApk({
  required String url,
  required void Function(int received, int total) onProgress,
}) async {
  return 'unsupported';
}
