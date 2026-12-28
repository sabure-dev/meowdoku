import 'package:supabase_flutter/supabase_flutter.dart';

/// Safe cloud backup/restore of player progress in Supabase (`user_progress`).
/// Always merges remotely and locally using union/max semantics so an older
/// device can never wipe newer progress.
class CloudSyncService {
  const CloudSyncService._();

  static bool get isAvailable {
    try {
      Supabase.instance.client;
      return true;
    } catch (_) {
      return false;
    }
  }

  /// Pulls remote payload, merges with [localPayload] via [merge], pushes back
  /// the merged result, and returns the merged map.
  static Future<Map<String, Object?>?> syncProgress({
    required Map<String, Object?> localPayload,
    required Map<String, Object?> Function(
      Map<String, Object?> local,
      Map<String, Object?> remote,
    )
    merge,
  }) async {
    if (!isAvailable) return null;
    final client = Supabase.instance.client;
    var user = client.auth.currentUser;
    if (user == null) {
      final res = await client.auth.signInAnonymously();
      user = res.user;
    }
    if (user == null) return null;

    final row = await client
        .from('user_progress')
        .select('payload')
        .eq('id', user.id)
        .maybeSingle();

    final remoteRaw = row?['payload'];
    final remoteMap = remoteRaw is Map
        ? Map<String, Object?>.from(remoteRaw)
        : <String, Object?>{};

    final merged = merge(localPayload, remoteMap);

    await client.from('user_progress').upsert(<String, Object?>{
      'id': user.id,
      'payload': merged,
      'updated_at': DateTime.now().toIso8601String(),
    });
    return merged;
  }
}
