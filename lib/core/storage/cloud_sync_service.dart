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

  /// Pushes updated player stats & avatar to the public leaderboard row
  /// (`public.profiles`) using safe `max()` semantics so an older device can
  /// never regress a higher score, level count, or streak.
  static Future<void> pushProfileSummary({
    required String nickname,
    required String avatarSkinId,
    required String frameId,
    required int totalScore,
    required int completedCount,
    required int dailyStreak,
    String? avatarB64,
    bool updateAvatarB64 = false,
  }) async {
    if (!isAvailable) return;
    final client = Supabase.instance.client;
    final uid = client.auth.currentUser?.id;
    if (uid == null) return;
    try {
      final existing = await client
          .from('profiles')
          .select(
            'nickname, avatar_skin_id, frame_id, total_score, completed_count, daily_streak',
          )
          .eq('id', uid)
          .maybeSingle();
      if (existing == null) return;

      final existingNick = (existing['nickname'] as String? ?? '').trim();
      final mergedNick =
          (nickname.trim().isEmpty || nickname.trim() == 'Игрок') &&
                  existingNick.isNotEmpty
              ? existingNick
              : nickname.trim();
      final existingScore = (existing['total_score'] as num?)?.toInt() ?? 0;
      final existingCompleted =
          (existing['completed_count'] as num?)?.toInt() ?? 0;
      final existingStreak = (existing['daily_streak'] as num?)?.toInt() ?? 0;

      final payload = <String, Object?>{
        'nickname': mergedNick,
        'avatar_skin_id': avatarSkinId,
        'frame_id': frameId,
        'total_score': totalScore > existingScore ? totalScore : existingScore,
        'completed_count': completedCount > existingCompleted
            ? completedCount
            : existingCompleted,
        'daily_streak':
            dailyStreak > existingStreak ? dailyStreak : existingStreak,
        'updated_at': DateTime.now().toIso8601String(),
      };
      if (updateAvatarB64) {
        payload['avatar_b64'] =
            (avatarB64 != null && avatarB64.isNotEmpty && avatarB64.length <= 200000)
                ? avatarB64
                : null;
      }

      await client.from('profiles').update(payload).eq('id', uid);
    } catch (_) {
      // Ignore offline/network errors silently so gameplay is never interrupted.
    }
  }
}
