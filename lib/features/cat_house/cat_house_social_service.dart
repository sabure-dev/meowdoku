import 'package:supabase_flutter/supabase_flutter.dart';

import 'cat_house_snapshot.dart';

/// Tiny Supabase helper for **В гости в Кото-дом к другу** — safe offline / demo.
class CatHouseSocialService {
  const CatHouseSocialService._();

  static SupabaseClient? get _clientOrNull {
    try {
      return Supabase.instance.client;
    } catch (_) {
      return null;
    }
  }

  /// Publishes the current player's room layout snapshot to `profiles.room_snapshot`.
  static Future<void> publishMyRoom(CatHouseSnapshot snapshot) async {
    final client = _clientOrNull;
    final uid = client?.auth.currentUser?.id;
    if (client == null || uid == null) return;
    try {
      await client
          .from('profiles')
          .update(<String, Object?>{'room_snapshot': snapshot.toJson()})
          .eq('id', uid);
    } catch (_) {
      // Offline or local demo — ignore gracefully.
    }
  }

  /// Fetches a friend's room layout & total likes.
  static Future<CatHouseSnapshot> fetchFriendRoom(String friendUserId) async {
    final client = _clientOrNull;
    if (client == null) {
      return const CatHouseSnapshot(
        windowId: 'win_sakura',
        rugId: 'rug_meadow',
        bedId: 'bed_tent',
        bowlId: 'bowl_sakura',
        accessoryId: 'acc_daisy',
        toys: <String>{'toy_yarn', 'toy_tower', 'toy_butterfly'},
        plants: <String>{'plant_lights', 'plant_arch', 'plant_cactus'},
        likes: 3,
      );
    }
    try {
      final row = await client
          .from('profiles')
          .select('room_snapshot, room_likes')
          .eq('id', friendUserId)
          .maybeSingle();
      if (row == null) return const CatHouseSnapshot();
      final raw = row['room_snapshot'];
      final likes = (row['room_likes'] as num?)?.toInt() ?? 0;
      if (raw is Map<String, Object?> && raw.isNotEmpty) {
        return CatHouseSnapshot.fromJson(raw, likes: likes);
      }
      if (raw is Map && raw.isNotEmpty) {
        return CatHouseSnapshot.fromJson(
          raw.map((k, v) => MapEntry('$k', v)),
          likes: likes,
        );
      }
      return CatHouseSnapshot(likes: likes);
    } catch (_) {
      return const CatHouseSnapshot();
    }
  }

  /// Increments a friend's room likes via the secure `like_friend_room` RPC.
  static Future<int?> likeFriendRoom(String friendUserId) async {
    final client = _clientOrNull;
    if (client == null || client.auth.currentUser == null) return null;
    try {
      final res = await client.rpc(
        'like_friend_room',
        params: <String, Object?>{'target_user_id': friendUserId},
      );
      if (res is num) return res.toInt();
      return null;
    } catch (_) {
      return null;
    }
  }
}
