import 'package:supabase_flutter/supabase_flutter.dart';

import 'cat_house_snapshot.dart';

/// Single guestbook entry from a friend who visited your **Кото-дом**.
class RoomVisitEntry {
  const RoomVisitEntry({
    required this.visitorName,
    required this.visitorSkinId,
    required this.message,
    required this.createdAt,
  });

  final String visitorName;
  final String visitorSkinId;
  final String message;
  final DateTime createdAt;

  factory RoomVisitEntry.fromMap(Map<String, Object?> m) {
    final rawDate = m['created_at'] as String?;
    return RoomVisitEntry(
      visitorName: m['visitor_name'] as String? ?? 'Друг',
      visitorSkinId: m['visitor_skin_id'] as String? ?? 'cat',
      message: m['message'] as String? ?? 'оставил(а) ♥',
      createdAt: rawDate != null
          ? DateTime.tryParse(rawDate)?.toLocal() ?? DateTime.now()
          : DateTime.now(),
    );
  }
}

/// Tiny Supabase helper for **В гости в Кото-дом к другу** and **Гостевая книга**.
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

  /// Signs a friend's **Гостевая книга** (`public.room_visits`).
  static Future<void> signGuestbook({
    required String ownerId,
    required String visitorName,
    required String visitorSkinId,
    required String message,
  }) async {
    final client = _clientOrNull;
    final uid = client?.auth.currentUser?.id;
    if (client == null || uid == null || uid == ownerId) return;
    try {
      await client.from('room_visits').insert(<String, Object?>{
        'owner_id': ownerId,
        'visitor_id': uid,
        'visitor_name': visitorName,
        'visitor_skin_id': visitorSkinId,
        'message': message,
      });
    } catch (_) {
      // Offline or policy miss — ignore gracefully.
    }
  }

  /// Loads the latest 15 guestbook notes for the signed-in owner.
  static Future<List<RoomVisitEntry>> fetchMyGuestbook() async {
    final client = _clientOrNull;
    final uid = client?.auth.currentUser?.id;
    if (client == null || uid == null) {
      return <RoomVisitEntry>[
        RoomVisitEntry(
          visitorName: 'Маша (демо)',
          visitorSkinId: 'calico',
          message: 'оставила ♥ и погладила Рыжика',
          createdAt: DateTime.now().subtract(const Duration(minutes: 25)),
        ),
      ];
    }
    try {
      final rows = await client
          .from('room_visits')
          .select('visitor_name, visitor_skin_id, message, created_at')
          .eq('owner_id', uid)
          .order('created_at', ascending: false)
          .limit(15);
      return rows.map(RoomVisitEntry.fromMap).toList(growable: false);
    } catch (_) {
      return const <RoomVisitEntry>[];
    }
  }
}
